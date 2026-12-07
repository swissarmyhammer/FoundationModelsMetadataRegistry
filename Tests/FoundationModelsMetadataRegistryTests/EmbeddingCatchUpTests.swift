import Testing

@testable import FoundationModelsMetadataRegistry

/// The embed of a new searcher, and the searches and the updates that do not
/// wait for it (plan.md §5, §8).
extension EmbeddingTests {
  // MARK: - The first embed

  /// The catalog every first embed test below searches: two items
  /// with no stored embedding, indexed synchronously.
  static let unembeddedItems = [
    FixtureItem(id: "a", block: "alpha block"),
    FixtureItem(id: "b", block: "bravo block"),
  ]

  /// The query the first embed tests search for.
  static let catchUpQuery = "alpha"

  /// The `limit` the first embed tests search with.
  ///
  /// Larger than any catalog those tests index, so the limit never
  /// truncates a result and every test reads the whole ranking.
  static let catchUpSearchLimit = 5

  /// A `FakeEmbedder` that maps every block of `unembeddedItems` and the
  /// `catchUpQuery` to a real vector, so a caught-up search can rank by
  /// cosine.
  static func catchUpEmbedder() -> FakeEmbedder {
    FakeEmbedder(
      vectorsByText: [
        unembeddedItems[0].block: [1, 0],
        unembeddedItems[1].block: [0, 1],
        catchUpQuery: [1, 0],
      ],
    )
  }

  @Test
  func aNewSearcherEmbedsItsCatalogOneTimeAndNotAtItsInit()
    async throws
  {
    let embedder = Self.catchUpEmbedder()
    let searcher = MetadataSearcher(
      index: MetadataIndex(items: Self.unembeddedItems), embedder: embedder)
    // Construction embeds nothing.
    #expect(embedder.embeddedBatches.isEmpty)

    await searcher.waitForEmbeddings()
    _ = try await searcher.matches(intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)

    // One batch with each catalog block, then the query.
    let catalogBlocks = Self.unembeddedItems.map(\.block)
    #expect(embedder.embeddedBatches == [catalogBlocks, [Self.catchUpQuery]])

    _ = try await searcher.matches(intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)

    // The second search embeds the query only -- the catalog is caught
    // up and is never re-embedded.
    #expect(embedder.embeddedBatches == [catalogBlocks, [Self.catchUpQuery], [Self.catchUpQuery]])
  }

  @Test
  func aSearchAfterTheEmbedRanksByCosine() async throws {
    let searcher = MetadataSearcher(
      index: MetadataIndex(items: Self.unembeddedItems), embedder: Self.catchUpEmbedder(),
    )

    await searcher.waitForEmbeddings()
    let matches = try await searcher.matches(
      intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)

    let first = try #require(matches.first)
    #expect(first.id == "a")
    #expect(try #require(first.rankSignals?.cosine) > 0.0)
  }

  @Test
  func theEmbedIsReportedOneTimeAndNoSearchAfterItReportsEmbeddingUnavailable() async throws {
    let recorder = DiagnosticRecorder()
    let searcher = MetadataSearcher(
      index: MetadataIndex(items: Self.unembeddedItems),
      embedder: Self.catchUpEmbedder(),
      onDiagnostic: { recorder.record($0) },
    )

    await searcher.waitForEmbeddings()
    _ = try await searcher.matches(intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)
    _ = try await searcher.matches(intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)

    // Exactly one catch-up report across both searches, and no
    // `.embeddingUnavailable`.
    let catalogCount = Self.unembeddedItems.count
    #expect(recorder.diagnostics == [.embedCatchUp(pending: catalogCount, total: catalogCount)])
  }

