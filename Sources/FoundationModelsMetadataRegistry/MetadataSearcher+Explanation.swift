/// The measurement door of the `.retrieval` rank (card 01M9BEG0X2B4M0XHEMN8ADAWV4).
extension MetadataSearcher {
  /// The facts of the `.retrieval` rank of `query`: for each ranked item, its
  /// place, its fused value, the raw value and the place of each signal, the
  /// rare-word key, the BM25 terms and the short text of its trigram value.
  ///
  /// Only for a measurement of the ranking rule: an app uses `search`. The rank
  /// is that of a first page of `search(query:limit:snippetLength:)` with no filter:
  /// the same ranking text, the same candidates, the same query vectors and the
  /// same signals. So the order of the rows is the order of the ranked hits.
  ///
  /// - Parameter query: the query.
  /// - Returns: the facts. A query with no ranking text has no rows.
  @_spi(Measurement)
  public func explainRetrieval(query: SearchQuery) async -> RetrievalExplanation {
    let plan = SearchPlan(query, defaultQuery: defaultQuery, parents: parents)
    guard !plan.rankingText.isEmpty, !index.ids.isEmpty else {
      return RetrievalExplanation(rankingText: plan.rankingText, terms: [], rareWords: [], rows: [])
    }
    startFirstEmbed()
    let queryVectors = await queryVectors(for: plan.rankingText)
    let snapshot = index
    return RetrievalScorer.explanation(
      in: snapshot, query: plan.rankingText, queryVectors: queryVectors, signals: signals,
      candidates: plan.positions(in: snapshot, visible: nil))
  }
}
