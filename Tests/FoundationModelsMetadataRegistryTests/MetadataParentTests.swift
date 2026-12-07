import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// An item takes the keys that its type names from the metadata of its parent.
@Suite struct MetadataParentTests {
  /// A message of a session. `updated` is not a key that comes from the session.
  struct Message: SearchableMetadata, Codable, Equatable {
    static let keysFromParent: Set<String> = ["Archived", "tags", "folder", "created"]

    let id: String
    var session: String? = "s1"
    var archived: Bool?
    var updated: String?

    func renderBlock() -> String { "login \(id)" }

    var searchMetadata: SearchMetadata {
      var values: [String: MetadataValue] = [:]
      if let archived { values["archived"] = .bool(archived) }
      if let updated { values["updated"] = .text(updated) }
      return SearchMetadata(
        values,
        references: session.map {
          [MetadataReference(noun: "session", id: $0, role: MetadataReference.Role.parent)]
        } ?? [])
    }
  }

  static func session(_ id: String, _ values: [String: MetadataValue]) -> MetadataParent {
    MetadataParent(noun: "session", id: id, metadata: SearchMetadata(values))
  }

  static func searcher(
    _ items: [Message], parents: [MetadataParent] = [], defaultQuery: String? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { _ in },
  ) throws -> MetadataSearcher<Message> {
    MetadataSearcher(
      items: items, mode: .retrieval, defaultQuery: try defaultQuery.map(SearchQuery.gmt),
      parents: parents, onDiagnostic: onDiagnostic)
  }

  static func ids(_ query: String, in searcher: MetadataSearcher<Message>) async throws -> Set<
    String
  > {
    let page = try await searcher.search(query: .gmt(query), limit: 10, snippetLength: nil)
    return Set(page.hits.map(\.id))
  }

  // MARK: - The terms

  static let facts: [String: MetadataValue] = [
    "archived": true, "tags": ["red"], "folder": "/a", "created": "2026-12-01",
    "updated": "2026-12-05", "agent": "claude",
  ]

