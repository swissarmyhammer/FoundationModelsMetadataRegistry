import FoundationModelsExtras
import Tracing

/// Hot reload, the search entry point and the `.selection` search tier for
/// `MetadataSearcher` (plan.md §6, §8). The `.retrieval` tier lives in
/// `MetadataSearcher+RetrievalTier.swift`, the `.decision` tier lives in
/// `MetadataSearcher+DecisionTier.swift`, and the first-search embed
/// catch-up lives in `MetadataSearcher+FirstSearchCatchUp.swift`.
extension MetadataSearcher {
  /// Hot-reloads this searcher's catalog from `items`.
  ///
  /// 1. Re-renders each item and compares the digests of its three rendered
  ///    texts and its metadata with the indexed entry of the same id
  ///    (`MetadataIndex.replaceAll(with:onDiagnostic:)`). Only an added or
  ///    changed item is tokenized and trigrammed again; each other entry
  ///    stays as it is, with its vector. The live `index` changes at once —
  ///    items are keyword-searchable (`.retrieval`/`.auto`'s BM25 +
  ///    trigram signals) when this call returns.
  /// 2. Re-embeds incrementally: only items whose embedded text changed (or
  ///    that never had a vector) are embedded; each other item keeps its
  ///    stored embedding. The embed runs in the single-flight reload
  ///    loop (see `ReloadEmbedLoop`), so a burst of calls embeds only the
  ///    newest catalog: when an embed is in flight, this call does not start
  ///    one of its own. It records that a newer catalog is pending, and the
  ///    loop embeds the pending ids of the current `index` when the embed in
  ///    flight ends. A burst of N calls thus causes at most two embed calls
  ///    for a catalog that fits in one embed chunk.
  ///    This call starts the loop and does not wait for it. A search in the
  ///    interim sees the new keyword indexes, with cosine absent for the
  ///    still-pending items (the absent-signal rule, plan.md §5). Each real
  ///    embed call reports its
  ///    pending/total gap one time via `MetadataDiagnostic.embedCatchUp(
  ///    pending:total:)`, so a call that joins a loop in flight reports
  ///    nothing of its own. This call also takes over the first-search
  ///    catch-up of a synchronously built searcher (see
  ///    `FirstSearchCatchUp`): once a
  ///    reload owns the embedding, a search that lands in this interim
  ///    window serves keyword-only rather than embedding the same pending
  ///    blocks a second time.
  /// 3. Rebuilds the selection tier over the new index. The new tier
  ///    assembles its prefix from the new catalog, so the next
  ///    `.selection`/`.auto` search sends the new catalog and the new id
  ///    set to the model. Each selection prompt goes to a new
  ///    `LanguageModelSession` on `SelectionConfig.model`, and nothing is
  ///    cached between searches.
  ///
  /// Hash-guarded: if `items` renders to content identical to what's
  /// already indexed (same ids, same order, same digests) *and* nothing is
  /// pending an embed (every entry already carries a real embedding, or
  /// none is expected), this call is a complete no-op — no re-embedding,
  /// no selection-tier rebuild, no diagnostics — so callers may forward
  /// every upstream change notification (file watcher, MCP `listChanged`)
  /// without coalescing them first. The searcher coalesces a burst itself
  /// (step 2), so a caller never pays for the catalogs between the first
  /// and the newest. Content-identical but still catching
  /// up (e.g. a prior embed call failed transiently) still re-embeds, just
  /// without rebuilding the selection tier — nothing keyword/selection-
  /// relevant changed, only the still-missing embedding is worth
  /// finishing, and a rebuild would assemble the same prefix again.
  ///
  /// This call returns before the embed (plan.md §8). `waitForEmbeddings()`
  /// returns when the embed of the newest catalog is done. An embed that
  /// fails leaves its items pending for the next call.
  ///
  /// To change some items with no new render of the others, use
  /// `update(upserting:removing:)`.
  ///
  /// Each call runs in one `RegistryTelemetry.SpanName.catalogUpdate` span,
  /// the hash-guarded no-op included. The span records the item count, the
  /// size of the new catalog, whether the content changed, and the count
  /// of entries that wait for an embed. The embed of the reload loop runs
  /// in its own child `catalogEmbed` span. A call that changes the catalog
  /// or has pending embeds records its size in the
  /// `RegistryTelemetry.MetricName.catalogSize` gauge. The hash-guarded
  /// no-op records nothing.
  ///
  /// - Parameter items: the catalog's new/refreshed items, in first-seen-
  ///   wins duplicate-id order (forwarded to `MetadataIndex`'s duplicate-id
  ///   policy).
  public func update(items: [Item]) async {
    RegistryTelemetry.tracer(explicit: nil).withSpan(RegistryTelemetry.SpanName.catalogUpdate) {
      span in
      span.attributes[RegistryTelemetry.AttributeKey.catalogItemCount] = items.count
      // A reload owns the catch-up from here on: whatever this call leaves
      // pending is served keyword-only in the interim and embedded by this
      // call (or the next reload), never by a first search embedding the
      // same blocks a second time behind it.
      firstSearchCatchUp = .done
      let change = index.replaceAll(
        with: items, willChange: { live = nil }, onDiagnostic: onDiagnostic)
      finish(change, recordingIn: span)
    }
  }

