import InMemoryTracing
import TelemetryTestSupport
import Testing
import Tracing

@testable import FoundationModelsMetadataRegistry

/// Tests for the spans of the registry (the OpenTelemetry design of
/// 2026-09-28, part A): one span for each search, one child span for each
/// call to a ranker, and one span for each catalog update and each catalog
/// embed.
///
/// Each test runs inside `TelemetryCapture.run(forbidding:)`, with the query
/// text and the content of each item as forbidden strings. Thus each test
/// also proves rule 4 ("no content") for the spans that it reads. Each test
/// makes its searchers inside the capture, because the capture binds its
/// tracer to the task of the test. No test here bootstraps the logging
/// system: the capture does that one time for the process.
@Suite("Registry tracing")
struct RegistryTracingTests {
  typealias FixtureItem = EmbeddingTests.FixtureItem
  typealias Key = RegistryTelemetry.AttributeKey
  typealias SpanName = RegistryTelemetry.SpanName

  // MARK: - Fixtures

  /// The catalog that each searcher starts from.
  static let catalog = [
    FixtureItem(id: "deploy", block: "ships the current build to production servers"),
    FixtureItem(id: "rollback", block: "returns production to the previous release"),
    FixtureItem(id: "status", block: "reports the health of each running service"),
  ]

  /// The catalog that `update(items:)` loads. It adds one item, so the
  /// reload changes the content and embeds only the new item.
  static let reloadedCatalog =
    catalog + [
      FixtureItem(id: "restart", block: "stops and starts each process of the service")
    ]

  /// The query text of each search.
  static let query = "ship the build to production"

  /// A query text that no block of the catalogs holds a word or a trigram
  /// of, so the retrieval tier finds no candidate for it.
  static let unmatchedQuery = "xyzzy"

  /// The strings that no span attribute may hold: each query text and each
  /// rendered block of both catalogs.
  static let forbidden = [query, unmatchedQuery] + reloadedCatalog.map(\.block)

  /// The `limit` of each search. It is larger than each catalog, so no
  /// result is cut.
  static let searchLimit = 10

  /// The length of each vector of the fixture.
  static let vectorLength = 2

  /// The vector of the query and of each block.
  static let vectorsByText: [String: [Float]] = Dictionary(
    uniqueKeysWithValues: forbidden.map { ($0, [Float](repeating: 1, count: vectorLength)) },
  )

  /// The id that the scripted selection model picks.
  static let selectedID = catalog[0].id

  /// The error that a failing embedder throws.
  struct EmbedFailure: Error {}

  /// Makes an embedder that gives a vector for each fixture text.
  static func makeEmbedder() -> FakeEmbedder {
    FakeEmbedder(vectorsByText: vectorsByText)
  }

  /// Makes a retrieval searcher over `catalog` whose index is embedded
  /// before the searcher exists: it builds the index with
  /// `MetadataIndex.build(items:embedder:previous:onDiagnostic:)`, so the
  /// searcher has no pending embed.
  ///
  /// - Returns: the searcher.
  static func makeEmbeddedSearcher() async -> MetadataSearcher<FixtureItem> {
    let embedder = makeEmbedder()
    let index = await MetadataIndex.build(items: catalog, embedder: embedder)
    return MetadataSearcher(index: index, mode: .retrieval, embedder: embedder)
  }

  /// Makes an embedder whose each call throws `EmbedFailure`.
  static func makeFailingEmbedder() -> FakeEmbedder {
    FakeEmbedder(failure: EmbedFailure())
  }

