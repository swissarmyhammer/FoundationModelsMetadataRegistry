import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for the metadata of an item (plan.md §4): its plain form, its place
/// in the index, its stored form, and the update that changes only it.
struct SearchMetadataTests {
  // MARK: - Fixtures

  /// A `Codable` item whose metadata is a layer, its tags and the session that it
  /// is a part of. An
  /// item with no layer gives no metadata.
  struct LayeredItem: SearchableMetadata, Codable, Equatable {
    let id: String
    let block: String
    var layer: String?
    var tags: [String] = []
    var parent: String?

    func renderBlock() -> String {
      block
    }

    var searchMetadata: SearchMetadata {
      guard let layer else { return SearchMetadata() }
      return SearchMetadata(
        ["layer": .text(layer), "tags": .list(tags.map(MetadataValue.text))],
        references: parent.map { [Self.parent($0)] } ?? [])
    }

    /// The reference to the session `id` that an item is a part of.
    static func parent(_ id: String) -> MetadataReference {
      MetadataReference(noun: "session", id: id, role: MetadataReference.Role.parent)
    }
  }

  /// An item that gives each kind of value.
  struct EachValueItem: SearchableMetadata, Codable {
    let id: String

    func renderBlock() -> String {
      "each kind of value"
    }

    var searchMetadata: SearchMetadata {
      SearchMetadata(
        [
          "name": "Deploy", "size": 1.5, "archived": false, "pinned": true,
          "updated": .date(SearchMetadataTests.date), "tags": ["release", "ci"],
        ],
        references: [
          MetadataReference(noun: "column", id: "c1", moniker: "todo", role: "column"),
          MetadataReference(noun: "session", id: "s1"),
        ])
    }
  }

  /// An item that has no `searchMetadata`, and a `metadata` of its own type.
  struct PlainItem: SearchableMetadata {
    let id: String
    let metadata = ["author": "me"]

    func renderBlock() -> String {
      id
    }
  }

  /// A fixed date with a part of a second.
  static let date = Date(timeIntervalSinceReferenceDate: 800_000_000.25)

  /// A persistent searcher over `folder`, with no embedder.
  static func searcher<Item: SearchableMetadata & Codable>(
    of type: Item.Type, in folder: URL, embedder: FakeEmbedder? = nil,
  ) async -> MetadataSearcher<Item> {
    await MetadataSearcher<Item>(
      persistence: CatalogPersistence(folder: folder, embeddingModelID: "test-embedder"),
      mode: .retrieval, embedder: embedder, onDiagnostic: { _ in })
  }

  /// Runs `body` with a new folder, and removes the folder at the end.
  static func withFolder(_ body: (URL) async throws -> Void) async throws {
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent("SearchMetadataTests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    try await body(folder)
  }

  // MARK: - The plain form

  @Test
  func aListGivesOneValueForEachElement() {
    #expect(SearchMetadata(["tags": ["a", "b"]])["tags"] == [.text("a"), .text("b")])
  }

  @Test
  func aMapGivesAKeyWithADotForEachOfItsKeys() {
    let metadata = SearchMetadata(["metadata": .map(["author": "me", "Size": 3])])

    #expect(metadata.values == ["metadata.author": [.text("me")], "metadata.size": [.number(3)]])
  }

  @Test
  func aKeyHasNoLetterCase() {
    let metadata = SearchMetadata(["Layer": "user"])

    #expect(metadata["LAYER"] == [.text("user")])
    #expect(metadata.values.keys.sorted() == ["layer"])
  }

  @Test
  func twoKeysThatDifferOnlyInLetterCaseGiveTheValuesOfBoth() {
    #expect(
      SearchMetadata(["tags": "b", "Tags": "a"])["tags"] == [.text("a"), .text("b")])
  }

  @Test
  func aValueWithNothingInItGivesNoKey() {
    #expect(SearchMetadata(["a": .null, "b": [], "c": .map([:])]).isEmpty)
  }

  @Test
  func aReferenceAloneIsNotEmpty() {
    #expect(!SearchMetadata(references: [LayeredItem.parent("s1")]).isEmpty)
  }

