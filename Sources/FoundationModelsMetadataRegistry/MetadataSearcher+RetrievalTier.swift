import FoundationModelsExtras
import Tracing

/// The `.retrieval` search tier of `MetadataSearcher` (plan.md §5), through
/// `RetrievalScorer`.
extension MetadataSearcher {
  /// Runs the `.retrieval` tier over the live `index`.
  ///
  /// The query is embedded first (`queryVectors(for:)`), which can suspend.
  /// Then `rankRetrieval(intent:queryVectors:limit:over:)` ranks the live
  /// `index` with no suspension, so a concurrent `update(items:)` cannot
  /// change the index during the rank, and the search keeps no copy of the
  /// index across a suspension.
  ///
  /// Internal, not private, because `matches(intent:limit:)` lives in its
  /// own file.
  ///
  /// - Parameters:
  ///   - intent: the search query.
  ///   - limit: the maximum number of matches to return.
  ///   - candidates: the positions to rank, read from the live `index` after
  ///     the query is embedded, or `nil` to rank each item.
  /// - Returns: the fused matches, with the `retrieval` tier and the
  ///   signals that ranked them.
  func retrievalSearch(intent: String, limit: Int, candidates: CandidateFilter? = nil) async
    -> TierAnswer
  {
    guard limit > 0, !index.ids.isEmpty else {
      return TierAnswer(tier: .retrieval, signals: [], order: .positions([]), snapshot: index)
    }
    let queryVectors = await queryVectors(for: intent)
    return rankRetrieval(
      intent: intent, queryVectors: queryVectors, limit: limit, over: index,
      candidates: candidates?(index))
  }

  /// Ranks `index` for `intent` with `RetrievalScorer`.
  ///
  /// The ranked positions map back through the catalog to verbatim
  /// `Match`es (plan.md §5). Only ever returns documents at least one signal
  /// actually ranked.
  ///
  /// The rank runs in one `RegistryTelemetry.SpanName.rank` span, with the
  /// `hybrid` ranker and the count of indexed ids as the candidate count.
  /// The call is synchronous and cannot hang, so the span opens directly on
  /// the tracer and writes no "enter" log record. The call records one
  /// `RegistryTelemetry.MetricName.rankDuration` value with the `hybrid`
  /// ranker. A call with no candidate (`limit <= 0` or an empty catalog)
  /// ranks nothing, so it opens no span, records no rank duration and names
  /// no signal.
  ///
  /// - Parameters:
  ///   - intent: the search query.
  ///   - queryVectors: the vectors of the parts of the query, or `nil` to rank with no
  ///     cosine signal.
  ///   - limit: the maximum number of matches to return.
  ///   - index: the index to rank. Each `Match` takes its block and its
  ///     `item` from it.
  ///   - candidates: the positions to rank, or `nil` to rank each item.
  /// - Returns: the fused matches, with the `retrieval` tier and the
  ///   signals that ranked them.
  func rankRetrieval(
    intent: String,
    queryVectors: PreparedQueryVectors?,
    limit: Int,
    over index: MetadataIndex<Item>,
    candidates: [Int]? = nil,
  ) -> TierAnswer {
    let candidateCount = candidates?.count ?? index.count
    guard limit > 0, candidateCount > 0 else {
      return TierAnswer(tier: .retrieval, signals: [], order: .positions([]), snapshot: index)
    }
    let signals = signals
    let scored = RegistryTelemetry.tracer(explicit: nil).withSpan(RegistryTelemetry.SpanName.rank) {
      span in
      span.attributes[RegistryTelemetry.AttributeKey.rankRanker] =
        RegistryTelemetry.Ranker.hybrid.rawValue
      span.attributes[RegistryTelemetry.AttributeKey.rankCandidateCount] = candidateCount
      return RegistryTelemetry.rankTimer(for: .hybrid).measure {
        RetrievalScorer.rankedMatches(
          in: index, query: intent, queryVectors: queryVectors, signals: signals, limit: limit,
          candidates: candidates)
      }
    }
    return TierAnswer(
      tier: .retrieval,
      signals: Self.retrievalSignals(signals, rankedCosine: queryVectors != nil),
      order: .positions(scored.positions),
      snapshot: index,
      queryVectors: queryVectors,
      retrievalCounts: (scored.count, candidateCount),
    )
  }