  /// Makes a selection configuration whose scripted model picks
  /// `selectedID`.
  static func makeSelectionConfig() -> SelectionConfig {
    SelectionConfig(model: ScriptedLanguageModel([#"{"ids":["\#(selectedID)"]}"#]))
  }

  /// The P(yes) that the scripted decision model gives for each question.
  /// It is above the default minimum probability, so each candidate is a
  /// match.
  static let decisionProbability = 0.9

  /// Makes a scripted decision model that gives `decisionProbability` for
  /// each question.
  ///
  /// - Parameter fails: whether the model throws for each batch.
  /// - Returns: the model.
  static func makeDecisionModel(fails: Bool = false) -> ScriptedDecisionModel {
    ScriptedDecisionModel(fails: fails) { _ in decisionProbability }
  }

  /// Makes a `.decision` searcher over `catalog` on `model`. The
  /// configuration asks the default question, which holds the block of
  /// each candidate, so the forbidden strings reach the model.
  ///
  /// - Parameter model: the decision model of the searcher.
  /// - Returns: the searcher.
  static func makeDecisionSearcher(_ model: ScriptedDecisionModel) -> MetadataSearcher<FixtureItem>
  {
    MetadataSearcher(
      items: catalog, mode: .decision, decision: DecisionConfig(model: model),
      onDiagnostic: { _ in })
  }

  /// Returns the one rank span whose ranker is `ranker` that ended in
  /// `context`.
  ///
  /// - Parameters:
  ///   - ranker: the ranker of the span.
  ///   - context: the capture that holds the spans.
  /// - Returns: the span.
  /// - Throws: when no rank span or more than one rank span has the ranker.
  static func onlyRankSpan(
    of ranker: RegistryTelemetry.Ranker, in context: TelemetryCapture.Context
  ) throws -> FinishedInMemorySpan {
    let spans = spans(named: SpanName.rank, in: context).filter {
      $0.attributes.get(Key.rankRanker) == .string(ranker.rawValue)
    }
    try #require(spans.count == 1, "expected one \(ranker) rank span, found \(spans.count)")
    return spans[0]
  }

  /// Returns the one span named `name` that ended in `context`.
  ///
  /// - Parameters:
  ///   - name: the operation name of the span.
  ///   - context: the capture that holds the spans.
  /// - Returns: the span.
  /// - Throws: when no span or more than one span has the name.
  static func onlySpan(named name: String, in context: TelemetryCapture.Context) throws
    -> FinishedInMemorySpan
  {
    let spans = context.spans.filter { $0.operationName == name }
    try #require(spans.count == 1, "expected one span named \(name), found \(spans.count)")
    return spans[0]
  }

  /// Returns the spans named `name` that ended in `context`.
  ///
  /// - Parameters:
  ///   - name: the operation name of the spans.
  ///   - context: the capture that holds the spans.
  /// - Returns: the spans, in the order of their end.
  static func spans(named name: String, in context: TelemetryCapture.Context)
    -> [FinishedInMemorySpan]
  {
    context.spans.filter { $0.operationName == name }
  }

  // MARK: - Search spans

  @Test
  func retrievalSearchWithNoEmbedderRanksWithTheKeywordSignalsOnly() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(items: Self.catalog, mode: .retrieval, onDiagnostic: { _ in })
      let matches = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(search.attributes.get(Key.searchMode) == .string("retrieval"))
      #expect(search.attributes.get(Key.searchTier) == .string("retrieval"))
      #expect(search.attributes.get(Key.searchLimit) == .int64(Int64(Self.searchLimit)))
      #expect(search.attributes.get(Key.searchResultCount) == .int64(Int64(matches.count)))
      #expect(search.attributes.get(Key.catalogSize) == .int64(Int64(Self.catalog.count)))
      #expect(search.attributes.get(Key.searchRankers) == .stringArray(["bm25", "trigram"]))

      let rank = try Self.onlySpan(named: SpanName.rank, in: context)
      #expect(rank.parentSpanID == search.spanID)
      #expect(rank.traceID == search.traceID)
      #expect(rank.attributes.get(Key.rankRanker) == .string("hybrid"))
      #expect(rank.attributes.get(Key.rankCandidateCount) == .int64(Int64(Self.catalog.count)))
    }
  }

  @Test
  func retrievalSearchWithAnEmbeddedCatalogAlsoRanksWithCosine() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        items: Self.catalog, mode: .retrieval, embedder: Self.makeEmbedder())
      await searcher.waitForEmbeddings()
      _ = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(
        search.attributes.get(Key.searchRankers) == .stringArray(["bm25", "trigram", "cosine"]))
      let rank = try Self.onlySpan(named: SpanName.rank, in: context)
      #expect(rank.parentSpanID == search.spanID)
    }
  }

  @Test
  func retrievalSearchLeavesOutASignalNotInUse() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        items: Self.catalog,
        mode: .retrieval,
        signals: [.trigram],
        onDiagnostic: { _ in },
      )
      _ = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(search.attributes.get(Key.searchRankers) == .stringArray(["trigram"]))
    }
  }

  @Test
  func selectionSearchRanksWithTheSelectionTier() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        items: Self.catalog,
        mode: .selection,
        selection: Self.makeSelectionConfig(),
      )
      let matches = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(search.attributes.get(Key.searchMode) == .string("selection"))
      #expect(search.attributes.get(Key.searchTier) == .string("selection"))
      #expect(search.attributes.get(Key.searchResultCount) == .int64(Int64(matches.count)))
      #expect(search.attributes.get(Key.catalogSize) == .int64(Int64(Self.catalog.count)))
      #expect(search.attributes.get(Key.searchRankers) == .stringArray(["selection"]))

      let rank = try Self.onlySpan(named: SpanName.rank, in: context)
      #expect(rank.parentSpanID == search.spanID)
      #expect(rank.attributes.get(Key.rankRanker) == .string("selection"))
      #expect(rank.attributes.get(Key.rankCandidateCount) == .int64(Int64(Self.catalog.count)))
    }
  }

  @Test
  func autoSearchNamesTheModeAndTheTierThatAnswered() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let withTier = MetadataSearcher(
        items: Self.catalog, mode: .auto, selection: Self.makeSelectionConfig())
      let withoutTier = MetadataSearcher(items: Self.catalog, mode: .auto, onDiagnostic: { _ in })
      _ = try await withTier.matches(intent: Self.query, limit: Self.searchLimit)
      _ = try await withoutTier.matches(intent: Self.query, limit: Self.searchLimit)

      let searches = Self.spans(named: SpanName.search, in: context)
      #expect(
        searches.map { $0.attributes.get(Key.searchMode) } == [.string("auto"), .string("auto")])
      #expect(
        searches.map { $0.attributes.get(Key.searchTier) } == [
          .string("selection"), .string("retrieval"),
        ])
      let ranks = Self.spans(named: SpanName.rank, in: context)
      #expect(ranks.map(\.parentSpanID) == searches.map(\.spanID))
    }
  }

  @Test
  func selectionSearchWithNoSelectionTierEndsItsSpanWithAnErrorAndNoMessage() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(items: Self.catalog, mode: .selection)
      await #expect(throws: SelectionTierUnavailable.self) {
        try await searcher.matches(intent: Self.query, limit: Self.searchLimit)
      }

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(search.status == SpanStatus(code: .error))
      #expect(
        search.attributes.get(Key.errorType)
          == .string("FoundationModelsRanker.SelectionTierUnavailable"))
      #expect(search.attributes.get(Key.searchResultCount) == nil)
      #expect(Self.spans(named: SpanName.rank, in: context).isEmpty)
      let message = String(describing: SelectionTierUnavailable())
      #expect(!context.places.contains { $0.description.contains(message) })
    }
  }

  @Test
  func selectionSearchWhoseSessionThrowsRecordsTheErrorTypeAndNoMessage() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        items: Self.catalog,
        mode: .selection,
        selection: SelectionConfig(model: ScriptedLanguageModel(answers: [.failure])),
      )
      let error = try #require(
        await #expect(throws: (any Error).self) {
          try await searcher.matches(intent: Self.query, limit: Self.searchLimit)
        })

      // The type name has its module. The failure case has no payload,
      // so the value holds no case name.
      let errorType = "FoundationModelsMetadataRegistryTests.ScriptedLanguageModelError"
      let search = try Self.onlySpan(named: SpanName.search, in: context)
      let rank = try Self.onlySpan(named: SpanName.rank, in: context)
      #expect(search.status == SpanStatus(code: .error))
      #expect(rank.status == SpanStatus(code: .error))
      #expect(search.attributes.get(Key.errorType) == .string(errorType))
      #expect(rank.attributes.get(Key.errorType) == .string(errorType))
      let message = String(describing: error)
      #expect(!context.places.contains { $0.description.contains(message) })
    }
  }
}

