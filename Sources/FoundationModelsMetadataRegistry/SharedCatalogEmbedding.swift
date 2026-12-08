import FoundationModelsExtras

/// One catalog embed that two or more `MetadataSearcher`s share
/// (plan.md §5, §8).
///
/// A consumer that must build its searchers with no `await` uses
/// `MetadataSearcher.init(index:mode:signals:embedder:selection:decision:defaultQuery:parents:onDiagnostic:)`
/// over a not-yet-embedded index. Each searcher built that way embeds the
/// whole catalog at its own first search, so two searchers over one catalog
/// embed it two times. Build one `SharedCatalogEmbedding` from the index and
/// the embedder, and give it to each searcher through
/// `MetadataSearcher.init(sharing:mode:signals:selection:decision:defaultQuery:onDiagnostic:)`.
/// Then the catalog is embedded one time in total:
///
/// ```swift
/// let shared = SharedCatalogEmbedding(index: MetadataIndex(items: items), embedder: embedder)
/// let hints = MetadataSearcher(sharing: shared, mode: .retrieval, signals: [.bm25, .cosine])
/// let discovery = MetadataSearcher(sharing: shared)
/// ```
///
/// The init is synchronous and embeds nothing. The first search of any
/// sharing searcher starts the catalog embed. The embed is single flight,
/// and no search waits for it. A failed embed is not tried again
/// for the life of this value, and each sharing searcher stays keyword-only.
public actor SharedCatalogEmbedding<Item: SearchableMetadata> {
  /// Where the one catalog embed of this value stands.
  ///
  /// One enum rather than an optional task, so "not started" is a named
  /// state and not a missing value.
  enum CatalogEmbed {
    /// No search has asked for the catalog embed yet.
    case pending

    /// A search started the catalog embed. `task` returns the embedded
    /// batch, or `nil` when nothing was pending or the embed failed.
    /// Every later caller awaits the same `task`, also after it
    /// completed, so the catalog is embedded one time only.
    case started(Task<MetadataIndex<Item>.EmbeddedBatch?, Never>)
  }

  /// The index that each sharing searcher starts from. It is not embedded
  /// here: the catalog embed embeds its pending entries.
  nonisolated let index: MetadataIndex<Item>

  /// The embedder for the catalog embed, and for the queries and reloads of
  /// each sharing searcher.
  nonisolated let embedder: any PooledEmbedding

  /// The stored catalog that each sharing searcher saves to, or `nil` for
  /// a shared embed with no persistence.
  nonisolated let store: (any CatalogSaving<Item>)?

  /// Called with `.embedCatchUp` one time, when the catalog embed starts.
  let onDiagnostic: @Sendable (MetadataDiagnostic) -> Void

  /// The state of the one catalog embed (see `CatalogEmbed`).
  private var catalogEmbed: CatalogEmbed

  /// Makes a shared catalog embed over `index`, synchronously.
  ///
  /// Nothing is embedded here. The first search of a searcher built with
  /// `MetadataSearcher.init(sharing:mode:signals:selection:decision:defaultQuery:onDiagnostic:)`
  /// over this value starts the catalog embed.
  ///
  /// - Parameters:
  ///   - index: the catalog index that the sharing searchers search. Its
  ///     entries with no embedding are embedded one time, at the first
  ///     search of any sharing searcher.
  ///   - embedder: the embedder for the catalog, for each query, and for
  ///     the reloads of each sharing searcher.
  ///   - onDiagnostic: called with `.embedCatchUp(pending:total:)` one time,
  ///     when the catalog embed starts. The sharing searchers do not report
  ///     the catalog embed themselves. Defaults to logging via
  ///     `MetadataDiagnostic.log(_:)`.
  @available(
    *, deprecated,
    message: "Make each searcher with the same items and the same embedder. They share one embed."
  )
  public init(
    index: MetadataIndex<Item>,
    embedder: any PooledEmbedding,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(index: index, embedder: embedder, store: nil, onDiagnostic: onDiagnostic)
  }

  /// The initializer that each other initializer calls.
  ///
  /// - Parameters:
  ///   - index: the catalog index that the sharing searchers search.
  ///   - embedder: the embedder for the catalog, the queries and the reloads.
  ///   - store: the stored catalog that the sharing searchers save to, or `nil`.
  ///   - onDiagnostic: called with `.embedCatchUp` one time.
  init(
    index: MetadataIndex<Item>,
    embedder: any PooledEmbedding,
    store: (any CatalogSaving<Item>)?,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.index = index
    self.embedder = embedder
    self.store = store
    self.onDiagnostic = onDiagnostic
    catalogEmbed = .pending
  }

  /// Returns the embedded batch of the pending entries of `index`, and embeds them on the first call only.
  ///
  /// The first call starts the catalog embed in a stored `Task`, through
  /// `MetadataIndex.embedPendingEntries(with:source:onDiagnostic:)`, with
  /// the `shared` embed source for its span. Every other
  /// call, concurrent or later, awaits that same task. The task is not
  /// cancelled when a caller is cancelled, so one cancelled search does not
  /// cancel the embed that the other searchers wait for. Each sharing
  /// searcher merges the batch into its own index with
  /// `MetadataIndex.merge(_:)`.
  ///
  /// - Returns: the one embedded batch, or `nil` when no entry of `index`
  ///   was pending or the embed failed.
  func embeddedBatch() async -> MetadataIndex<Item>.EmbeddedBatch? {
    switch catalogEmbed {
    case .started(let task):
      return await task.value
    case .pending:
      let index = index
      let embedder = embedder
      let onDiagnostic = onDiagnostic
      let task = Task {
        let batch = await index.embedPendingEntries(
          with: embedder, source: .shared, onDiagnostic: onDiagnostic)
        if batch?.knowsTokenLimit == false { onDiagnostic(.embeddingTokenLimitUnknown) }
        return batch
      }
      catalogEmbed = .started(task)
      return await task.value
    }
  }
}

