/// One result of a tier over a `MetadataIndex<Item>` (plan.md §4): the id and
/// the verbatim rendered block of the catalog, the score of the ranking, and
/// the score of each signal when retrieval ran.
///
/// It is internal. A public search result has no score (decision of the user,
/// 2026-12-06): a caller reads `SearchPage` and `SearchHit` of
/// `search(query:filter:limit:snippet:cursor:visible:canSeeTarget:)`. The tests
/// of this package read the scores through `matches(intent:limit:)`.
struct Match<Item: SearchableMetadata>: Sendable {
  /// The id of the matched item. The same as `item.id`.
  let id: String

  /// The rendered block of the matched item, verbatim from the catalog: the
  /// stored `renderBlock()` output of `MetadataIndex`, never made again and
  /// never model output (plan.md §1 "Verbatim by construction, not by
  /// prompt").
  let block: String

  /// A score in `[0, 1]`, whose meaning follows the tier that made the match.
  /// A retrieval match has the fused, normalized score. The order of the
  /// matches is not the order of this score: the items with each word of the
  /// query are first. A selection match has the order of the model as a
  /// reciprocal rank: the first pick is `1.0`, the n-th pick `1 / n`.
  let rankScore: Double

  /// The score of each signal that made `rankScore`, or `nil` for a selection
  /// match. No retrieval signal enters a selection.
  let rankSignals: Signals?

  /// The matched catalog item.
  let item: Item

  /// Makes one result.
  ///
  /// - Parameters:
  ///   - id: the id of the matched item.
  ///   - block: the rendered block of the matched item, verbatim from the
  ///     catalog.
  ///   - rankScore: the score of the ranking, in `[0, 1]`.
  ///   - rankSignals: the score of each signal, or `nil` for a selection
  ///     match.
  ///   - item: the matched catalog item.
  init(id: String, block: String, rankScore: Double, rankSignals: Signals?, item: Item) {
    self.id = id
    self.block = block
    self.rankScore = rankScore
    self.rankSignals = rankSignals
    self.item = item
  }
}