  /// `agent` and `updated` are not named, so they never come from the parent.
  @Test(arguments: [
    ("is:archived", true), ("not:archived", false), ("#red", true), ("-#red", false),
    ("folder:/a", true), ("FOLDER:/a", true), ("created:2026-12-01", true),
    ("created:2026-12-02", false), ("agent:claude", false), ("after:2026-12-01", false),
    ("updated:2026-12-05", false), ("login is:archived", true), ("login not:archived", false),
  ])
  func aTermReadsTheNamedKeysOfTheParent(query: String, passes: Bool) async throws {
    let message = Message(id: "m")
    let searcher = try Self.searcher([message], parents: [Self.session("s1", Self.facts)])

    #expect(try await Self.ids(query, in: searcher) == (passes ? ["m"] : []))
    #expect(
      try SearchQuery.gmt(query).matches(
        message, defaultQuery: nil, parent: SearchMetadata(Self.facts)) == passes)
  }

  @Test func theItemWinsOverItsParent() async throws {
    let searcher = try Self.searcher(
      [Message(id: "own", archived: false), Message(id: "taken")],
      parents: [Self.session("s1", ["archived": true])])

    #expect(try await Self.ids("is:archived", in: searcher) == ["taken"])
    #expect(try await Self.ids("not:archived", in: searcher) == ["own"])
  }

  @Test func theDateOfTheItemIsTested() async throws {
    let searcher = try Self.searcher(
      [Message(id: "new", updated: "2026-12-06"), Message(id: "none")],
      parents: [Self.session("s1", ["updated": "2026-12-06"])])

    #expect(try await Self.ids("after:2026-12-01", in: searcher) == ["new"])
  }

  @Test func theDefaultQueryReadsTheParent() async throws {
    let searcher = try Self.searcher(
      [Message(id: "a", session: "s1"), Message(id: "b", session: "s2")],
      parents: [Self.session("s1", ["archived": true]), Self.session("s2", ["archived": false])],
      defaultQuery: "not:archived")

    #expect(try await Self.ids("login", in: searcher) == ["b"])
    #expect(try await Self.ids("login is:archived", in: searcher) == ["a"])
  }

  @Test func theRankingDoesNotReadTheParent() async throws {
    let searcher = try Self.searcher(
      [Message(id: "m")], parents: [Self.session("s1", ["folder": "kubernetes"])])

    #expect(try await Self.ids("kubernetes", in: searcher).isEmpty)
  }

  /// `folder` is named, and the parent has it. `agent` is not named, so no term
  /// can match with it, also when the parent has it.
  @Test func anUnknownKeyIsAKeyThatNoItemHasOrTakes() async throws {
    let searcher = try Self.searcher([Message(id: "m")], parents: [Self.session("s1", Self.facts)])

    let page = try await searcher.search(
      query: .gmt("folder:/b agent:claude nothing:x"), limit: 1, snippetLength: nil)

    #expect(page.unknownKeys == ["agent", "nothing"])
  }

  /// The messages `own` and `taken` have the parent `s1`, and `alone` has none.
  @Test(
    arguments: [
      "folder:/b agent:claude nothing:x", "is:archived #red", "not:archived -gone:1",
      "after:2026-01-01 session:s1 parent:s1 id:own", "login", "nothing:x || Folder:/a",
    ], [["own", "taken", "alone"], ["own"], ["taken"], ["alone"], []])
  func theUnknownKeysOfAListAreThoseOfTheSearch(query: String, visible: [String]) async throws {
    let items = [
      Message(id: "own", archived: true, updated: "2026-12-06"), Message(id: "taken"),
      Message(id: "alone", session: nil),
    ]
    let parents = [Self.session("s1", ["folder": "/a", "agent": "claude", "tags": ["red"]])]
    let searcher = try Self.searcher(items, parents: parents)

    let page = try await searcher.search(
      query: .gmt(query), limit: 10, snippetLength: nil, visible: { visible.contains($0) })
    let keys = try SearchQuery.gmt(query).unknownKeys(
      in: items.filter { visible.contains($0.id) }, parents: parents)

    #expect(keys == page.unknownKeys)
  }

  // MARK: - The updates

  @Test func aSearchAfterAnUpdateOfAParentReadsTheNewMetadata() async throws {
    let embedder = FakeEmbedder()
    let searcher = MetadataSearcher(
      items: [Message(id: "m")], mode: .retrieval, embedder: embedder,
      parents: [Self.session("s1", ["archived": false])], onDiagnostic: { _ in })
    await searcher.waitForEmbeddings()
    let embeds = embedder.embeddedBatches

    await searcher.update(parents: [Self.session("s1", ["archived": true])])

    #expect(try await Self.ids("is:archived", in: searcher) == ["m"])
    await searcher.waitForEmbeddings()
    #expect(embedder.embeddedBatches.count == embeds.count)
  }

  @Test func withARemovedParentAnItemHasOnlyItsOwnMetadata() async throws {
    let searcher = try Self.searcher(
      [Message(id: "own", archived: true), Message(id: "taken")],
      parents: [Self.session("s1", ["archived": true])])

    await searcher.update(
      parents: [], removing: [.init(noun: "session", id: "s1"), .init(noun: "session", id: "no")])

    #expect(try await Self.ids("is:archived", in: searcher) == ["own"])
    #expect(try await Self.ids("not:archived", in: searcher) == ["taken"])
  }

  @Test func aParentInTheTwoListsStays() async throws {
    let searcher = try Self.searcher([Message(id: "m")])

    await searcher.update(
      parents: [Self.session("s1", ["archived": true])],
      removing: [.init(noun: "session", id: "s1")])

    #expect(try await Self.ids("is:archived", in: searcher) == ["m"])
  }

  // MARK: - No parents

  @Test func aSearcherWithNoParentReportsItOneTime() async throws {
    let recorder = DiagnosticRecorder()
    let searcher = try Self.searcher([Message(id: "m")], onDiagnostic: { recorder.record($0) })

    _ = try await Self.ids("not:archived", in: searcher)
    _ = try await Self.ids("not:archived", in: searcher)

    #expect(recorder.diagnostics.filter { $0 == .parentMetadataMissing }.count == 1)
  }

  @Test(arguments: [true, false])
  func aSearcherWithParentsOrWithNoReferenceReportsNothing(hasParents: Bool) async throws {
    let recorder = DiagnosticRecorder()
    let searcher = try Self.searcher(
      [Message(id: "m", session: hasParents ? "s1" : nil)],
      onDiagnostic: { recorder.record($0) })
    if hasParents { await searcher.update(parents: [Self.session("s1", [:])]) }

    _ = try await Self.ids("not:archived", in: searcher)

    #expect(!recorder.diagnostics.contains(.parentMetadataMissing))
  }

  /// The parents are not stored, so a new start has only those that it gets.
  @Test func theInitializerWithAStoredCatalogTakesTheParents() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent("MetadataParentTests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    let persistence = CatalogPersistence(folder: folder, embeddingModelID: "none")
    let parents = [Self.session("s1", ["archived": true])]
    let first = await MetadataSearcher<Message>(
      persistence: persistence, mode: .retrieval, embedder: nil, parents: parents,
      onDiagnostic: { _ in })
    await first.update(items: [Message(id: "m")])
    await first.waitForSaves()

    let second = await MetadataSearcher<Message>(
      persistence: persistence, mode: .retrieval, embedder: nil, parents: parents,
      onDiagnostic: { _ in })
    let third = await MetadataSearcher<Message>(
      persistence: persistence, mode: .retrieval, embedder: nil, onDiagnostic: { _ in })

    #expect(try await Self.ids("is:archived", in: second) == ["m"])
    #expect(try await Self.ids("is:archived", in: third).isEmpty)
  }
}
