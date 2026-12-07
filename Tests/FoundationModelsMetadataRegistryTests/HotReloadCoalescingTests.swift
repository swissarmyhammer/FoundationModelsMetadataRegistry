import Testing

@testable import FoundationModelsMetadataRegistry

/// A burst of `MetadataSearcher.update(items:)` calls that arrives while an
/// embed is in flight (plan.md §8): the searcher embeds only the newest
/// catalog, never the catalogs between the first and the newest. Shares the
/// `FixtureItem` fixture of `HotReloadTests`.
extension HotReloadTests {
  // MARK: - Fixtures

  /// The number of `update(items:)` calls the burst sends while the first embed is blocked.
  static let burstUpdateCount = 5

  /// The item of the first catalog. Only the embed of its text blocks on the gate.
  static let firstBurstItem = FixtureItem(id: "first", block: "first catalog block")

  /// An item that every burst catalog holds, and the first catalog does not.
  static let sharedBurstItem = FixtureItem(id: "shared", block: "shared burst block")

  /// The catalog that update `number` of the burst sends.
  ///
  /// - Parameter number: the position of the update in the burst, from 1.
  /// - Returns: `sharedBurstItem` and one item that only this update sends.
  static func burstCatalog(_ number: Int) -> [FixtureItem] {
    [sharedBurstItem, FixtureItem(id: "burst-\(number)", block: "burst block \(number)")]
  }

  /// A searcher whose first embed is blocked while a burst of updates arrives.
  struct BlockedBurst {
    /// The searcher under test.
    let searcher: MetadataSearcher<FixtureItem>

    /// The embedder that records every embed call of `searcher`.
    let embedder: GatedEmbedder

    /// The gate that holds the embed of the first catalog.
    let gate: EmbedGate

    /// Releases the gate and waits for the embed of the newest catalog.
    func finish() async {
      await gate.release()
      await searcher.waitForEmbeddings()
    }
  }

  /// Starts one update, blocks its embed, and then sends `burstUpdateCount` more updates.
  ///
  /// Each update returns before its embed, so each one arrives while the first
  /// embed is blocked.
  ///
  /// - Parameter recorder: the recorder that receives every diagnostic of the searcher.
  /// - Returns: the blocked burst. The caller must call `finish()`.
  static func startBlockedBurst(recorder: DiagnosticRecorder) async -> BlockedBurst {
    let gate = EmbedGate()
    let embedder = GatedEmbedder(
      vectorsByText: [:],
      gate: gate,
      gatedTexts: [firstBurstItem.block],
    )
    let searcher = MetadataSearcher(
      items: [FixtureItem](),
      mode: .retrieval,
      embedder: embedder,
      onDiagnostic: { recorder.record($0) },
    )

    await searcher.update(items: [firstBurstItem])
    await gate.waitForStart()
    for number in 1...burstUpdateCount {
      await searcher.update(items: burstCatalog(number))
    }
    return BlockedBurst(searcher: searcher, embedder: embedder, gate: gate)
  }

  // MARK: - Tests

  @Test(.timeLimit(.minutes(1)))
  func burstEmbedsOnlyTheNewestCatalog() async {
    let recorder = DiagnosticRecorder()
    let burst = await Self.startBlockedBurst(recorder: recorder)

    await burst.finish()

    // The embed in flight, then one embed for the newest catalog: no
    // embed for any catalog between them.
    let newestTexts = Self.burstCatalog(Self.burstUpdateCount).map(\.block)
    #expect(burst.embedder.embeddedBatches == [[Self.firstBurstItem.block], newestTexts])
    // One `.embedCatchUp` for each real embed call, not one for each update.
    #expect(
      recorder.diagnostics == [
        .embedCatchUp(pending: 1, total: 1),
        .embedCatchUp(pending: newestTexts.count, total: newestTexts.count),
      ],
    )
  }

  @Test(.timeLimit(.minutes(1)))
  func burstLeavesNoPendingEmbeddings() async {
    let burst = await Self.startBlockedBurst(recorder: DiagnosticRecorder())

    await burst.finish()

    let index = await burst.searcher.index
    #expect(index.ids == Self.burstCatalog(Self.burstUpdateCount).map(\.id))
    #expect(index.pendingEmbeddings().ids.isEmpty)
    for id in index.ids {
      #expect(index.embedding(forID: id) != nil)
    }
  }

  @Test(.timeLimit(.minutes(1)))
  func keywordSearchSeesEachUpdateAtOnce() async throws {
    let burst = await Self.startBlockedBurst(recorder: DiagnosticRecorder())
    let newestItem = try #require(Self.burstCatalog(Self.burstUpdateCount).last)

    // The first embed is still blocked, so only the keyword index can
    // find the item that only the newest update added.
    let matches = try await burst.searcher.matches(intent: newestItem.block, limit: 5)

    await burst.finish()
    #expect(matches.first?.id == newestItem.id)
    #expect(matches.first?.rankSignals?.cosine == 0.0)
  }
}