  /// Finishes one catalog change of `update(items:)` or
  /// `update(upserting:removing:)`, after the live `index` changed.
  ///
  /// Records the facts of the change on `span`. Then, unless nothing
  /// changed and nothing waits for an embed (the hash guard): records the
  /// catalog size, rebuilds the selection tier when the content changed,
  /// and starts the reload embed loop for the pending entries.
  ///
  /// - Parameters:
  ///   - change: what the change did to `index`.
  ///   - span: the `catalogUpdate` span, which gets the catalog size, the
  ///     content-changed flag and the pending embed count.
  func finish(_ change: MetadataIndex<Item>.Change, recordingIn span: any Span) {
    let pendingCount = index.pendingEmbeddingCount
    let contentChanged = !change.isEmpty
    span.attributes[RegistryTelemetry.AttributeKey.catalogSize] = index.count
    span.attributes[RegistryTelemetry.AttributeKey.catalogContentChanged] = contentChanged
    span.attributes[RegistryTelemetry.AttributeKey.catalogPendingEmbedCount] = pendingCount
    if live == nil { live = LiveCatalogs.join(index) }
    guard contentChanged || pendingCount > 0 else { return }

    RegistryTelemetry.recordCatalogSize(index.count)
    // Rebuild the selection tier only when the content changed. An
    // embedding catch-up for the same content does not change keyword
    // search or the selection prefix, so a rebuild would assemble the
    // same prefix again.
    if contentChanged {
      selectionTier = Self.buildSelectionTierIfConfigured(
        config: selectionConfig, index: index, onDiagnostic: onDiagnostic,
      )
      store?.save(index)
    }

    guard pendingCount > 0, let embedder else { return }
    startEmbedOfNewestCatalog(with: embedder)
  }

  /// The maximum count of entries in one embedder call of a catch-up.
  ///
  /// A catch-up of a large catalog embeds it in chunks of this size and
  /// merges each chunk into the live `index` as it arrives, so a search
  /// during a long catch-up already ranks the embedded part with cosine.
  static var embedChunkSize: Int { 256 }

  /// Embeds every entry of the live `index` that has no embedding, in chunks, and merges each chunk into the live `index`.
  ///
  /// The first-search catch-up calls this. The reload embed loop
  /// (`startEmbedOfNewestCatalog(with:)`) embeds the same chunks with
  /// `embedNextChunk(with:source:)`. See
  /// (`runFirstSearchCatchUp()`). Internal, not private, because both
  /// callers live in their own files. Each chunk goes through
  /// `MetadataIndex.embedPendingEntries(with:source:limit:onDiagnostic:)`:
  /// a no-op when nothing is pending, and otherwise one embedder call in
  /// one `catalogEmbed` span. Each chunk reports `.embedCatchUp` one time,
  /// with the count of all entries that still wait, so the diagnostics of a
  /// long catch-up show its progress.
  ///
  /// Each chunk reads the pending entries of `index` as it stands after the
  /// previous chunk, and merges into `index` as it stands *after* its own
  /// suspension -- and only where `index`'s current entry still matches the
  /// embedded-text digest of the chunk for that id
  /// (`MetadataIndex.merge(_:)`'s check). A concurrent `update(items:)`
  /// call may have moved the catalog on in the meantime (actor reentrancy
  /// across the `await`); its result must win, never be silently clobbered
  /// by this call's now-stale vector finishing late.
  ///
  /// The selection tier is left alone. A merge changes stored vectors and
  /// never content, and the tier ranks nothing, so a caught-up embedding
  /// changes no answer the tier can give.
  ///
  /// An embedder that throws, or returns a vector count other than the
  /// chunk count, ends the catch-up: each entry keeps whatever embedding it
  /// had -- graceful degradation, the same as `MetadataIndex.build(items:
  /// embedder:previous:onDiagnostic:)`; a later search then reports the
  /// still-absent embeddings via `.embeddingUnavailable`.
  ///
  /// - Parameters:
  ///   - embedder: the embedder to embed the pending entries with.
  ///   - source: the path that started this catch-up, for the embed span:
  ///     `.reload` or `.firstSearch`.
  func catchUpEmbeddings(with embedder: any PooledEmbedding, source: RegistryTelemetry.EmbedSource)
    async
  {
    await Self.runEmbedPass(with: embedder, source: source) { self }
  }

