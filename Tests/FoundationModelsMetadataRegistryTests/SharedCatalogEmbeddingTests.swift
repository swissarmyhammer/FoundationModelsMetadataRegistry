import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for `SharedCatalogEmbedding` and `MetadataSearcher.init(sharing:
/// mode:signals:selection:decision:defaultQuery:onDiagnostic:)` (plan.md §5, §8): two or more
/// searchers that are built synchronously over one index share one
/// first-search embed of the catalog. Every embedder here is a scripted fake
/// behind the `PooledEmbedding` seam.
struct SharedCatalogEmbeddingTests {
  typealias FixtureItem = EmbeddingTests.FixtureItem

  // MARK: - Fixtures

  /// The catalog that every test in this suite searches. No item carries an
  /// embedding when the index is built.
  static let catalog = [
    FixtureItem(id: "commit", block: "records a snapshot of staged changes"),
    FixtureItem(id: "status", block: "reports the state of the working tree"),
    FixtureItem(id: "push", block: "uploads local commits to a remote"),
    FixtureItem(id: "log", block: "shows the history of commits"),
  ]

  /// The rendered blocks of `catalog`, in catalog order. This is the one
  /// batch that a catalog embed gives to the embedder.
  static let catalogBlocks = catalog.map(\.block)

  /// Three fixed queries. Each query has a vector in `vectorsByText`, so
  /// cosine contributes to each ranking.
  static let queries = ["save my work", "send to the server", "working tree"]

  /// The `limit` of every search in this suite. It is larger than the
  /// catalog, so no result is cut and each test reads the full ranking.
  static let searchLimit = 10

  /// The vector of each catalog block and each query.
  static let vectorsByText: [String: [Float]] = [
    catalog[0].block: [1, 0, 0],
    catalog[1].block: [0, 1, 0],
    catalog[2].block: [0, 0, 1],
    catalog[3].block: [1, 1, 0],
    queries[0]: [1, 0, 0],
    queries[1]: [0, 0, 1],
    queries[2]: [0, 1, 0],
  ]

  /// Two different weight sets for the ranking parity test.
  static let signalSets: [Set<SearchSignal>] = [SearchSignal.all, [.bm25, .cosine]]

  /// A counting `FakeEmbedder` that maps each text in `vectorsByText`.
  static func countingEmbedder() -> FakeEmbedder {
    FakeEmbedder(vectorsByText: vectorsByText)
  }

  /// The error that the failing embedder throws.
  struct EmbedFailure: Error {}

  // MARK: - One catalog embed for two searchers

  @Test
  func twoSharingSearchersEmbedTheCatalogOneTime() async throws {
    let embedder = Self.countingEmbedder()
    let shared = SharedCatalogEmbedding(
      index: MetadataIndex(items: Self.catalog), embedder: embedder, store: nil)
    let first = MetadataSearcher(sharing: shared)
    let second = MetadataSearcher(sharing: shared)
    // Construction embeds nothing.
    #expect(embedder.embeddedBatches.isEmpty)

    await first.waitForEmbeddings()
    await second.waitForEmbeddings()
    _ = try await first.matches(intent: Self.queries[0], limit: Self.searchLimit)
    _ = try await second.matches(intent: Self.queries[1], limit: Self.searchLimit)

    // One catalog batch in total, then one query batch for each search.
    #expect(embedder.embeddedBatches == [Self.catalogBlocks, [Self.queries[0]], [Self.queries[1]]])
  }

  @Test
  func sharedEmbeddingReportsEmbedCatchUpOneTime() async throws {
    let recorder = DiagnosticRecorder()
    let shared = SharedCatalogEmbedding(
      index: MetadataIndex(items: Self.catalog),
      embedder: Self.countingEmbedder(), store: nil,
      onDiagnostic: { recorder.record($0) },
    )
    let first = MetadataSearcher(sharing: shared, onDiagnostic: { recorder.record($0) })
    let second = MetadataSearcher(sharing: shared, onDiagnostic: { recorder.record($0) })

    await first.waitForEmbeddings()
    await second.waitForEmbeddings()
    _ = try await first.matches(intent: Self.queries[0], limit: Self.searchLimit)
    _ = try await second.matches(intent: Self.queries[0], limit: Self.searchLimit)

    // One report for the one catalog embed, and no `.embeddingUnavailable`:
    // each searcher ranks over the shared vectors.
    let catalogCount = Self.catalog.count
    #expect(recorder.diagnostics == [.embedCatchUp(pending: catalogCount, total: catalogCount)])
  }

