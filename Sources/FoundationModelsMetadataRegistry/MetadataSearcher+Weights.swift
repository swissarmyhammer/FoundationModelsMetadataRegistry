import FoundationModelsExtras

// The deprecated weights. They go away when no caller sets one (Search 7).

/// The weights of the signals. The ranking rule has no weight (see
/// `RetrievalScorer`), so only "zero" and "above zero" are different.
@available(
  *, deprecated, message: "Use a `Set<SearchSignal>`. The size of a weight has no effect."
)
public typealias Weights = SignalWeights

extension SearchSignal {
  /// The signals with a weight above zero.
  static func inUse(_ weights: SignalWeights) -> Set<SearchSignal> {
    var signals: Set<SearchSignal> = []
    if weights.bm25 > 0 { signals.insert(.bm25) }
    if weights.trigram > 0 { signals.insert(.trigram) }
    if weights.cosine > 0 { signals.insert(.cosine) }
    return signals
  }
}

extension MetadataSearcher {
  /// The same searcher with a set of signals.
  @available(*, deprecated, message: "Use `signals:`. The size of a weight has no effect.")
  public init(
    items: [Item],
    mode: SearchMode = .auto,
    weights: Weights,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      items: items, mode: mode, signals: SearchSignal.inUse(weights),
      selection: selection, decision: decision, defaultQuery: defaultQuery,
      onDiagnostic: onDiagnostic)
  }

  /// The same searcher with a set of signals.
  @available(*, deprecated, message: "Use `signals:`. The size of a weight has no effect.")
  public init(
    items: [Item],
    mode: SearchMode = .auto,
    weights: Weights,
    embedder: (any PooledEmbedding)?,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      items: items, mode: mode, signals: SearchSignal.inUse(weights),
      embedder: embedder, selection: selection, decision: decision, defaultQuery: defaultQuery,
      onDiagnostic: onDiagnostic)
  }

  /// The same searcher with a set of signals.
  @available(*, deprecated, message: "Use `signals:`. The size of a weight has no effect.")
  public init(
    index: MetadataIndex<Item>,
    mode: SearchMode = .auto,
    weights: Weights,
    embedder: (any PooledEmbedding)? = nil,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      index: index, mode: mode, signals: SearchSignal.inUse(weights),
      embedder: embedder, selection: selection, decision: decision, defaultQuery: defaultQuery,
      onDiagnostic: onDiagnostic)
  }

  /// The same searcher with a set of signals.
  @available(*, deprecated, message: "Use `signals:`. The size of a weight has no effect.")
  public init(
    sharing shared: SharedCatalogEmbedding<Item>,
    mode: SearchMode = .auto,
    weights: Weights,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    self.init(
      sharing: shared, mode: mode, signals: SearchSignal.inUse(weights),
      selection: selection, decision: decision, defaultQuery: defaultQuery,
      onDiagnostic: onDiagnostic)
  }
}

extension MetadataSearcher where Item: Codable {
  /// The same searcher with a set of signals.
  @available(*, deprecated, message: "Use `signals:`. The size of a weight has no effect.")
  public init(
    persistence: CatalogPersistence,
    mode: SearchMode = .auto,
    weights: Weights,
    embedder: (any PooledEmbedding)?,
    selection: SelectionConfig? = nil,
    decision: DecisionConfig? = nil,
    defaultQuery: SearchQuery? = nil,
    onDiagnostic: @escaping @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) async {
    await self.init(
      persistence: persistence, mode: mode, signals: SearchSignal.inUse(weights),
      embedder: embedder, selection: selection, decision: decision, defaultQuery: defaultQuery,
      onDiagnostic: onDiagnostic)
  }
}