  /// Embeds one chunk of a catch-up and merges it into the live `index`.
  ///
  /// - Parameters:
  ///   - embedder: the embedder to embed the pending entries with.
  ///   - source: the path that started the catch-up, for the embed span.
  /// - Returns: whether a chunk was embedded. `false` when nothing was pending
  ///   or the embed failed, which ends the catch-up.
  func embedNextChunk(with embedder: any PooledEmbedding, source: RegistryTelemetry.EmbedSource)
    async -> Bool
  {
    guard
      let batch = await index.embedPendingEntries(
        with: embedder, source: source, limit: Self.embedChunkSize, onDiagnostic: onDiagnostic)
    else { return false }
    if !batch.knowsTokenLimit, !didReportUnknownTokenLimit {
      didReportUnknownTokenLimit = true
      onDiagnostic(.embeddingTokenLimitUnknown)
    }
    index.merge(batch)
    store?.save(index)
    return true
  }

  /// Searches the catalog for `intent`, returning at most `limit` matches ordered by descending fused score.
  ///
  /// The first call on a searcher built synchronously with an embedder
  /// embeds every not-yet-embedded catalog entry before it ranks, one
  /// time, whichever tier `mode` selects (see `FirstSearchCatchUp`); every
  /// later call ranks straight away.
  ///
  /// Each call runs in one `RegistryTelemetry.SpanName.search` span, which
  /// also covers the first-search catch-up. The span records the mode, the
  /// limit, the catalog size, the tier that answered, the signals that
  /// ranked and the count of matches. The call to the ranker runs in one
  /// child `rank` span. A model session and an embedder can wait for a long
  /// time, so the span opens through
  /// `RegistryTelemetry.withTracedSpan(_:attributes:_:)` (rule 8, hang
  /// detection). When the call throws, the span records the error status
  /// and the type of the error, never the message of the error. The span
  /// never holds `intent` (rule 4).
  ///
  /// Each call records one `RegistryTelemetry.MetricName.searchDuration`
  /// value, also when it throws, and one
  /// `RegistryTelemetry.MetricName.rankDuration` value when a ranker ran.
  /// No metric dimension holds `intent` (rule 4).
  ///
  /// - Parameters:
  ///   - intent: the search query.
  ///   - limit: the maximum number of matches to return. `limit <= 0`
  ///     yields an empty result rather than throwing or crashing.
  /// - Returns: `.retrieval`'s fused, `[0, 1]`-normalized matches;
  ///   `.selection`'s verbatim matches when a selection tier is configured
  ///   (plan.md §6); `.decision`'s whole catalog ranked by P(yes)
  ///   when a decision tier is configured; `.auto`'s resolution of
  ///   whichever of those applies (plan.md §7).
  /// - Throws: `SelectionTierUnavailable` when `mode == .selection` and no
  ///   selection tier is configured (`init(..., selection:)`);
  ///   `DecisionTierUnavailable` when `mode == .decision` and no decision
  ///   tier is configured (`init(..., decision:)`); otherwise whatever the
  ///   underlying selection session or decision session throws.
  @available(
    *, deprecated, message: "Use `search(query:limit:snippetLength:cursor:visible:)`."
  )
  public func search(intent: String, limit: Int) async throws -> [Match<Item>] {
    try await matches(intent: intent, limit: limit)
  }

  /// Does the work of `search(intent:limit:)`. The tests of this package read
  /// the scores of a ranking here.
  func matches(intent: String, limit: Int) async throws -> [Match<Item>] {
    try await recordedSearch(limit: limit) {
      await self.catchUpEmbeddingsBeforeFirstSearch()
      let answer = try await self.tierAnswer(self.tierRoute, intent: intent, limit: limit)
      return SearchAnswer(
        value: answer.matches, tier: answer.tier, signals: answer.signals,
        count: answer.matches.count)
    }
  }

  /// The result of one search, and the facts about it that the search span
  /// records.
  struct SearchAnswer<Value> {
    /// The result.
    let value: Value

    /// The tier that answered.
    let tier: RegistryTelemetry.Tier