  /// The searches end while the gate holds the catalog embed. A search that
  /// waits for the embed never ends, and the time limit fails the test.
  @Test(.timeLimit(.minutes(1)))
  func noFirstSearchWaitsForTheEmbed() async throws {
    let item = FixtureItem(id: "commit", block: "records a snapshot of staged changes")
    let query = try SearchQuery.gmt("snapshot")
    let gate = EmbedGate()
    let embedder = GatedEmbedder(
      vectorsByText: [item.block: [1, 0], "snapshot": [1, 0]], gate: gate,
      gatedTexts: [item.block])
    let recorder = DiagnosticRecorder()
    let searcher = MetadataSearcher(
      items: [item], embedder: embedder, onDiagnostic: { recorder.record($0) })

    let first = try await searcher.search(query: query, limit: 1, snippetLength: nil)
    await gate.waitForStart()
    let second = try await searcher.search(query: query, limit: 1, snippetLength: nil)
    for page in [first, second] {
      #expect(page.hits.map(\.id) == ["commit"])
      #expect(page.tier == .retrieval)
    }
    // Each of the two results has no cosine signal, and says so.
    #expect(recorder.diagnostics.count(where: { $0 == .embeddingUnavailable }) == 2)

    await gate.release()
    await searcher.waitForEmbeddings()
    #expect(embedder.embeddedBatches.count(where: { $0 == [item.block] }) == 1)
    let match = try #require(try await searcher.matches(intent: "snapshot", limit: 1).first)
    #expect(try #require(match.rankSignals?.cosine) > 0.0)
  }

  /// The promise of the two updates: a search after the update has the new
  /// state, also while the embed of the new items is held.
  @Test(.timeLimit(.minutes(1)))
  func aSearchAfterAnUpdateHasTheNewStateAndDoesNotWaitForTheEmbed() async throws {
    let old = FixtureItem(id: "old", block: "records a snapshot")
    let new = FixtureItem(id: "new", block: "lists a snapshot")
    let newest = FixtureItem(id: "newest", block: "removes a snapshot")
    let gate = EmbedGate()
    let embedder = GatedEmbedder(
      vectorsByText: [old.block: [1, 0]], gate: gate, gatedTexts: [new.block, newest.block])
    let searcher = MetadataSearcher(items: [old], embedder: embedder, onDiagnostic: { _ in })
    await searcher.waitForEmbeddings()
    func ids() async throws -> Set<String> {
      let page = try await searcher.search(
        query: .gmt("snapshot"), limit: 5, snippetLength: nil)
      return Set(page.hits.map(\.id))
    }

    await searcher.update(items: [new])
    #expect(try await ids() == ["new"])
    await gate.waitForStart()
    await searcher.update(upserting: [newest], removing: ["new"])
    #expect(try await ids() == ["newest"])

    await gate.release()
    await searcher.waitForEmbeddings()
  }

  @Test
  func theFirstSelectionSearchStartsTheEmbed() async throws {
    let recorder = DiagnosticRecorder()
    let model = ScriptedLanguageModel([#"{"ids":["a"]}"#])
    let searcher = MetadataSearcher(
      index: MetadataIndex(items: Self.unembeddedItems),
      mode: .selection,
      embedder: Self.catchUpEmbedder(),
      selection: SelectionConfig(model: model),
      onDiagnostic: { recorder.record($0) },
    )

    let matches = try await searcher.matches(
      intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)
    await searcher.waitForEmbeddings()

    // The first search of this tier also starts the embed, and it reports
    // no `.embeddingUnavailable`. A match of this tier has no signals, so the
    // index shows the vectors.
    let catalogCount = Self.unembeddedItems.count
    #expect(matches.map(\.id) == ["a"])
    #expect(await searcher.index.embedding(forID: "a") == [1, 0])
    #expect(await searcher.index.embedding(forID: "b") == [0, 1])
    #expect(recorder.diagnostics == [.embedCatchUp(pending: catalogCount, total: catalogCount)])
  }

  @Test
  func searcherBuiltWithNoEmbedderNeverReportsEmbedCatchUpAtItsFirstSearch() async throws {
    let recorder = DiagnosticRecorder()
    let searcher = MetadataSearcher(
      items: Self.unembeddedItems, onDiagnostic: { recorder.record($0) })

    _ = try await searcher.matches(intent: Self.catchUpQuery, limit: Self.catchUpSearchLimit)

    // Unchanged keyword-only degradation: no catch-up to report, and the
    // absent cosine signal is still reported, never silent.
    #expect(recorder.diagnostics == [.embeddingUnavailable])
  }
}