  /// Bounded because the gate has no timeout of its own: a shared value
  /// that never starts the catalog embed never signals the gate, and this
  /// test must then fail rather than wait forever.
  @Test(.timeLimit(.minutes(1)))
  func theFirstSearchesOfTwoSharingSearchersDoNotWaitForTheOneEmbed() async throws {
    let gate = EmbedGate()
    // Only the catalog batch is gated, so a query embed resolves
    // at once.
    let embedder = GatedEmbedder(
      vectorsByText: Self.vectorsByText,
      gate: gate,
      gatedTexts: Set(Self.catalogBlocks),
    )
    let shared = SharedCatalogEmbedding(
      index: MetadataIndex(items: Self.catalog), embedder: embedder, store: nil)
    let firstSearcher = MetadataSearcher(sharing: shared)
    let secondSearcher = MetadataSearcher(sharing: shared)

    // `queries[2]` has the same vector as the block of `status`. The two
    // searches end while the gate holds the catalog embed, so they do not wait
    // for it.
    _ = try await firstSearcher.matches(intent: Self.queries[2], limit: Self.searchLimit)
    await gate.waitForStart()
    _ = try await secondSearcher.matches(intent: Self.queries[2], limit: Self.searchLimit)
    await gate.release()

    for searcher in [firstSearcher, secondSearcher] {
      await searcher.waitForEmbeddings()
      let matches = try await searcher.matches(intent: Self.queries[2], limit: Self.searchLimit)
      #expect(try #require(matches.first?.rankSignals?.cosine) > 0.0)
    }
    #expect(embedder.embeddedBatches.count(where: { $0 == Self.catalogBlocks }) == 1)
  }

  // MARK: - Ranking parity

  @Test(arguments: signalSets)
  func sharingSearcherRanksTheSameAsASearcherWithItsOwnCatchUp(signals: Set<SearchSignal>)
    async throws
  {
    let index = MetadataIndex(items: Self.catalog)
    let shared = SharedCatalogEmbedding(index: index, embedder: Self.countingEmbedder(), store: nil)
    let sharing = MetadataSearcher(sharing: shared, mode: .retrieval, signals: signals)
    let alone = MetadataSearcher(
      index: index, mode: .retrieval, signals: signals, embedder: Self.countingEmbedder(),
    )

    await sharing.waitForEmbeddings()
    await alone.waitForEmbeddings()
    for query in Self.queries {
      let sharedMatches = try await sharing.matches(intent: query, limit: Self.searchLimit)
      let aloneMatches = try await alone.matches(intent: query, limit: Self.searchLimit)

      #expect(!sharedMatches.isEmpty)
      #expect(sharedMatches.map(\.id) == aloneMatches.map(\.id))
      #expect(sharedMatches.map(\.rankScore) == aloneMatches.map(\.rankScore))
      #expect(sharedMatches.map(\.rankSignals) == aloneMatches.map(\.rankSignals))
    }
  }

  // MARK: - Failure and isolation

  @Test
  func failedCatalogEmbedLeavesBothSearchersKeywordOnlyWithNoSecondCatalogEmbed() async throws {
    let embedder = FakeEmbedder(failure: EmbedFailure())
    let shared = SharedCatalogEmbedding(
      index: MetadataIndex(items: Self.catalog), embedder: embedder, store: nil)
    let first = MetadataSearcher(sharing: shared)
    let second = MetadataSearcher(sharing: shared)

    await first.waitForEmbeddings()
    await second.waitForEmbeddings()
    var everyMatch: [Match<FixtureItem>] = []
    for query in Self.queries {
      try await everyMatch += first.matches(intent: query, limit: Self.searchLimit)
      try await everyMatch += second.matches(intent: query, limit: Self.searchLimit)
    }

    // Keyword signals still answer, and cosine contributes nothing.
    #expect(!everyMatch.isEmpty)
    #expect(everyMatch.allSatisfy { $0.rankSignals?.cosine == 0.0 })
    // The failed catalog embed is not tried again, by either searcher.
    #expect(embedder.embeddedBatches.count(where: { $0 == Self.catalogBlocks }) == 1)
  }

  @Test
  func updateOnOneSharingSearcherLeavesTheOtherSearcherUnchanged() async throws {
    let shared = SharedCatalogEmbedding(
      index: MetadataIndex(items: Self.catalog), embedder: Self.countingEmbedder(), store: nil,
    )
    let updated = MetadataSearcher(sharing: shared, mode: .retrieval)
    let untouched = MetadataSearcher(sharing: shared, mode: .retrieval)
    let added = FixtureItem(id: "rebase", block: "replays commits onto another base")

    await updated.update(items: Self.catalog + [added])
    await updated.waitForEmbeddings()

    await untouched.waitForEmbeddings()
    let updatedIDs = try await updated.matches(intent: "rebase", limit: Self.searchLimit).map(\.id)
    let untouchedIDs = try await untouched.matches(intent: "rebase", limit: Self.searchLimit).map(
      \.id)
    #expect(updatedIDs.contains(added.id))
    #expect(!untouchedIDs.contains(added.id))
  }
}
