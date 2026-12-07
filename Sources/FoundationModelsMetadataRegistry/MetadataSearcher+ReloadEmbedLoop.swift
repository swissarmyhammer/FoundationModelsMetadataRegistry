import FoundationModelsExtras

/// The single-flight reload embed loop of `MetadataSearcher.update(items:)`
/// (plan.md §8): a burst of updates embeds only the newest catalog.
extension MetadataSearcher {
  /// Where the single-flight embed loop of `update(items:)` stands (plan.md §8).
  ///
  /// A burst of `update(items:)` calls can arrive while an embed is in
  /// flight. Each call replaces `index` at once, so only the newest catalog
  /// is worth an embed. One loop embeds at a time. A call that arrives
  /// while the loop embeds records that a newer catalog is pending, and
  /// returns. When the embed in flight ends, the loop reads
  /// the pending ids of the current `index` again and embeds them one more
  /// time. Thus a burst of N calls causes at most two embed calls: the one
  /// in flight and one for the newest catalog.
  ///
  /// One enum rather than a flag beside an optional task, so "no loop" and
  /// "a newer catalog is pending" can never hold at once.
  enum ReloadEmbedLoop {
    /// No embed loop runs. The next `update(items:)` that has pending
    /// embeddings starts one.
    case idle

    /// A loop runs `task`, and no catalog arrived after the embed in
    /// flight started. The loop stops when that embed ends.
    case running(Task<Void, Never>)

    /// A loop runs `task`, and an `update(items:)` call replaced the
    /// catalog after the embed in flight started. The loop embeds the
    /// pending ids of the current `index` one more time when that embed
    /// ends.
    case runningWithNewerCatalog(Task<Void, Never>)
  }

  /// Returns when the embed of the catalog is done, or failed.
  ///
  /// No search waits for the embed, and no update does. Until the embed is done,
  /// a search ranks the items with no vector by the keyword signals. Use this
  /// call when the vectors must be there, for example in a test. On a new
  /// searcher, it also starts the embed. A process that ends calls only
  /// `waitForSaves()`, which waits for the embed too.
  ///
  /// A searcher with no embedder, or with nothing to embed, returns at once.
  public func waitForEmbeddings() async {
    startFirstEmbed()
    while true {
      switch reloadEmbedLoop {
      case .idle: return
      case .running(let task), .runningWithNewerCatalog(let task): await task.value
      }
    }
  }

  /// Starts the embed of a searcher that a synchronous initializer made. Only
  /// the first call has an effect, and an update before it does the same work.
  /// Returns at once.
  ///
  /// A searcher made with `init(sharing:mode:signals:selection:decision:defaultQuery:onDiagnostic:)`
  /// takes the vectors of the one embed of its `SharedCatalogEmbedding`.
  func startFirstEmbed() {
    guard firstEmbedIsPending else { return }
    firstEmbedIsPending = false
    guard let embedder, index.pendingEmbeddingCount > 0 else { return }
    startEmbedOfNewestCatalog(with: embedder, source: .firstSearch, sharing: sharedEmbedding)
  }

  /// Starts the reload embed loop (see `ReloadEmbedLoop`), or tells the loop
  /// in flight that a newer catalog is pending. Returns at once.
  ///
  /// The loop holds this searcher only while it embeds one chunk. Thus the
  /// embed of a searcher that nobody uses stops after the chunk in flight.
  ///
  /// - Parameters:
  ///   - embedder: the embedder the loop embeds with.
  ///   - source: the path that starts the embed, for the embed span.
  ///   - shared: the shared embed whose vectors the first pass takes, or `nil`
  ///     for a first pass that embeds. When the shared embed failed, the items
  ///     stay pending for the next update.
  func startEmbedOfNewestCatalog(
    with embedder: any PooledEmbedding, source: RegistryTelemetry.EmbedSource = .reload,
    sharing shared: SharedCatalogEmbedding<Item>? = nil,
  ) {
    switch reloadEmbedLoop {
    case .idle:
      reloadEmbedLoop = .running(
        Task { [weak self] in
          if let shared {
            let batch = await shared.embeddedBatch()
            await self?.take(batch)
          } else {
            await Self.runEmbedPass(with: embedder, source: source) { [weak self] in self }
          }
          while await self?.startsNextPass() == true {
            await Self.runEmbedPass(with: embedder, source: .reload) { [weak self] in self }
          }
        })
    case .running(let task), .runningWithNewerCatalog(let task):
      reloadEmbedLoop = .runningWithNewerCatalog(task)
    }
  }

  /// Merges the vectors of a shared embed into the live `index`.
  private func take(_ batch: MetadataIndex<Item>.EmbeddedBatch?) {
    guard let batch else { return }
    index.merge(batch)
    store?.save(index)
  }

  /// Ends one pass of the reload embed loop.
  ///
  /// A pass embeds until nothing is pending or an embed fails. The loop makes
  /// one more pass only when an update changed the catalog during the pass, so
  /// an embed that fails does not repeat forever. Otherwise this marks the
  /// loop `.idle`. The check and the mark are one step of the actor, so an
  /// update that arrives later starts a new loop and is never lost.
  ///
  /// - Returns: whether the loop must make one more pass.
  private func startsNextPass() -> Bool {
    guard case .runningWithNewerCatalog(let task) = reloadEmbedLoop else {
      reloadEmbedLoop = .idle
      return false
    }
    reloadEmbedLoop = .running(task)
    return true
  }
}