  @Test
  func theParentIsTheReferenceWithTheParentRole() {
    let other = MetadataReference(noun: "person", id: "p1", moniker: "alice", role: "author")

    #expect(
      SearchMetadata(references: [other, LayeredItem.parent("s1")]).parent
        == LayeredItem.parent("s1"))
    #expect(SearchMetadata(references: [other]).parent == nil)
  }

  @Test
  func aReferenceWithNoMonikerHasItsIdAsMoniker() {
    #expect(MetadataReference(noun: "session", id: "s1").moniker == "s1")
  }

  // MARK: - The index

  @Test
  func oneCatalogHoldsAnItemWithMetadataAndOneWithNone() async throws {
    let searcher = MetadataSearcher(
      items: [
        LayeredItem(id: "a", block: "deploy the service", layer: "user", parent: "p"),
        LayeredItem(id: "b", block: "deploy the website"),
      ], mode: .retrieval, onDiagnostic: { _ in })
    let index = await searcher.index

    #expect(
      index.metadata(forID: "a")
        == SearchMetadata(["layer": "user"], references: [LayeredItem.parent("p")]))
    #expect(index.metadata(forID: "b") == SearchMetadata())
    #expect(index.metadata(forID: "absent") == nil)
    #expect(try await searcher.matches(intent: "deploy", limit: 5).map(\.id) == ["a", "b"])
  }

  @Test
  func anItemWithAMetadataPropertyOfItsOwnTypeGetsTheDefault() {
    let index = MetadataIndex(items: [PlainItem(id: "a")])

    #expect(index.metadata(forID: "a") == SearchMetadata())
  }

  @Test
  func theMetadataChangesNoText() {
    let with = LayeredItem(id: "a", block: "deploy", layer: "user", tags: ["release"])
    let without = LayeredItem(id: "a", block: "deploy")
    let digests = [with, without].map { MetadataIndex(items: [$0]).entry(forID: "a")?.digests }

    #expect(digests[0]?.block == digests[1]?.block)
    #expect(digests[0]?.indexedText == digests[1]?.indexedText)
    #expect(digests[0]?.embeddedText == digests[1]?.embeddedText)
    #expect(digests[0]?.metadata != digests[1]?.metadata)
  }

  // MARK: - Updates

  @Test
  func aChangeOfOnlyTheMetadataUpdatesTheItemWithNoNewEmbed() async {
    let embedder = FakeEmbedder(vectorsByText: ["deploy": [1, 0]])
    let searcher = MetadataSearcher<LayeredItem>(
      items: [], mode: .retrieval, embedder: embedder, onDiagnostic: { _ in })
    await searcher.update(items: [LayeredItem(id: "a", block: "deploy", layer: "user")])
    await searcher.waitForEmbeddings()

    let changed = LayeredItem(id: "a", block: "deploy", layer: "project")
    await searcher.update(upserting: [changed])
    await searcher.waitForEmbeddings()

    #expect(await searcher.index.metadata(forID: "a") == SearchMetadata(["layer": "project"]))
    #expect(await searcher.items() == [changed])
    #expect(await searcher.index.embedding(forID: "a") == [1, 0])
    #expect(embedder.embeddedBatches == [["deploy"]])
  }

  @Test
  func aFullUpdateWithAChangeOfOnlyTheMetadataMakesNoNewEmbed() async {
    let embedder = FakeEmbedder(vectorsByText: ["deploy": [1, 0]])
    let searcher = MetadataSearcher(
      items: [LayeredItem(id: "a", block: "deploy", layer: "user")], embedder: embedder,
      onDiagnostic: { _ in })
    await searcher.waitForEmbeddings()

    await searcher.update(items: [LayeredItem(id: "a", block: "deploy", layer: "project")])
    await searcher.waitForEmbeddings()

    #expect(await searcher.index.metadata(forID: "a") == SearchMetadata(["layer": "project"]))
    #expect(await searcher.index.embedding(forID: "a") == [1, 0])
    #expect(embedder.embeddedBatches == [["deploy"]])
  }

  // MARK: - The stored form

  @Test
  func theSnapshotKeepsEachKindOfValue() async throws {
    try await Self.withFolder { folder in
      let first = await Self.searcher(of: EachValueItem.self, in: folder)
      await first.update(items: [EachValueItem(id: "a")])
      await first.waitForSaves()

      let second = await Self.searcher(of: EachValueItem.self, in: folder)

      #expect(await second.index.metadata(forID: "a") == EachValueItem(id: "a").searchMetadata)
    }
  }

  @Test
  func theJournalKeepsAChangeOfOnlyTheMetadata() async throws {
    try await Self.withFolder { folder in
      let embedder = FakeEmbedder(vectorsByText: ["deploy": [1, 0]])
      let first = await Self.searcher(of: LayeredItem.self, in: folder, embedder: embedder)
      await first.update(items: [LayeredItem(id: "a", block: "deploy", layer: "user")])
      await first.waitForSaves()
      let changed = LayeredItem(id: "a", block: "deploy", layer: "project", parent: "p")
      await first.update(upserting: [changed])
      await first.waitForSaves()

      let second = await Self.searcher(of: LayeredItem.self, in: folder)

      #expect(await second.index.metadata(forID: "a") == changed.searchMetadata)
      #expect(await second.items() == [changed])
      #expect(await second.index.embedding(forID: "a") == [1, 0])
    }
  }

  @Test
  func anUnknownValueTagIsDamaged() {
    var writer = CatalogByteWriter()
    writer.uint32(0)  // no reference
    writer.uint32(1)  // one key
    writer.string("key")
    writer.uint32(1)  // one value
    writer.uint32(99)

    #expect(throws: CatalogReadError.damaged) {
      try writer.bytes.withUnsafeBytes { bytes in
        var reader = CatalogByteReader(bytes)
        _ = try reader.metadata()
      }
    }
  }
}
