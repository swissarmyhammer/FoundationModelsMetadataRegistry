import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// A reference to a target that the caller cannot see is the same as no
/// reference: the result of each form does not tell that the target exists.
@Suite struct VisibleTargetTests {
  struct Note: SearchableMetadata {
    static let keysFromParent: Set<String> = ["archived"]

    let id: String
    let text: String
    let references: [MetadataReference]

    func renderBlock() -> String { text }
    var searchMetadata: SearchMetadata { SearchMetadata(references: references) }
  }

  /// The hidden targets: the session `s1` and the person `p1`.
  static let canSee: TargetVisibility = {
    !["session s1", "person p1"].contains("\($0.noun) \($0.id)")
  }

  static let hidden = [
    MetadataReference(noun: "session", id: "s1", moniker: "Secret Plan", role: "parent"),
    MetadataReference(noun: "person", id: "p1", moniker: "Alice", role: "assignee"),
  ]
  static let shown = [
    MetadataReference(noun: "session", id: "s2", moniker: "Open Plan", role: "parent"),
    MetadataReference(noun: "column", id: "c1", moniker: "todo"),
  ]

  /// The catalog with the hidden references, or with no such reference.
  static func notes(withHidden: Bool) -> [Note] {
    let hidden = withHidden ? Self.hidden : []
    return [
      Note(id: "m1", text: "login page", references: hidden),
      Note(id: "m2", text: "login retry", references: hidden + [Self.shown[1]]),
      Note(id: "m3", text: "login budget", references: Array(Self.shown)),
      Note(id: "m4", text: "login other", references: [Self.shown[0]]),
    ]
  }

  static let parents = [
    MetadataParent(noun: "session", id: "s1", metadata: SearchMetadata(["archived": true])),
    MetadataParent(noun: "session", id: "s2", metadata: SearchMetadata(["archived": false])),
  ]

  static func searcher(withHidden: Bool) -> MetadataSearcher<Note> {
    MetadataSearcher(
      items: notes(withHidden: withHidden), mode: .retrieval, parents: parents,
      onDiagnostic: { _ in })
  }

  /// What a caller sees of a search, page by page.
  static func seen(_ query: String, withHidden: Bool) async throws -> [String] {
    let searcher = searcher(withHidden: withHidden)
    let canSee = withHidden ? Self.canSee : nil
    var lines: [String] = []
    var cursor: SearchCursor?
    repeat {
      let page = try await searcher.search(
        query: .gmt(query), limit: 1, snippet: .sentence, cursor: cursor, visible: nil,
        canSeeTarget: canSee)
      lines += page.hits.map { "\($0.id) \($0.metadata) \($0.snippet?.text ?? "")" }
      lines.append("keys \(page.unknownKeys) next \(page.next?.description ?? "none")")
      cursor = page.next
    } while cursor != nil
    let groups = try await searcher.searchGroups(
      query: .gmt(query), limit: 10, hitsPerGroup: 10, snippet: nil, visible: nil,
      canSeeTarget: canSee)
    lines += groups.groups.map {
      "group \($0.parent.map { "\($0)" } ?? "none") \($0.hits.map(\.id))"
    }
    let parsed = try SearchQuery.gmt(query)
    let notes = notes(withHidden: withHidden)
    lines.append(
      "matches \(notes.filter { parsed.matches($0, defaultQuery: nil, parent: Self.parentMetadata(of: $0), canSeeTarget: canSee) }.map(\.id))"
    )
    lines.append(
      "list keys \(parsed.unknownKeys(in: notes, parents: Self.parents, canSeeTarget: canSee))")
    return lines
  }

  static func parentMetadata(of note: Note) -> SearchMetadata? {
    note.searchMetadata.parent.flatMap { reference in
      parents.first { $0.id.id == reference.id }?.metadata
    }
  }

  @Test(arguments: [
    "login @s1", "login @\"Secret Plan\"", "login @Alice", "login @p1", "@todo",
    "login session:s1", "login parent:s1", "login parent:\"Secret Plan\"", "assignee:Alice",
    "person:p1", "login -@s1", "not @Alice", "!(parent:s1) login", "@\u{212A}", "is:archived",
    "not:archived", "login", "assignee:x", "session:s2 || @Alice", "-(@s1 || @p1)",
  ])
  func aHiddenTargetIsATargetThatDoesNotExist(query: String) async throws {
    let hidden = try await Self.seen(query, withHidden: true)
    let absent = try await Self.seen(query, withHidden: false)

    #expect(hidden == absent)
  }

  @Test func aVisibleTargetIsFound() async throws {
    let searcher = Self.searcher(withHidden: true)
    let page = try await searcher.search(
      query: .gmt("parent:\"Open Plan\""), limit: 10, snippet: nil, canSeeTarget: Self.canSee)

    #expect(Set(page.hits.map(\.id)) == ["m3", "m4"])
  }

  /// A session item and two of its messages are one group.
  @Test func anItemIsInTheGroupOfItsOwnID() async throws {
    let parent = MetadataReference(noun: "session", id: "s9", moniker: "Plan", role: "parent")
    let searcher = MetadataSearcher(
      items: [
        Note(id: "m1", text: "login one", references: [parent]),
        Note(id: "s9", text: "login session", references: []),
        Note(id: "m2", text: "login two", references: [parent]),
        Note(id: "x", text: "login alone", references: []),
      ], mode: .retrieval, onDiagnostic: { _ in })

    let page = try await searcher.searchGroups(
      query: .gmt("login"), limit: 10, hitsPerGroup: 10, snippet: nil)

    #expect(page.groups.count == 2)
    let group = try #require(page.groups.first { $0.parent != nil })
    #expect(group.parent == parent)
    #expect(Set(group.hits.map(\.id)) == ["m1", "s9", "m2"])
  }

  @Test func theSentenceSnippetIsTheSentenceWithTheMostWords() {
    let text = "The login page opens. A retry budget limits each login retry. The end."
    let snippet = SearchSnippet(sentenceOf: ["retry", "budget"], in: text)

    #expect(snippet.text == "A retry budget limits each login retry.")
    #expect(snippet.ranges.map { String(Array(snippet.text)[$0]) } == ["retry", "budget", "retry"])
    #expect(
      SearchSnippet(sentenceOf: [], in: text, bestPartStart: 30).text
        == "A retry budget limits each login retry.")
  }
}
