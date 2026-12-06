import FoundationModelsDecision
import TelemetryTestSupport
import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for the query search with a model tier. Each model is scripted.
struct QuerySearchModelTierTests {
  /// The catalog. Each text has the word of the query.
  static let items = [
    QueryItem("a", "release one", ["tags": "x"]),
    QueryItem("b", "release two", ["tags": "x"]),
    QueryItem("c", "release three", ["tags": "x"]),
    QueryItem("d", "release four"),
  ]

  /// A decision configuration whose question is the id of the item.
  static func decision(_ model: ScriptedDecisionModel) -> DecisionConfig {
    DecisionConfig(model: model, question: { id, _ in .binary(instructions: id) })
  }

  @Test
  func theSelectionModelGetsOnlyTheItemsThatPass() async throws {
    let model = ScriptedLanguageModel([#"{"ids":["c","d","a"]}"#])
    let searcher = MetadataSearcher(
      items: Self.items, mode: .selection, selection: SelectionConfig(model: model),
      onDiagnostic: { _ in })

    let page = try await searcher.search(query: .gmt("release #x"), limit: 5, snippetLength: nil)

    #expect(page.hits.map(\.id) == ["c", "a"])
    #expect(page.tier == .selection)
    let call = try #require(model.script.calls.first)
    #expect(call.instructions?.contains("id: b") == true)
    #expect(call.instructions?.contains("id: d") == false)
  }

  @Test
  func theNextPageDoesNotAskTheModelAgain() async throws {
    let model = ScriptedLanguageModel([#"{"ids":["c","b","a"]}"#])
    let searcher = MetadataSearcher(
      items: Self.items, selection: SelectionConfig(model: model), onDiagnostic: { _ in })
    let query = try SearchQuery.gmt("release")

    let first = try await searcher.search(query: query, limit: 2, snippetLength: nil)
    let second = try await searcher.search(
      query: query, limit: 2, snippetLength: nil, cursor: first.next)

    #expect(first.hits.map(\.id) == ["c", "b"])
    #expect(second.hits.map(\.id) == ["a"])
    #expect(second.tier == .selection)
    #expect(second.next == nil)
    #expect(model.script.calls.count == 1)
  }

  @Test
  func theDecisionModelIsAskedOnlyAboutTheItemsThatPass() async throws {
    let model = ScriptedDecisionModel { _ in 0.9 }
    let searcher = MetadataSearcher(
      items: Self.items, mode: .decision, decision: Self.decision(model), onDiagnostic: { _ in })

    let page = try await searcher.search(query: .gmt("release #x"), limit: 5, snippetLength: nil)

    #expect(Set(page.hits.map(\.id)) == ["a", "b", "c"])
    #expect(page.tier == .decision)
    #expect(model.batches.flatMap(\.questions).count == 3)
  }

  @Test
  func aQueryWithOnlyTestsAsksNoModel() async throws {
    let model = ScriptedDecisionModel(fails: true) { _ in 0 }
    let searcher = MetadataSearcher(
      items: Self.items, mode: .decision, decision: Self.decision(model), onDiagnostic: { _ in })

    let page = try await searcher.search(query: .gmt("#x"), limit: 5, snippetLength: nil)

    #expect(page.hits.map(\.id) == ["a", "b", "c"])
    #expect(page.tier == .listing)
    #expect(model.batches.isEmpty)
  }

  @Test
  func withAutoAFailedModelGivesTheRetrievalOrderAndALogRecord() async throws {
    let model = ScriptedDecisionModel(fails: true) { _ in 0 }
    let searcher = MetadataSearcher(
      items: Self.items, decision: Self.decision(model), onDiagnostic: { _ in })
    let query = try SearchQuery.gmt("release")

    try await TelemetryCapture.run(forbidding: ["release"]) { context in
      let first = try await searcher.search(query: query, limit: 3, snippetLength: nil)
      #expect(first.tier == .retrieval)
      #expect(first.hits.count == 3)
      let record = context.logRecords.first { $0.metadata["search.tier"] == "decision" }
      #expect(
        record?.metadata["error.type"]?.description.contains("ScriptedDecisionModelError") == true)

      let asked = model.batches.count
      let second = try await searcher.search(
        query: query, limit: 3, snippetLength: nil, cursor: first.next)
      #expect(second.hits.count == 1)
      #expect(model.batches.count == asked)
    }
  }

  @Test
  func aModeThatNamesAModelTierGivesItsError() async throws {
    let failing = MetadataSearcher(
      items: Self.items, mode: .decision,
      decision: Self.decision(ScriptedDecisionModel(fails: true) { _ in 0 }), onDiagnostic: { _ in }
    )
    let absent = MetadataSearcher(items: Self.items, mode: .selection, onDiagnostic: { _ in })

    await #expect(throws: (any Error).self) {
      try await failing.search(query: .gmt("release"), limit: 5, snippetLength: nil)
    }
    await #expect(throws: SelectionTierUnavailable.self) {
      try await absent.search(query: .gmt("release"), limit: 5, snippetLength: nil)
    }
  }

  @Test
  func aCancellationGoesToTheCaller() async throws {
    let gate = EmbedGate()
    let model = ScriptedDecisionModel(fails: true, gate: gate) { _ in 0 }
    let searcher = MetadataSearcher(
      items: Self.items, decision: Self.decision(model), onDiagnostic: { _ in })
    let search = Task {
      try await searcher.search(query: .gmt("release"), limit: 5, snippetLength: nil)
    }
    await gate.waitForStart()
    search.cancel()
    await gate.release()

    await #expect(throws: CancellationError.self) { try await search.value }
  }
}
