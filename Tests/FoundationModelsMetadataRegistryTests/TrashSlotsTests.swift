import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// The index keeps the slots of the items whose own metadata has the key of the
/// Trash, so that the default `not:trashed` tests only these items.
@Suite struct TrashSlotsTests {
  /// An index of the items of `TrashDefaultTests`: `kept` (`trashed: false`),
  /// `plain` (no key) and `binned` (`trashed: true`).
  static func index() -> MetadataIndex<QueryItem> {
    MetadataIndex(items: TrashDefaultTests.items, onDiagnostic: { _ in })
  }

  /// The ids of the slots in `slotsWithTrashKey`.
  static func ids<Item>(_ index: MetadataIndex<Item>) -> Set<String> {
    Set(index.slotsWithTrashKey.compactMap { index.entries[$0]?.item.id })
  }

  @Test func anItemWithTheKeyHasItsSlotInTheSet() {
    #expect(Self.ids(Self.index()) == ["kept", "binned"])
  }

  @Test func anItemThatLosesTheKeyLeavesTheSet() {
    var index = Self.index()
    index.apply(
      upserting: [QueryItem("binned", "note binned")], removing: [], onDiagnostic: { _ in })

    #expect(Self.ids(index) == ["kept"])
  }

  @Test func aRemovedItemLeavesTheSet() {
    var index = Self.index()
    index.apply(upserting: [], removing: ["binned"], onDiagnostic: { _ in })

    #expect(Self.ids(index) == ["kept"])
  }

  @Test func aReferenceWithTheRoleOfTheKeyPutsTheSlotInTheSet() {
    let item = QueryItem(
      "ref", "note ref",
      references: [MetadataReference(noun: "bin", id: "true", role: SearchMetadata.Key.trashed)])

    #expect(Self.ids(MetadataIndex(items: [item], onDiagnostic: { _ in })) == ["ref"])
  }

  @Test func aNewItemWithNoKeyInTheFreedSlotOfATrashedItemIsNotInTheSet() {
    var index = Self.index()
    index.apply(upserting: [], removing: ["binned"], onDiagnostic: { _ in })
    index.apply(upserting: [QueryItem("new", "note new")], removing: [], onDiagnostic: { _ in })

    #expect(Self.ids(index) == ["kept"])
  }

  @Test func aNewItemWithTheKeyInTheFreedSlotOfAnItemWithNoKeyIsInTheSet() {
    var index = Self.index()
    index.apply(upserting: [], removing: ["plain"], onDiagnostic: { _ in })
    index.apply(
      upserting: [QueryItem("new", "note new", [SearchMetadata.Key.trashed: true])], removing: [],
      onDiagnostic: { _ in })

    #expect(Self.ids(index) == ["kept", "binned", "new"])
  }

  @Test func otherItemsOfTheSameContentKeepTheSet() {
    let index = Self.index()

    #expect(Self.ids(index.replacingItems(with: TrashDefaultTests.items)) == ["kept", "binned"])
  }

  /// A catalog item that a store can save.
  struct StoredNote: SearchableMetadata, Codable {
    let id: String
    let isTrashed: Bool

    func renderBlock() -> String { "note \(id)" }

    var searchMetadata: SearchMetadata {
      SearchMetadata(isTrashed ? [SearchMetadata.Key.trashed: true] : [:])
    }
  }

  /// A searcher that saves its catalog in `folder`.
  static func storedSearcher(in folder: URL) async -> MetadataSearcher<StoredNote> {
    await MetadataSearcher<StoredNote>(
      persistence: CatalogPersistence(folder: folder, embeddingModelID: "test"),
      mode: .retrieval, embedder: nil, onDiagnostic: { _ in })
  }

  @Test func aStartFromTheSnapshotAndTheJournalMakesTheSet() async {
    let folder = PersistenceTests.makeFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = await Self.storedSearcher(in: folder)
    await first.update(items: [
      StoredNote(id: "a", isTrashed: true), StoredNote(id: "b", isTrashed: false),
      StoredNote(id: "d", isTrashed: true),
    ])
    await first.waitForSaves()
    await first.update(upserting: [StoredNote(id: "c", isTrashed: true)], removing: ["a"])
    await first.waitForSaves()

    let second = await Self.storedSearcher(in: folder)

    #expect(Self.ids(await second.index) == ["c", "d"])
  }
}
