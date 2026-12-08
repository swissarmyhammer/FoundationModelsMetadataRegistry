import FoundationModelsExtras

/// Searches a catalog of `SearchableMetadata` on behalf of a Foundation Models session (plan.md §3).
///
/// An in-memory `MetadataIndex` plus the `SearchSignal`s that retrieval
/// uses, exposed through one `search(intent:limit:)` entry point.
///
/// `.retrieval` (character trigrams over the short metadata, BM25 and, when an
/// embedder is configured, cosine over the long text, fused by
/// `RetrievalScorer`, plan.md §5) answers with no
/// session, no tokens. It is weak for a paraphrase, which shares no word with
/// the item: the model tiers are for that. Without an
/// `embedder` (or before any catalog item has been embedded), the cosine
/// signal never ranks anything, not a crash or a special case (plan.md §5
/// "absent-signal rule"), and `.embeddingUnavailable` is reported via
/// `onDiagnostic` on every such search, never silently. When the cosine
/// signal runs, an item with no embedding gets no cosine rank, and each
/// item with an embedding gets a cosine rank, also for a zero or negative
/// score. `Match.signals.cosine` holds `0.0` for an item with no cosine
/// score, so a `0.0` alone does not show that the item has no embedding. Each initializer that takes an embedder is
/// synchronous and embeds nothing. A searcher with an embedder over
/// not-yet-embedded items (`init(items:mode:signals:embedder:selection:
/// decision:defaultQuery:parents:onDiagnostic:)`, or `init(index:mode:signals:embedder:selection:
/// decision:defaultQuery:parents:onDiagnostic:)` over an index with no embeddings) starts the
/// embed at its first search. No search waits for the embed: until the first
/// vectors are there, the keyword signals rank. A caller that needs the vectors
/// awaits `waitForEmbeddings()` before its search.
/// `.selection` (plan.md §6) drives
/// FoundationModelsRanker's `SelectionTier` when one is configured
/// (`init(..., selection:)`), re-attaching each `SelectionMatch`'s typed
/// `item` by id lookup and mapping its `RankDiagnostic`s into the same-named
/// `MetadataDiagnostic` cases; otherwise it throws
/// `SelectionTierUnavailable` (FoundationModelsRanker's error, re-exported)
/// rather than silently doing something the caller didn't ask for.
/// `.decision` ranks each item of the whole catalog by the P(yes) that a
/// FoundationModelsDecision `DecisionModel` gives, when a decision tier is
/// configured (`init(..., decision:)`, see `DecisionConfig`); otherwise it
/// throws `DecisionTierUnavailable`. `.auto`
/// resolves to `.decision` when a decision tier is configured, else to
/// `.selection` when a selection tier is configured, else to `.retrieval`
/// (plan.md §7 "selection when a model is configured, else retrieval", with
/// the decision tier first).
public actor MetadataSearcher<Item: SearchableMetadata> {
  /// The in-memory index built from the catalog's items at `init`.
  ///
  /// Replaced wholesale by `update(items:)` (plan.md §8, hot reload) on
  /// every real change.
  var index: MetadataIndex<Item>

  /// Which signals this searcher's retrieval tier uses.
  let signals: Set<SearchSignal>

  /// Which tier `search(intent:limit:)` uses.
  let mode: SearchMode

  /// The embedder used to embed the *query* text at search time, or `nil` for keyword-only searches.
  ///
  /// Only the query itself is embedded per search (plan.md §5); without an
  /// embedder, cosine ranking is skipped and every search
  /// degrades to keyword-only. Catalog items are embedded in batches, not
  /// per search: at index-build time via `MetadataIndex.build(items:
  /// embedder:previous:onDiagnostic:)`, and by the two catch-ups that
  /// share `startEmbedOfNewestCatalog(with:source:sharing:)` — the
  /// single-flight reload loop of `update(items:)` for the blocks a reload
  /// changed (see `ReloadEmbedLoop`), and the first search for a
  /// synchronously built index (see `startFirstEmbed()`).
  /// The same embedder instance is reused for both roles across every
  /// `update`.
  let embedder: (any PooledEmbedding)?

  /// Called for every diagnostic emitted while building the index and while searching.
  ///
  /// Currently `.duplicateId`, `.embeddingUnavailable`,
  /// `.unknownSelectedId`, and `.embedCatchUp`.
  let onDiagnostic: @Sendable (MetadataDiagnostic) -> Void

  /// This searcher's selection tier configuration (plan.md §6), or `nil` when none was supplied at `init`.
  ///
  /// Kept around (rather than only
  /// building `selectionTier` once) so `update(items:)` can rebuild the
  /// tier from the same configuration whenever the index changes.
  let selectionConfig: SelectionConfig?

  /// This searcher's decision tier configuration, or `nil` when none was
  /// supplied at `init`.
  ///
  /// The decision tier ranks each item of the live `index` at each search,
  /// so `update(items:)` keeps this value and builds
  /// nothing from it.
  let decisionConfig: DecisionConfig?

  /// The query that applies to `search(query:filter:limit:snippetLength:cursor:visible:)`
  /// when the query does not name its key, or `nil`.
  let defaultQuery: SearchQuery?

  /// The plural of the items of this catalog, for the corrective of a search
  /// that asks for the Trash, or `nil`.
  let nouns: String?

  /// The metadata of the parents of the items (see `update(parents:removing:)`).
  var parents: MetadataParents

  /// Whether this searcher reported `.parentMetadataMissing`. It reports this one
  /// time.
  var didReportMissingParents = false

  /// A selection tier paired with the index snapshot it answers over.
  ///
  /// `selectionSearch(_:intent:limit:)` re-attaches each returned id's
  /// typed `item` from `snapshot`. A plain value, not a box: the pair is
  /// immutable for the tier's whole lifetime, because every real content
  /// change replaces the pair outright.
  ///
  /// Invariant: a pair's snapshot always has content (ids, blocks)
  /// identical to its tier's own catalog, so an `item` lookup can never
  /// disagree with the catalog generation the tier answered over.
  ///
  /// `candidateCount` is the count of the items that the tier selects from.
  typealias ConfiguredSelectionTier = (
    tier: SelectionTier, snapshot: MetadataIndex<Item>, candidateCount: Int
  )

  /// This searcher's selection tier (plan.md §6), or `nil` when no `SelectionConfig` was supplied at `init`.
  ///
  /// FoundationModelsRanker's
  /// `SelectionTier` over this searcher's index (its `SelectionCatalog`
  /// conformance), paired with the index snapshot it answers over (see
  /// `ConfiguredSelectionTier`). Without one, `.selection` throws
  /// `SelectionTierUnavailable`, exactly as it did before a
  /// selection tier existed at all. The snapshot keeps
  /// `Match.item`/`Match.block` consistent even if a concurrent
  /// `update(items:)` swaps `index` while a search is suspended in the
  /// tier. Rebuilt by `update(items:)` on every real catalog change
  /// (plan.md §8): the new `SelectionTier` assembles its prefix from the
  /// new index. The tier keeps no session between searches: each
  /// selection prompt goes to a new `LanguageModelSession` on
  /// `SelectionConfig.model`.
  var selectionTier: ConfiguredSelectionTier?

  /// Whether the first search must start the embed of the catalog (see
  /// `startFirstEmbed()`).
  var firstEmbedIsPending: Bool

  /// The catalog embed whose vectors this searcher takes in place of an embed
  /// of its own (see `startFirstEmbed()`), or `nil`. Set only by
  /// `init(sharing:mode:signals:selection:decision:defaultQuery:onDiagnostic:)`.
  let sharedEmbedding: SharedCatalogEmbedding<Item>?

  /// The content of `index` that this searcher shares with each live searcher
  /// of the same content (see `LiveCatalog`), or `nil` for an empty catalog.
  var live: LiveCatalog<Item>?

  /// This searcher's reload embed loop state (see `ReloadEmbedLoop` in
  /// `MetadataSearcher+ReloadEmbedLoop.swift`).
  ///
  /// Starts `.idle`: no `update(items:)` has run yet.
  var reloadEmbedLoop: ReloadEmbedLoop

  /// Whether this searcher reported `.embeddingTokenLimitUnknown`. It reports
  /// this one time, and not for each embed chunk and each query.
  var didReportUnknownTokenLimit = false

  /// The stored catalog that this searcher saves to after each change and
  /// each embed chunk, or `nil` for a searcher with no persistence (see
  /// `MetadataSearcher+Persistence.swift`).
  let store: (any CatalogSaving<Item>)?

  /// Builds a searcher over `items`, indexing them once at `init` with no embedder.
  ///
  /// Cosine never ranks anything and every search degrades to
  /// keyword-only, reported via `.embeddingUnavailable` (plan.md §5). Use
  /// `init(items:mode:signals:embedder:selection:decision:defaultQuery:parents:onDiagnostic:)` to wire up
  /// cosine.
  ///
  /// - Parameters:
  ///   - items: the catalog's items, in first-seen-wins duplicate-id order
  ///     (forwarded to `MetadataIndex.init(items:onDiagnostic:)`).
  ///   - mode: which tier `search(intent:limit:)` uses. Defaults to
  ///     `.auto`, which falls back to `.retrieval` until a selection tier
  ///     is configured.
  ///   - signals: the signals that the retrieval tier uses. Defaults to
  ///     each signal.
  ///   - selection: this searcher's selection tier configuration (plan.md
  ///     §6), or `nil` (the default) to leave `.selection` unavailable.
  ///   - decision: this searcher's decision tier configuration, or `nil`
  ///     (the default) to leave `.decision` unavailable.
  ///   - defaultQuery: the query that applies when a query does not name
  ///     its key (see `QUERY.md`), or `nil`. Example: `not:archived`.
  ///   - nouns: the plural of the items of this catalog, for example
  ///     `"skills"`, or `nil`. With a plural, a search whose query or filter
  ///     asks for the Trash throws `SearchQueryError` with the corrective of
  ///     `Trash.searchCorrective(nouns:)`. With `nil`, the page reports
  ///     `namesTrash`.
  ///   - parents: the metadata of the parents of the items (see
  ///     `update(parents:removing:)`). Defaults to none.
  ///   - onDiagnostic: called for every diagnostic emitted while building
  ///     the index (currently only `.duplicateId`), and by later tiers as
  ///     they land. Defaults to logging via `MetadataDiagnostic.log(_:)`.
  public init(
    items: [Item],
    mode: SearchMode = .auto,
    signals: Set<SearchSignal> = SearchSignal.all,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    nouns: String? = nil,
    parents: [MetadataParent] = [],
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      items: items,
      mode: mode,
      signals: signals,
      embedder: nil,
      selection: selection,
      decision: decision,
      defaultQuery: defaultQuery,
      nouns: nouns,
      parents: parents,
      onDiagnostic: onDiagnostic,
    )
  }

  /// Builds a searcher over `items` synchronously, and embeds nothing here
  /// (plan.md §5, §8).
  ///
  /// This is the one initializer that takes `items` and an `embedder`. The
  /// index is built with no embedding. The first search, or
  /// `waitForEmbeddings()`, starts the embed, and no search waits for it. Thus a caller makes the
  /// searcher with no `await`, also from an asynchronous context, for
  /// example over a FoundationModelsExtras `PooledEmbedder`, which loads
  /// nothing until its first embed:
  ///
  ///     let searcher = MetadataSearcher(
  ///         items: catalog,
  ///         embedder: PooledEmbedder(ref: "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ"),
  ///     )
  ///
  /// Two searchers whose `PooledEmbedder`s name one model in one
  /// `ModelPool` share one loaded model: the pool loads each model one time.
  ///
  /// - Parameters:
  ///   - items: the catalog's items, in first-seen-wins duplicate-id order
  ///     (forwarded to `MetadataIndex.init(items:onDiagnostic:)`).
  ///   - mode: which tier `search(intent:limit:)` uses. Defaults to
  ///     `.auto`.
  ///   - signals: the signals that the retrieval tier uses. Defaults to
  ///     each signal.
  ///   - embedder: the embedder to embed every item's block with at the
  ///     first search, and the query with at each search. `nil` behaves
  ///     like `init(items:mode:signals:selection:decision:defaultQuery:parents:onDiagnostic:)`.
  ///   - selection: this searcher's selection tier configuration (plan.md
  ///     §6), or `nil` (the default) to leave `.selection` unavailable.
  ///   - decision: this searcher's decision tier configuration, or `nil`
  ///     (the default) to leave `.decision` unavailable.
  ///   - defaultQuery: the query that applies when a query does not name
  ///     its key (see `QUERY.md`), or `nil`. Example: `not:archived`.
  ///   - nouns: the plural of the items of this catalog, for example
  ///     `"skills"`, or `nil`. With a plural, a search whose query or filter
  ///     asks for the Trash throws `SearchQueryError` with the corrective of
  ///     `Trash.searchCorrective(nouns:)`. With `nil`, the page reports
  ///     `namesTrash`.
  ///   - parents: the metadata of the parents of the items (see
  ///     `update(parents:removing:)`). Defaults to none.
  ///   - onDiagnostic: called for every diagnostic emitted while building
  ///     the index and while searching. Defaults to logging via
  ///     `MetadataDiagnostic.log(_:)`.
  public init(
    items: [Item],
    mode: SearchMode = .auto,
    signals: Set<SearchSignal> = SearchSignal.all,
    embedder: (any PooledEmbedding)?,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    nouns: String? = nil,
    parents: [MetadataParent] = [],
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      index: MetadataIndex(items: items, onDiagnostic: onDiagnostic),
      mode: mode,
      signals: signals,
      embedder: embedder,
      selection: selection,
      decision: decision,
      defaultQuery: defaultQuery,
      nouns: nouns,
      parents: parents,
      onDiagnostic: onDiagnostic,
    )
  }

  /// Builds a searcher directly over an already-built `index`, synchronously.
  ///
  /// This is the seam
  /// `update(items:)` (plan.md §8), a consumer that must build its searcher
  /// with no `await` (a synchronous registry initializer that may start no
  /// task), and tests needing precise control over an index's embeddings
  /// (e.g. a mix of embedded and not-yet-embedded items) use instead of
  /// re-deriving the index from `items` on every call.
  ///
  /// Nothing is embedded here. With an `embedder`, every entry of `index`
  /// that carries no embedding is embedded in the background. The first search,
  /// or `waitForEmbeddings()`, starts this embed, and no search waits for it.
  ///
  /// - Parameters:
  ///   - index: the prebuilt index to search over.
  ///   - mode: which tier `search(intent:limit:)` uses. Defaults to
  ///     `.auto`.
  ///   - signals: the signals that the retrieval tier uses. Defaults to
  ///     each signal.
  ///   - embedder: the embedder to embed the query with at search time, and
  ///     `index`'s not-yet-embedded entries with at the first search.
  ///     Defaults to `nil` (keyword-only).
  ///   - selection: this searcher's selection tier configuration (plan.md
  ///     §6), or `nil` (the default) to leave `.selection` unavailable.
  ///   - decision: this searcher's decision tier configuration, or `nil`
  ///     (the default) to leave `.decision` unavailable.
  ///   - defaultQuery: the query that applies when a query does not name
  ///     its key (see `QUERY.md`), or `nil`. Example: `not:archived`.
  ///   - nouns: the plural of the items of this catalog, for example
  ///     `"skills"`, or `nil`. With a plural, a search whose query or filter
  ///     asks for the Trash throws `SearchQueryError` with the corrective of
  ///     `Trash.searchCorrective(nouns:)`. With `nil`, the page reports
  ///     `namesTrash`.
  ///   - parents: the metadata of the parents of the items (see
  ///     `update(parents:removing:)`). Defaults to none.
  ///   - onDiagnostic: called for every diagnostic emitted while searching.
  ///     Defaults to logging via `MetadataDiagnostic.log(_:)`.
  public init(
    index: MetadataIndex<Item>,
    mode: SearchMode = .auto,
    signals: Set<SearchSignal> = SearchSignal.all,
    embedder: (any PooledEmbedding)? = nil,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    nouns: String? = nil,
    parents: [MetadataParent] = [],
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      index: index,
      mode: mode,
      signals: signals,
      embedder: embedder,
      sharedEmbedding: nil,
      store: nil,
      selection: selection,
      decision: decision,
      defaultQuery: defaultQuery,
      nouns: nouns,
      parents: parents,
      onDiagnostic: onDiagnostic,
    )
  }

  /// The designated initializer that every other initializer calls. Each
  /// parameter is the same as in `init(index:mode:signals:embedder:
  /// selection:decision:defaultQuery:parents:onDiagnostic:)`, `sharedEmbedding` is the shared catalog
  /// embed whose vectors this searcher takes, or `nil`, and `store` is the
  /// stored catalog to save to, or `nil`. With `embedsAtFirstSearch`
  /// `false`, the first search starts no embed: the caller starts the reload
  /// embed loop instead. It records the size of `index` in the
  /// `RegistryTelemetry.MetricName.catalogSize` gauge.
  init(
    index: MetadataIndex<Item>,
    mode: SearchMode,
    signals: Set<SearchSignal>,
    embedder: (any PooledEmbedding)?,
    sharedEmbedding: SharedCatalogEmbedding<Item>?,
    store: (any CatalogSaving<Item>)?,
    embedsAtFirstSearch: Bool = true,
    selection: SelectionConfig?,
    decision: DecisionConfig?,
    defaultQuery: SearchQuery?,
    nouns: String? = nil,
    parents: [MetadataParent] = [],
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void,
  ) {
    self.index = index
    live = LiveCatalogs.join(index)
    self.mode = mode
    self.signals = signals
    self.embedder = embedder
    self.sharedEmbedding = sharedEmbedding
    self.store = store
    self.onDiagnostic = onDiagnostic
    selectionConfig = selection
    decisionConfig = decision
    self.defaultQuery = defaultQuery
    self.nouns = nouns
    self.parents = MetadataParents(keys: Item.keysFromParent, parents: parents)
    firstEmbedIsPending = embedsAtFirstSearch
    reloadEmbedLoop = .idle
    selectionTier = Self.buildSelectionTierIfConfigured(
      config: selection, index: index, onDiagnostic: onDiagnostic,
    )
    RegistryTelemetry.recordCatalogSize(index.count)
  }

  /// Builds FoundationModelsRanker's `SelectionTier` over `index` when
  /// `config` is non-`nil`, or returns `nil` otherwise.
  ///
  /// The tier is built over `index`'s `SelectionCatalog` conformance, paired
  /// with `index` itself as the snapshot
  /// `selectionSearch(_:intent:limit:)` re-attaches typed items from
  /// (see `ConfiguredSelectionTier`) — the one piece of tier construction
  /// both the designated initializer and `update(items:)` (plan.md §8,
  /// hot reload) need whenever the underlying index changes: the new tier
  /// assembles its prefix from `index`, and caches nothing between
  /// searches. Each selection prompt goes to a new `LanguageModelSession`
  /// on `config.model`. The tier's `RankDiagnostic`s are mapped into the
  /// same-named `MetadataDiagnostic` cases.
  ///
  /// The tier itself ranks nothing: the model picks the ids. Under budget
  /// the tier sends one prompt, and over budget it sends one prompt for
  /// each run of the catalog. Thus it needs neither the signals nor
  /// the embedder that the retrieval tier of this searcher uses.
  ///
  /// `static`, not an instance method: the synchronous designated
  /// initializer builds the pair from its own parameters, and SE-0327's
  /// flow-sensitive actor-init isolation forbids writing `selectionTier`
  /// after any method call on `self` — so an instance-method form could
  /// never be shared with `init` at all.
  ///
  /// - Parameters:
  ///   - config: the selection tier configuration to build against, or
  ///     `nil` when this searcher has no selection tier.
  ///   - index: the catalog index the new tier answers `search(intent:
  ///     limit:)` calls over, and the paired snapshot.
  ///   - onDiagnostic: called for every diagnostic the new tier emits.
  /// - Returns: a freshly constructed selection tier over `index`, paired
  ///   with its snapshot — or `nil` when `config` is `nil`.
  static func buildSelectionTierIfConfigured(
    config: SelectionConfig?,
    index: MetadataIndex<Item>,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void,
  ) -> ConfiguredSelectionTier? {
    guard let config else { return nil }
    return (
      tier: SelectionTier(
        catalog: index,
        config: config,
        onDiagnostic: { onDiagnostic(MetadataDiagnostic($0)) },
      ),
      snapshot: index,
      candidateCount: index.count,
    )
  }
}
