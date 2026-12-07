import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// `#tag` and `tags:` compare a tag by the one tag rule of FoundationModelsExtras
/// (`TagKey`): letter case does not count, and the separators are equal. Each
/// other character stays (decision of the user, 2026-12-07).
@Suite struct TagRuleTests {
  /// An item with its own tags, or with the tags of its parent.
  struct Note: SearchableMetadata, Codable, Equatable {
    static let keysFromParent: Set<String> = ["tags"]

    let id: String
    var tags: [String]?
    var parent: String?

    func renderBlock() -> String { "note \(id)" }

    var searchMetadata: SearchMetadata {
      SearchMetadata(
        tags.map { ["tags": .list($0.map(MetadataValue.text))] } ?? [:],
        references: parent.map {
          [MetadataReference(noun: "folder", id: $0, role: MetadataReference.Role.parent)]
        } ?? [])
    }
  }

  /// The ids of the items that a query finds.
  static func ids(_ query: String, in items: [Note], parents: [MetadataParent] = []) async throws
    -> Set<String>
  {
    try await MetadataSearcher(items: items, mode: .retrieval, parents: parents).ids(query)
  }

  static let notes = [
    Note(id: "space", tags: ["Bug Fix"]),
    Note(id: "plus", tags: ["c++"]),
    Note(id: "sharp", tags: ["C#"]),
    Note(id: "c", tags: ["c"]),
    Note(id: "japanese", tags: ["日本"]),
    Note(id: "accent", tags: ["Café"]),
    Note(id: "none"),
  ]

  @Test(arguments: [
    ("#bug-fix", ["space"]), ("#bug_fix", ["space"]), ("#BUG-FIX", ["space"]),
    ("tags:\"bug  fix\"", ["space"]), ("tags:-bug-fix-", ["space"]), ("#bugfix", []),
    ("#c++", ["plus"]), ("#c#", ["sharp"]), ("#C", ["c"]),
    ("#日本", ["japanese"]), ("#日", []),
    ("#café", ["accent"]), ("#cafe", []),
  ])
  func aTagOfTheItemIsComparedByTheRule(query: String, expected: [String]) async throws {
    #expect(try await Self.ids(query, in: Self.notes) == Set(expected))
    for note in Self.notes {
      #expect(
        try SearchQuery.gmt(query).matches(note, defaultQuery: nil, parent: nil)
          == expected.contains(note.id))
    }
  }

  @Test func aTagOfTheParentIsComparedByTheRule() async throws {
    let parents = [
      MetadataParent(noun: "folder", id: "f1", metadata: SearchMetadata(["tags": ["Bug Fix"]])),
      MetadataParent(noun: "folder", id: "f2", metadata: SearchMetadata(["tags": ["c++"]])),
    ]
    let items = [Note(id: "in-f1", parent: "f1"), Note(id: "in-f2", parent: "f2")]

    #expect(try await Self.ids("#bug_fix", in: items, parents: parents) == ["in-f1"])
    #expect(try await Self.ids("tags:BUG-FIX", in: items, parents: parents) == ["in-f1"])
    #expect(try await Self.ids("#c#", in: items, parents: parents) == [])
    #expect(
      try SearchQuery.gmt("#bug-fix").matches(
        items[0], defaultQuery: nil, parent: SearchMetadata(["tags": ["Bug Fix"]])))
  }

  @Test func notExcludesEachItemWithTheSameTagByTheRule() async throws {
    let all = Set(Self.notes.map(\.id))

    #expect(try await Self.ids("-#bug_fix", in: Self.notes) == all.subtracting(["space"]))
    #expect(try await Self.ids("!tags:BUG-FIX", in: Self.notes) == all.subtracting(["space"]))
    #expect(try await Self.ids("-#c++", in: Self.notes) == all.subtracting(["plus"]))
  }

  /// The case fold of the rule is the full Unicode case folding: `ß` is `ss`.
  @Test func theCaseFoldIsTheFullUnicodeFolding() async throws {
    let items = [Note(id: "street", tags: ["Straße"])]

    #expect(try await Self.ids("#STRASSE", in: items) == ["street"])
    #expect(try await Self.ids("#strasse", in: items) == ["street"])
  }

  /// A tag that is only separators has no key, and matches no tag.
  @Test func aTagOfOnlySeparatorsMatchesNothing() async throws {
    let items = [Note(id: "dash", tags: ["-"]), Note(id: "space", tags: [" "])]

    #expect(try await Self.ids("tags:\"-\"", in: items) == [])
    #expect(try await Self.ids("tags:\"_\"", in: items) == [])
  }

  /// Each other key keeps its compare: only `tags` has the tag rule.
  @Test func anotherKeyHasNoTagRule() async throws {
    struct Folder: SearchableMetadata, Codable, Equatable {
      let id: String
      func renderBlock() -> String { "folder" }
      var searchMetadata: SearchMetadata { SearchMetadata(["folder": "Bug Fix"]) }
    }
    let searcher = MetadataSearcher(items: [Folder(id: "f")], mode: .retrieval)

    #expect(try await searcher.ids("folder:\"bug fix\"") == ["f"])
    #expect(try await searcher.ids("folder:bug-fix") == [])
  }

  /// A cross reference whose noun is `tags` is still a value of `tags`, as for
  /// each other key.
  @Test func aReferenceWithTheNounTagsIsStillATag() async throws {
    let item = QueryItem(
      "linked", "linked note", references: [MetadataReference(noun: "tags", id: "release")])
    let searcher = MetadataSearcher(items: [item], mode: .retrieval)

    #expect(try await searcher.ids("#release") == ["linked"])
    #expect(try await searcher.ids("tags:release") == ["linked"])
  }
}