    /// The signals that ranked the answer, in a fixed order.
    let signals: [RegistryTelemetry.Signal]

    /// The count of matches or groups.
    let count: Int
  }

  /// Which positions of an index a tier ranks, in ascending order.
  typealias CandidateFilter = (MetadataIndex<Item>) -> [Int]

  /// The answer of one tier, and the facts about it that the search span records.
  struct TierAnswer: Sendable {
    /// The tier that answered.
    let tier: RegistryTelemetry.Tier

    /// The signals that ranked the answer, in a fixed order.
    let signals: [RegistryTelemetry.Signal]

    /// The matches of the answer.
    let matches: [Match<Item>]

    /// The index that the tier ranked.
    let snapshot: MetadataIndex<Item>

    /// The vector of the query, or `nil` when the cosine signal did not rank.
    var queryVector: PreparedQueryVector?
  }

  /// The tier that `mode` selects for one search.
  ///
  /// One value for the choice, so the tier that answers and the tier that
  /// the metrics of a failed search name come from the same switch.
  enum TierRoute {
    /// The retrieval tier answers.
    case retrieval

    /// The configured selection tier answers.
    case selection(ConfiguredSelectionTier)

    /// The configured decision tier answers.
    case decision(DecisionConfig)

    /// `mode` is `.selection`, and no selection tier is configured.
    case selectionUnavailable

    /// `mode` is `.decision`, and no decision tier is configured.
    case decisionUnavailable

    /// The tier of this route, or `nil` for a route that no tier answers.
    var tier: RegistryTelemetry.Tier? {
      switch self {
      case .retrieval: .retrieval
      case .selection: .selection
      case .decision: .decision
      case .selectionUnavailable, .decisionUnavailable: nil
      }
    }
  }

  /// The tier that `mode` selects now: `.auto` selects the decision tier
  /// when one is configured, else the selection tier when one is
  /// configured, else the retrieval tier.
  var tierRoute: TierRoute {
    switch mode {
    case .retrieval:
      .retrieval
    case .selection:
      selectionTier.map(TierRoute.selection) ?? .selectionUnavailable
    case .decision:
      decisionConfig.map(TierRoute.decision) ?? .decisionUnavailable
    case .auto:
      decisionConfig.map(TierRoute.decision) ?? selectionTier.map(TierRoute.selection)
        ?? .retrieval
    }
  }

  /// Runs one search in its span, and records its facts and its duration.
  ///
  /// Records one `RegistryTelemetry.MetricName.searchDuration` value, also
  /// when the search throws. The `tier` dimension of a search that returns
  /// is the tier that the span records.
  ///
  /// - Parameters:
  ///   - limit: the maximum number of results, for the span.
  ///   - operation: the search.
  /// - Returns: the result of the search.
  /// - Throws: what `operation` throws.
  func recordedSearch<Value>(
    limit: Int, _ operation: nonisolated(nonsending) () async throws -> SearchAnswer<Value>,
  ) async throws -> Value {
    let attributes: SpanAttributes = [
      RegistryTelemetry.AttributeKey.searchMode: .string(mode.rawValue),
      RegistryTelemetry.AttributeKey.searchLimit: limit.toSpanAttribute(),
      RegistryTelemetry.AttributeKey.catalogSize: index.count.toSpanAttribute(),
    ]
    let failureTier = tierRoute.tier
    return try await RegistryTelemetry.withTracedSpan(
      RegistryTelemetry.SpanName.search, attributes: attributes,
    ) { span in
      let start = ContinuousClock.now
      let answer: SearchAnswer<Value>
      do {
        answer = try await operation()
      } catch {
        RegistryTelemetry.recordSearchDuration(
          start.duration(to: .now), tier: failureTier, outcome: .error)
        throw error
      }
      RegistryTelemetry.recordSearchDuration(
        start.duration(to: .now), tier: answer.tier, outcome: .success)
      span.attributes[RegistryTelemetry.AttributeKey.searchTier] = answer.tier.rawValue
      span.attributes[RegistryTelemetry.AttributeKey.searchRankers] = answer.signals.map(\.rawValue)
      span.attributes[RegistryTelemetry.AttributeKey.searchResultCount] = answer.count
      return answer.value
    }
  }