/// The catalog update and catalog embed spans.
extension RegistryTracingTests {
  // MARK: - Catalog update spans

  @Test
  func updateThatChangesTheContentEmbedsTheNewItemInAChildSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      // The first catalog is embedded before the update, so the update
      // embeds only the new item.
      let searcher = await Self.makeEmbeddedSearcher()
      await searcher.update(items: Self.reloadedCatalog)
      await searcher.waitForEmbeddings()

      let update = try Self.onlySpan(named: SpanName.catalogUpdate, in: context)
      #expect(
        update.attributes.get(Key.catalogItemCount) == .int64(Int64(Self.reloadedCatalog.count)))
      #expect(update.attributes.get(Key.catalogSize) == .int64(Int64(Self.reloadedCatalog.count)))
      #expect(update.attributes.get(Key.catalogContentChanged) == .bool(true))
      #expect(update.attributes.get(Key.catalogPendingEmbedCount) == .int64(1))

      let reloads = Self.spans(named: SpanName.catalogEmbed, in: context)
        .filter { $0.attributes.get(Key.embedSource) == .string("reload") }
      try #require(reloads.count == 1)
      #expect(reloads[0].parentSpanID == update.spanID)
      #expect(reloads[0].attributes.get(Key.embedPendingCount) == .int64(1))
      #expect(
        reloads[0].attributes.get(Key.catalogSize) == .int64(Int64(Self.reloadedCatalog.count)))
      #expect(reloads[0].attributes.get(Key.embedOutcome) == .string("embedded"))
    }
  }

  @Test
  func updateWithIdenticalContentIsANoOpThatStillEndsItsSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      // The catalog is embedded before the update, so nothing is pending.
      let searcher = await Self.makeEmbeddedSearcher()
      await searcher.update(items: Self.catalog)
      await searcher.waitForEmbeddings()

      let update = try Self.onlySpan(named: SpanName.catalogUpdate, in: context)
      #expect(update.attributes.get(Key.catalogItemCount) == .int64(Int64(Self.catalog.count)))
      #expect(update.attributes.get(Key.catalogSize) == .int64(Int64(Self.catalog.count)))
      #expect(update.attributes.get(Key.catalogContentChanged) == .bool(false))
      #expect(update.attributes.get(Key.catalogPendingEmbedCount) == .int64(0))
      let reloads = Self.spans(named: SpanName.catalogEmbed, in: context)
        .filter { $0.attributes.get(Key.embedSource) == .string("reload") }
      #expect(reloads.isEmpty)
    }
  }

  @Test
  func reloadEmbedThatFailsEndsItsSpanWithTheFailedOutcome() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        items: Self.catalog,
        mode: .retrieval,
        embedder: Self.makeFailingEmbedder(),
        onDiagnostic: { _ in },
      )
      await searcher.update(items: Self.reloadedCatalog)
      await searcher.waitForEmbeddings()

      let reloads = Self.spans(named: SpanName.catalogEmbed, in: context)
        .filter { $0.attributes.get(Key.embedSource) == .string("reload") }
      try #require(reloads.count == 1)
      #expect(
        reloads[0].attributes.get(Key.embedPendingCount)
          == .int64(Int64(Self.reloadedCatalog.count)))
      #expect(reloads[0].attributes.get(Key.embedOutcome) == .string("failed"))
    }
  }

  // MARK: - Catalog embed spans

  @Test
  func theFirstSearchStartsTheEmbedInAChildSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        index: MetadataIndex(items: Self.catalog),
        mode: .retrieval,
        embedder: Self.makeEmbedder(),
      )
      _ = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)
      await searcher.waitForEmbeddings()

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      let embed = try Self.onlySpan(named: SpanName.catalogEmbed, in: context)
      #expect(embed.parentSpanID == search.spanID)
      #expect(embed.attributes.get(Key.embedSource) == .string("first_search"))
      #expect(embed.attributes.get(Key.embedPendingCount) == .int64(Int64(Self.catalog.count)))
      #expect(embed.attributes.get(Key.catalogSize) == .int64(Int64(Self.catalog.count)))
      #expect(embed.attributes.get(Key.embedOutcome) == .string("embedded"))
    }
  }

  @Test
  func theEmbedOfTheFirstSearchThatFailsEndsItsSpanWithTheFailedOutcome() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = MetadataSearcher(
        index: MetadataIndex(items: Self.catalog),
        mode: .retrieval,
        embedder: Self.makeFailingEmbedder(),
        onDiagnostic: { _ in },
      )
      _ = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)
      await searcher.waitForEmbeddings()

      let embed = try Self.onlySpan(named: SpanName.catalogEmbed, in: context)
      #expect(embed.attributes.get(Key.embedSource) == .string("first_search"))
      #expect(embed.attributes.get(Key.embedOutcome) == .string("failed"))
    }
  }

  @Test
  func twoSearchersThatShareOneCatalogEmbedEndOneSharedEmbedSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let shared = SharedCatalogEmbedding(
        index: MetadataIndex(items: Self.catalog),
        embedder: Self.makeEmbedder(), store: nil,
        onDiagnostic: { _ in },
      )
      let first = MetadataSearcher(sharing: shared, mode: .retrieval)
      let second = MetadataSearcher(sharing: shared, mode: .retrieval)
      _ = try await first.matches(intent: Self.query, limit: Self.searchLimit)
      _ = try await second.matches(intent: Self.query, limit: Self.searchLimit)

      await first.waitForEmbeddings()
      await second.waitForEmbeddings()

      let embed = try Self.onlySpan(named: SpanName.catalogEmbed, in: context)
      #expect(embed.attributes.get(Key.embedSource) == .string("shared"))
      #expect(embed.attributes.get(Key.embedPendingCount) == .int64(Int64(Self.catalog.count)))
      #expect(embed.attributes.get(Key.catalogSize) == .int64(Int64(Self.catalog.count)))
      #expect(embed.attributes.get(Key.embedOutcome) == .string("embedded"))
    }
  }

  @Test
  func indexBuildEmbedsInABuildSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      _ = await MetadataIndex.build(items: Self.catalog, embedder: Self.makeEmbedder())

      let embed = try Self.onlySpan(named: SpanName.catalogEmbed, in: context)
      #expect(embed.attributes.get(Key.embedSource) == .string("build"))
      #expect(embed.attributes.get(Key.embedPendingCount) == .int64(Int64(Self.catalog.count)))
      #expect(embed.attributes.get(Key.catalogSize) == .int64(Int64(Self.catalog.count)))
      #expect(embed.attributes.get(Key.embedOutcome) == .string("embedded"))
    }
  }

  @Test
  func indexBuildWithNothingToEmbedOpensNoEmbedSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let previous = await MetadataIndex.build(items: Self.catalog, embedder: Self.makeEmbedder())
      let embedsBefore = Self.spans(named: SpanName.catalogEmbed, in: context).count
      _ = await MetadataIndex.build(
        items: Self.catalog, embedder: Self.makeEmbedder(), previous: previous)
      _ = await MetadataIndex.build(items: Self.catalog, embedder: nil)

      #expect(Self.spans(named: SpanName.catalogEmbed, in: context).count == embedsBefore)
    }
  }
}