  /// The signals that ranked one retrieval search, in the fixed order
  /// `bm25`, `trigram`, `cosine`.
  ///
  /// A keyword signal ranks when it is in use. The
  /// cosine signal ranks only when the search computed cosine scores.
  ///
  /// - Parameters:
  ///   - inUse: the signals of the searcher.
  ///   - rankedCosine: whether `queryVectors(for:)` gave a vector.
  /// - Returns: the signals that ranked.
  private static func retrievalSignals(_ inUse: Set<SearchSignal>, rankedCosine: Bool)
    -> [RegistryTelemetry.Signal]
  {
    let signals: [(signal: RegistryTelemetry.Signal, ranked: Bool)] = [
      (.bm25, inUse.contains(.bm25)),
      (.trigram, inUse.contains(.trigram)),
      (.cosine, rankedCosine),
    ]
    return signals.filter(\.ranked).map(\.signal)
  }

  // MARK: - The query vector and the Match mapping

  /// Embeds `intent` for the cosine signal, or returns `nil` to skip the
  /// signal entirely.
  ///
  /// The query is scored against each catalog entry's stored embedding with
  /// the arithmetic of `CosineScoring.cosineSimilarity(_:_:)` (plan.md §5;
  /// decision #10, no vector store, no ANN: an exact scan of a contiguous
  /// matrix).
  ///
  /// Degrades to keyword-only (`nil`) and reports `.embeddingUnavailable`
  /// via `onDiagnostic` — exactly once per search — whenever cosine can't
  /// contribute: no `embedder` is configured, none of the catalog's items
  /// carry an embedding yet, or embedding the query itself fails
  /// (including a misbehaving embedder returning no vector at all for a
  /// one-element input — a degradation worth reporting, not a silent
  /// skip; plan.md §1 "every degradation is reported, never silent").
  /// A searcher with no `.cosine` signal also returns `nil`, but *without* the
  /// diagnostic: the caller doesn't want the signal, so there's no reason
  /// to embed the query or warn about a missing embedder for it. An item
  /// with no stored embedding gets no cosine score — the absent-signal rule
  /// (plan.md §5): it gets no cosine rank, but it can still rank through
  /// BM25 + trigram. Each item with an embedding gets its real score, and
  /// each one ranks, also a zero or negative score.
  ///
  /// A query that is longer than the token limit of the embedder is cut into
  /// parts, as the text of an item is, and all parts go to the embedder in one
  /// call. The best pair of a query part and an item part is the score of the item.
  /// An embedder that does not know its limit gets the whole query, and the
  /// searcher reports `.embeddingTokenLimitUnknown` one time.
  ///
  /// - Parameter intent: the search query.
  /// - Returns: the prepared vectors, or `nil` to skip the cosine signal.
  func queryVectors(for intent: String) async -> PreparedQueryVectors? {
    guard signals.contains(.cosine) else { return nil }
    // A catalog with only short metadata has nothing to embed. This is not a
    // degradation, so it is not reported.
    guard index.countOfTextsToEmbed > 0 else { return nil }
    guard let embedder, index.hasEmbeddings,
      let query = try? await MetadataIndex<Item>.embeddedParts(ofQuery: intent, with: embedder)
    else {
      onDiagnostic(.embeddingUnavailable)
      return nil
    }
    if !query.knowsTokenLimit { reportUnknownTokenLimit() }
    return PreparedQueryVectors(query.vectors)
  }

  /// Reports one time that the embedder does not know its token limit, or cannot
  /// count tokens.
  func reportUnknownTokenLimit() {
    guard !didReportUnknownTokenLimit else { return }
    didReportUnknownTokenLimit = true
    onDiagnostic(.embeddingTokenLimitUnknown)
  }

  /// Maps the scored positions back into this package's typed `Match<Item>`es.
  ///
  /// The position of each scored entry is looked up in `index` — the
  /// fused score and the raw per-signal `Signals` carry over verbatim, and
  /// the catalog's stored block and typed `item` are attached here. Every
  /// position resolves in `index` by construction (the positions were
  /// ranked over `index`); the `compactMap` is defensive.
  ///
  /// - Parameters:
  ///   - scored: the ranked positions, in the order the result preserves.
  ///   - index: the catalog index the positions were ranked over.
  /// - Returns: one `Match` per resolvable position, in order.
  static func matches(
    fromScored scored: [RetrievalScorer.ScoredPosition], in index: MetadataIndex<Item>,
  ) -> [Match<Item>] {
    scored.compactMap { hit in
      guard let entry = index.entries[index.slotOrder[hit.position]] else { return nil }
      return Match(
        id: index.ids[hit.position], block: entry.block, rankScore: hit.score,
        rankSignals: hit.signals,
        item: entry.item)
    }
  }
}