  /// Answers one search with the tier of `route`.
  ///
  /// - Parameters:
  ///   - route: the tier that `mode` selected.
  ///   - intent: the search query.
  ///   - limit: the maximum number of matches to return.
  ///   - candidates: the positions to rank, or `nil` to rank each item.
  /// - Returns: the answer of the tier.
  /// - Throws: `SelectionTierUnavailable` when `route` is
  ///   `selectionUnavailable`; `DecisionTierUnavailable` when `route` is
  ///   `decisionUnavailable`; otherwise whatever the underlying selection
  ///   session or decision session throws.
  func tierAnswer(
    _ route: TierRoute, intent: String, limit: Int, candidates: CandidateFilter? = nil,
  ) async throws -> TierAnswer {
    switch route {
    case .retrieval:
      return await retrievalSearch(intent: intent, limit: limit, candidates: candidates)
    case .selection(let selection):
      let filtered = candidates.map { filteredSelection(selection, to: $0(selection.snapshot)) }
      return try await Self.selectionSearch(filtered ?? selection, intent: intent, limit: limit)
    case .decision(let config):
      return try await decisionSearch(
        config, intent: intent, limit: limit, candidates: candidates)
    case .selectionUnavailable:
      throw SelectionTierUnavailable()
    case .decisionUnavailable:
      throw DecisionTierUnavailable()
    }
  }

  // MARK: - Selection tier (plan.md §6, via FoundationModelsRanker)

  /// A selection tier over some items of the catalog of another one.
  ///
  /// - Parameters:
  ///   - selection: the tier of the whole catalog.
  ///   - positions: the positions of the items in `selection.snapshot`.
  /// - Returns: `selection` itself when `positions` has each item, so the
  ///   prefix of the whole catalog is not assembled again.
  private func filteredSelection(_ selection: ConfiguredSelectionTier, to positions: [Int])
    -> ConfiguredSelectionTier
  {
    let snapshot = selection.snapshot
    guard positions.count < snapshot.count, let selectionConfig else { return selection }
    let onDiagnostic = onDiagnostic
    let tier = SelectionTier(
      catalog: FilteredSelectionCatalog(
        ids: positions.map { snapshot.ids[$0] }, catalog: snapshot),
      config: selectionConfig,
      onDiagnostic: { onDiagnostic(MetadataDiagnostic($0)) },
    )
    return (tier: tier, snapshot: snapshot, candidateCount: positions.count)
  }

  /// Answers one `.selection`/`.auto` search through FoundationModelsRanker's `SelectionTier`.
  ///
  /// Maps each returned `SelectionMatch` into this
  /// package's typed `Match<Item>` by looking its id up in the tier's
  /// paired index snapshot — the tier's `SelectionCatalog` carries no item
  /// type, so the typed `item` is re-attached here. The lookup is against
  /// `selection.snapshot` (not the actor's live `index`) so `Match.item`
  /// always pairs with the same catalog generation that produced
  /// `Match.block`, even if a concurrent `update(items:)` swapped the
  /// live index while this call was suspended in the tier (the snapshot's
  /// content always matches the tier's own catalog — see
  /// `ConfiguredSelectionTier`'s invariant). Every id the tier returns
  /// resolves in that snapshot by construction (the tier filters unknown
  /// ids itself); the `compactMap` is defensive.
  ///
  /// The call to the tier runs in one `RegistryTelemetry.SpanName.rank`
  /// span, with the `selection` ranker and the snapshot size as the
  /// candidate count. The tier waits on a model session, so the span opens
  /// through `RegistryTelemetry.withTracedRank(_:rankedCount:_:)`
  /// (rule 8). The call records one
  /// `RegistryTelemetry.MetricName.rankDuration` value with the
  /// `selection` ranker, also when the session throws.
  ///
  /// - Parameters:
  ///   - selection: the tier to search, paired with the index snapshot it
  ///     answers over.
  ///   - intent: the plain-language search intent.
  ///   - limit: the maximum number of matches to return.
  /// - Returns: the selected items' verbatim `Match`es, at most `limit`,
  ///   with the `selection` tier and signal.
  /// - Throws: whatever the tier's underlying session throws.
  private static func selectionSearch(
    _ selection: ConfiguredSelectionTier,
    intent: String,
    limit: Int,
  ) async throws -> TierAnswer {
    let snapshot = selection.snapshot
    let selectionMatches = try await RegistryTelemetry.withTracedRank(
      .selection, rankedCount: selection.candidateCount
    ) {
      try await selection.tier.search(intent: intent, limit: limit)
    }
    let matches = selectionMatches.compactMap { match -> Match<Item>? in
      guard let item = snapshot.item(forID: match.id) else { return nil }
      return Match(
        id: match.id, block: match.block, rankScore: match.score, rankSignals: match.signals,
        item: item)
    }
    return TierAnswer(
      tier: .selection, signals: [.selection], matches: matches, snapshot: snapshot)
  }
}