/// The search and rank spans of the decision tier.
extension RegistryTracingTests {
  // MARK: - Decision tier spans

  @Test
  func decisionSearchNamesTheDecisionTierAndTheSignalsThatRanked() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = Self.makeDecisionSearcher(Self.makeDecisionModel())
      let matches = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(search.attributes.get(Key.searchMode) == .string("decision"))
      #expect(search.attributes.get(Key.searchTier) == .string("decision"))
      #expect(search.attributes.get(Key.searchResultCount) == .int64(Int64(matches.count)))
      #expect(
        search.attributes.get(Key.searchRankers) == .stringArray(["bm25", "trigram", "decision"]))
    }
  }

  @Test
  func decisionSearchRanksWithTheDecisionModelInAChildRankSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let model = Self.makeDecisionModel()
      let searcher = Self.makeDecisionSearcher(model)
      _ = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      let rank = try Self.onlyRankSpan(of: .decision, in: context)
      #expect(rank.parentSpanID == search.spanID)
      #expect(rank.traceID == search.traceID)
      #expect(rank.attributes.get(Key.rankCandidateCount) == .int64(Int64(Self.catalog.count)))
    }
  }

  @Test
  func decisionSearchKeepsTheHybridRankSpanOfItsRetrievalStep() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = Self.makeDecisionSearcher(Self.makeDecisionModel())
      _ = try await searcher.matches(intent: Self.query, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      let hybrid = try Self.onlyRankSpan(of: .hybrid, in: context)
      #expect(hybrid.parentSpanID == search.spanID)
    }
  }

  @Test
  func decisionSearchWithAZeroLimitNamesTheDecisionTierAndOpensNoRankSpan() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = Self.makeDecisionSearcher(Self.makeDecisionModel())
      _ = try await searcher.matches(intent: Self.query, limit: 0)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      #expect(search.attributes.get(Key.searchTier) == .string("decision"))
      #expect(Self.spans(named: SpanName.rank, in: context).isEmpty)
    }
  }

  @Test
  func decisionSearchThatRetrievalFindsNothingForStillRanksTheWholeCatalog() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = Self.makeDecisionSearcher(Self.makeDecisionModel())
      _ = try await searcher.matches(intent: Self.unmatchedQuery, limit: Self.searchLimit)

      let search = try Self.onlySpan(named: SpanName.search, in: context)
      let rank = try Self.onlyRankSpan(of: .decision, in: context)
      #expect(
        search.attributes.get(Key.searchRankers) == .stringArray(["bm25", "trigram", "decision"]))
      #expect(rank.attributes.get(Key.rankCandidateCount) == .int64(Int64(Self.catalog.count)))
    }
  }

  @Test
  func decisionSearchWhoseModelThrowsRecordsTheErrorTypeAndNoMessage() async throws {
    try await TelemetryCapture.run(forbidding: Self.forbidden) { context in
      let searcher = Self.makeDecisionSearcher(Self.makeDecisionModel(fails: true))
      let error = try #require(
        await #expect(throws: ScriptedDecisionModelError.self) {
          try await searcher.matches(intent: Self.query, limit: Self.searchLimit)
        })

      // The type name has its module. The failure case has no payload,
      // so the value holds no case name.
      let errorType = "FoundationModelsMetadataRegistryTests.ScriptedDecisionModelError"
      let search = try Self.onlySpan(named: SpanName.search, in: context)
      let rank = try Self.onlyRankSpan(of: .decision, in: context)
      #expect(search.status == SpanStatus(code: .error))
      #expect(rank.status == SpanStatus(code: .error))
      #expect(search.attributes.get(Key.errorType) == .string(errorType))
      #expect(rank.attributes.get(Key.errorType) == .string(errorType))
      let message = String(describing: error)
      #expect(!context.places.contains { $0.description.contains(message) })
    }
  }
}
