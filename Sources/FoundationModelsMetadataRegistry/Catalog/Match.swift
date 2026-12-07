/// One retrieval or selection result over a `MetadataIndex<Item>` (plan.md
/// §4): the catalog's own id and verbatim rendered block, plus the fused
/// score and (when retrieval ran) the raw per-signal scores that produced
/// it.
public struct Match<Item: SearchableMetadata>: Sendable {
  /// The matched item's id — identical to `item.id`.
  public let id: String

  /// The matched item's rendered block, **verbatim from the catalog** —
  /// `MetadataIndex`'s stored `renderBlock()` output, never re-derived and
  /// never model output (plan.md §1 "Verbatim by construction, not by
  /// prompt").
  public let block: String

  /// A score in `[0, 1]`, whose meaning follows the tier that made the
  /// match. A retrieval match carries the fused, normalized score. The order of
  /// the matches is not the order of this score: the items with each word of the
  /// query are first. So do not sort the matches by it. A
  /// selection match carries the model's order as a reciprocal rank: the
  /// first pick scores `1.0`, the n-th pick `1 / n`.
  @available(
    *, deprecated,
    message:
      "A search result has no score. Use the order of `search(query:filter:limit:snippetLength:cursor:visible:)`."
  )
  public var score: Double { rankScore }

  /// The value of `score`, for this package and its tests.
  let rankScore: Double

  /// The raw per-signal scores that produced `score`, or `nil` for a
  /// selection match. No retrieval signal enters a selection, so a
  /// selection match always carries `nil`.
  @available(
    *, deprecated,
    message:
      "A search result has no signals. Use the order of `search(query:filter:limit:snippetLength:cursor:visible:)`."
  )
  public var signals: Signals? { rankSignals }

  /// The value of `signals`, for this package and its tests.
  let rankSignals: Signals?

  /// The matched catalog item itself.
  public let item: Item

  /// Creates one retrieval or selection result.
  ///
  /// - Parameters:
  ///   - id: the matched item's id.
  ///   - block: the matched item's rendered block, verbatim from the
  ///     catalog.
  ///   - score: the fused score, in `[0, 1]`.
  ///   - signals: the raw per-signal scores, or `nil` for a selection
  ///     match.
  ///   - item: the matched catalog item.
  @available(*, deprecated, message: "Only a search makes a result.")
  public init(id: String, block: String, score: Double, signals: Signals?, item: Item) {
    self.init(id: id, block: block, rankScore: score, rankSignals: signals, item: item)
  }

  /// Creates one result, as the public initializer does.
  init(id: String, block: String, rankScore: Double, rankSignals: Signals?, item: Item) {
    self.id = id
    self.block = block
    self.rankScore = rankScore
    self.rankSignals = rankSignals
    self.item = item
  }
}
