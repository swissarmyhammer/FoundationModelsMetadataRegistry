import FoundationModelsExtras

/// One pass of a catalog embed. A searcher embeds its catalog, or takes the
/// vectors of another live searcher with the same content and the same embedder
/// (`LiveCatalog`).
extension MetadataSearcher {
  /// What this searcher does next in a pass.
  enum EmbedTurn {
    /// Embed the pending entries. The lead is `nil` for an embedder with no
    /// identity: its vectors are not shared.
    case embed(EmbedLead<Item>?)

    /// Wait for the searcher that embeds, and ask again.
    case wait(EmbedFlight)
  }

  /// Embeds each pending entry of a searcher, or takes its vectors from another
  /// searcher.
  ///
  /// The pass ends when nothing is pending, when an embed of this searcher
  /// fails, or when the searcher went away. A failed embed of another searcher
  /// does not end it: this searcher then embeds.
  ///
  /// - Parameters:
  ///   - embedder: the embedder of the searcher.
  ///   - source: the path that started the pass, for the embed span.
  ///   - searcher: gives the searcher, or `nil` when it went away. The pass
  ///     holds it only while it embeds one chunk.
  static func runEmbedPass(
    with embedder: any PooledEmbedding,
    source: RegistryTelemetry.EmbedSource,
    of searcher: @Sendable () -> MetadataSearcher?,
  ) async {
    while let turn = await searcher()?.nextEmbedTurn(with: embedder) {
      switch turn {
      case .wait(let flight):
        await flight.wait()
      case .embed(let lead):
        while await searcher()?.embedNextChunk(with: embedder, source: source) == true {}
        lead?.end(with: await searcher()?.completeVectors(for: lead))
        return
      }
    }
  }

  /// Decides what this searcher does next, and takes the vectors that another
  /// searcher completed.
  ///
  /// - Parameter embedder: the embedder of this searcher.
  /// - Returns: what to do, or `nil` when nothing is pending.
  private func nextEmbedTurn(with embedder: any PooledEmbedding) -> EmbedTurn? {
    guard index.pendingEmbeddingCount > 0 else { return nil }
    guard let live, let identity = embedder.embeddingIdentity else { return .embed(nil) }
    switch live.turn(for: identity) {
    case .embed(let lead): return .embed(lead)
    case .wait(let flight): return .wait(flight)
    case .take(let vectors):
      index.takeVectors(vectors, of: live.index)
      store?.save(index)
      return nil
    }
  }

  /// The vectors of this searcher, when they are the complete vectors of the
  /// content of `lead`.
  ///
  /// - Parameter lead: the lead that ends.
  /// - Returns: the vectors, or `nil` when an embed failed or the content
  ///   changed during the embed.
  private func completeVectors(for lead: EmbedLead<Item>?) -> PartEmbeddings? {
    guard let live, live === lead?.catalog, index.pendingEmbeddingCount == 0 else { return nil }
    return index.vectors(inSlotsOf: live.index)
  }
}
