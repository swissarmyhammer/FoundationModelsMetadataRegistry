/// Conforms `MetadataIndex` to FoundationModelsRanker's `SelectionCatalog`.
///
/// `SelectionCatalog` is the narrow contract Ranker's `SelectionTier` drives
/// its assembled prefix and verbatim result lookup through (that protocol was
/// written to generalize exactly this type). `ids` is satisfied by the stored
/// property above and `block(forID:)` by this index's existing accessor; only
/// `summaryBlock(forID:)` needs a dedicated implementation here.
extension MetadataIndex: SelectionCatalog {
  /// A (typically shorter) summary of `id`'s item, from `SearchableMetadata.renderSummaryBlock()`.
  ///
  /// Used to seed the selection tier's assembled prefix instead of the
  /// full block (plan.md §4).
  ///
  /// - Parameter id: the id to look up.
  /// - Returns: the id's summary text, or `nil` if `id` isn't indexed.
  public func summaryBlock(forID id: String) -> String? {
    item(forID: id)?.renderSummaryBlock()
  }
}

/// Some items of a selection catalog: the items that passed a query.
struct FilteredSelectionCatalog: SelectionCatalog {
  /// The ids of the items, in catalog order.
  let ids: [String]

  /// The whole catalog.
  let catalog: any SelectionCatalog

  /// The summary of an item, from the whole catalog.
  func summaryBlock(forID id: String) -> String? { catalog.summaryBlock(forID: id) }

  /// The block of an item, or `nil` for an item that did not pass.
  ///
  /// A model can answer the id of an item that it was not given, so the tier
  /// must not find that item here.
  func block(forID id: String) -> String? {
    ids.contains(id) ? catalog.block(forID: id) : nil
  }
}
