import FoundationModelsExtras

/// The persistence option of `MetadataSearcher` and `SharedCatalogEmbedding`
/// (plan.md decision #10): the catalog and its vectors in a folder.
extension MetadataSearcher where Item: Codable {
  /// Builds a searcher over the catalog stored in `persistence.folder`, and
  /// saves each later change there.
  ///
  /// At its start, the searcher reads the stored items, their keyword
  /// statistics and their vectors. It embeds nothing and calls the caller
  /// for nothing, so a catalog of 100,000 items is searchable with cosine in
  /// a few seconds, not after a new embed of each item. An entry that was
  /// stored with no vector (for example after a crash during an embed) is
  /// embedded in the background by the reload embed loop; the searches in
  /// the interim rank it with the keyword signals only.
  ///
  /// The stored catalog is dropped, with a `.storedCatalogDropped`
  /// diagnostic, when its format is old, when it was written for another
  /// `persistence.embeddingModelID`, or when it is damaged. The searcher then
  /// starts empty, and the next update of the caller builds the catalog
  /// again. With an empty folder, the searcher starts empty.
  ///
  /// After each `update(items:)` or `update(upserting:removing:)` that
  /// changes the catalog, and after each embed chunk, the searcher saves on
  /// a background queue, off the path of the caller (see `waitForSaves()`).
  /// A crash keeps the last state that was written. A failed write reports
  /// `.catalogSaveFailed`.
  ///
  /// The search, the ranking, the tiers and the updates are the same as for
  /// a searcher with no persistence.
  ///
  /// - Parameters:
  ///   - persistence: the folder and the id of the embedding model of
  ///     `embedder`.
  ///   - mode: which tier `search(intent:limit:)` uses. Defaults to `.auto`.
  ///   - signals: the signals that the retrieval tier uses. Defaults to
  ///     each signal.
  ///   - embedder: the embedder for the queries, and for the items that
  ///     have no stored vector. `nil` keeps the stored vectors and ranks with
  ///     the keyword signals only.
  ///   - selection: this searcher's selection tier configuration, or `nil`.
  ///   - decision: this searcher's decision tier configuration, or `nil`.
  ///   - defaultQuery: the query that applies when a query does not name
  ///     its key (see `QUERY.md`), or `nil`. Example: `not:archived`.
  ///   - nouns: the plural of the items of this catalog, for example
  ///     `"skills"`, or `nil`. With a plural, a search whose query or filter
  ///     asks for the Trash throws `SearchQueryError` with the corrective of
  ///     `Trash.searchCorrective(nouns:)`. With `nil`, the page reports
  ///     `namesTrash`.
  ///   - parents: the metadata of the parents of the items (see
  ///     `update(parents:removing:)`). Defaults to none.
  ///   - onDiagnostic: called for every diagnostic, also those of the
  ///     stored catalog. Defaults to logging via `MetadataDiagnostic.log(_:)`.
  public init(
    persistence: CatalogPersistence,
    mode: SearchMode = .auto,
    signals: Set<SearchSignal> = SearchSignal.all,
    embedder: (any PooledEmbedding)?,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    nouns: String? = nil,
    parents: [MetadataParent] = [],
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) async {
    let store = CatalogStore<Item>(persistence: persistence, onDiagnostic: onDiagnostic)
    let index = await store.load()
    self.init(
      index: index,
      mode: mode,
      signals: signals,
      embedder: embedder,
      sharedEmbedding: nil,
      store: store,
      embedsAtFirstSearch: false,
      selection: selection,
      decision: decision,
      defaultQuery: defaultQuery,
      nouns: nouns,
      parents: parents,
      onDiagnostic: onDiagnostic,
    )
    if let embedder, index.pendingEmbeddingCount > 0 {
      startEmbedOfNewestCatalog(with: embedder)
    }
  }
}

extension MetadataSearcher {
  /// Returns when the catalog and its vectors are written to the folder, or
  /// the write failed.
  ///
  /// This is the one call for a process that ends. It waits for the embed that
  /// an update started (`waitForEmbeddings()`), and then for each save. An
  /// embed that fails leaves its items in the folder with no vectors.
  ///
  /// A searcher with no persistence has nothing to save, and returns at once.
  public func waitForSaves() async {
    guard let store else { return }
    await waitForEmbeddings()
    await store.waitForSaves()
  }
}

extension SharedCatalogEmbedding where Item: Codable {
  /// Makes a shared catalog embed over the catalog stored in
  /// `persistence.folder`. Each searcher built over it with
  /// `MetadataSearcher.init(sharing:mode:signals:selection:decision:defaultQuery:onDiagnostic:)`
  /// saves its changes there.
  ///
  /// The stored items and vectors are read here, with no embed. The first
  /// search of any sharing searcher embeds the stored entries that have no
  /// vector, one time, as for a shared embed with no persistence. The stored
  /// catalog is dropped on the same terms as for
  /// `MetadataSearcher.init(persistence:mode:signals:embedder:selection:decision:defaultQuery:parents:onDiagnostic:)`.
  ///
  /// Each sharing searcher saves after each change and each embed. A save
  /// writes only what differs from the stored catalog, so when the sharing
  /// searchers get the same updates, each change is written one time. When
  /// they get different updates, the stored catalog is the newest catalog
  /// that any of them saved.
  ///
  /// - Parameters:
  ///   - persistence: the folder and the id of the embedding model of
  ///     `embedder`.
  ///   - embedder: the embedder for the catalog, for each query, and for the
  ///     reloads of each sharing searcher.
  ///   - onDiagnostic: called with `.embedCatchUp` when the catalog embed
  ///     starts, and with the diagnostics of the stored catalog. Defaults to
  ///     logging via `MetadataDiagnostic.log(_:)`.
  @available(
    *, deprecated,
    message: "Make each searcher with the same items and the same embedder. They share one embed."
  )
  public init(
    persistence: CatalogPersistence,
    embedder: any PooledEmbedding,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) async {
    await self.init(
      store: CatalogStore<Item>(persistence: persistence, onDiagnostic: onDiagnostic),
      embedder: embedder, onDiagnostic: onDiagnostic)
  }

  /// Makes a shared catalog embed over a stored catalog.
  init(
    store: CatalogStore<Item>, embedder: any PooledEmbedding,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void,
  ) async {
    let index = await store.load()
    self.init(index: index, embedder: embedder, store: store, onDiagnostic: onDiagnostic)
  }

  /// Returns when each save of the sharing searchers so far is written to
  /// the folder, or failed.
  public nonisolated func waitForSaves() async {
    await store?.waitForSaves()
  }
}
