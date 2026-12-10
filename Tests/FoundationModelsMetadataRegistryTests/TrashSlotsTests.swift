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
  static func ids(_ index: MetadataIndex<QueryItem>) -> Set<String> {
    Set(index.slotsWithTrashKey.compactMap { index.entries[$0]?.item.id })
  }

  @Test func anItemWithTheKeyHasItsSlotInTheSet() {
    #expect(Self.ids(Self.index()) == ["kept", "binned"])
  }

  @Test func anItemThatLosesTheKeyLeavesTheSet() {
    var index = Self.index()
    index.apply(upserting: [QueryItem("binned", "note binned")], removing: [], onDiagnostic: { _ in })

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
}