extension MetadataSearcher {
  /// Builds a searcher synchronously over the index of `shared`, and shares
  /// the catalog embed of `shared` with every other searcher
  /// built over it.
  ///
  /// Use this initializer when two or more searchers must search one
  /// catalog with different `mode`s or `signals`, and must be built with no
  /// `await`. Each searcher built with `init(index:mode:signals:embedder:
  /// selection:decision:defaultQuery:parents:onDiagnostic:)` embeds the catalog at its own first search.
  /// Searchers built with this initializer over one `shared` value cause
  /// one catalog embed in total.
  ///
  /// Nothing is embedded here. The first `search(intent:limit:)` of any
  /// sharing searcher starts the catalog embed of `shared` (single flight),
  /// and each sharing searcher merges the vectors of that one embed into its
  /// own index. No search waits for it. The rankings are the same
  /// as the rankings of a searcher that ran its own catch-up. When the
  /// shared embed fails, each sharing searcher stays keyword-only, and
  /// `shared` does not embed the catalog again.
  ///
  /// Each searcher keeps its own index after its first search:
  /// `update(items:)` on one sharing searcher changes only that searcher,
  /// and embeds its reload through the embedder of `shared`.
  ///
  /// - Parameters:
  ///   - shared: the shared catalog embed. It supplies the index, and the
  ///     embedder for the catalog, for queries and for reloads.
  ///   - mode: which tier `search(intent:limit:)` uses. Defaults to
  ///     `.auto`.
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
  ///   - onDiagnostic: called for every diagnostic emitted while searching.
  ///     The shared catalog embed reports `.embedCatchUp` through the
  ///     `onDiagnostic` of `shared`, not through this one. Defaults to
  ///     logging via `MetadataDiagnostic.log(_:)`.
  public init(
    sharing shared: SharedCatalogEmbedding<Item>,
    mode: SearchMode = .auto,
    signals: Set<SearchSignal> = SearchSignal.all,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    nouns: String? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      index: shared.index,
      mode: mode,
      signals: signals,
      embedder: shared.embedder,
      sharedEmbedding: shared,
      store: shared.store,
      selection: selection,
      decision: decision,
      defaultQuery: defaultQuery,
      nouns: nouns,
      onDiagnostic: onDiagnostic,
    )
  }
}
