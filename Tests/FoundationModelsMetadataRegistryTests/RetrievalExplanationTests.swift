import Foundation
import Testing

@_spi(Measurement) @testable import FoundationModelsMetadataRegistry

/// The measurement door `explainRetrieval(query:)` gives the order of the search,
/// and the facts of each ranked item (card 01M9BEG0X2B4M0XHEMN8ADAWV4).
struct RetrievalExplanationTests {
  static let items = [
    QueryItem("code-reviewer", "Reviews code for quality and best practices.", ["name": "Reviewer"]),
    QueryItem("internal-helper", "Helps with internal chores."),
    QueryItem("lead", "Leads the team of agents."),
    QueryItem("test-writer", "Writes unit tests for the code that the prompt names."),
    QueryItem("release-manager", "Prepares the release notes for a version."),
  ]

  static let queries = ["review the code", "write tests", "release", "help the team"]

  /// A searcher whose embedder gives each text its own vector.
  static func searcher() async -> MetadataSearcher<QueryItem> {
    let texts = items.map(\.block) + queries
    let vectors = Dictionary(
      uniqueKeysWithValues: texts.enumerated().map { place, text in
        (text, [Float(place % 3) + 0.5, Float(place % 4) + 0.25, Float(place) * 0.1 + 0.1])
      })
    let searcher = MetadataSearcher(
      items: items, mode: .retrieval, embedder: FakeEmbedder(vectorsByText: vectors))
    await searcher.waitForEmbeddings()
    return searcher
  }

  @Test(arguments: queries)
  func theRowsHaveTheOrderOfTheSearch(query: String) async throws {
    let searcher = await Self.searcher()

    let page = try await searcher.search(
      query: .gmt(query), limit: Self.items.count, snippetLength: nil)
    let explanation = await searcher.explainRetrieval(query: try .gmt(query))

    #expect(explanation.rows.map(\.id) == page.hits.map(\.id))
    #expect(explanation.rows.map(\.place) == Array(1...explanation.rows.count))
  }

  @Test func aRowNamesItsTermsAndItsShortText() async throws {
    let searcher = await Self.searcher()

    let explanation = await searcher.explainRetrieval(query: try .gmt("review the code"))

    let row = try #require(explanation.rows.first { $0.id == "code-reviewer" })
    #expect(row.bm25Terms.map(\.text).contains("code"))
    #expect(row.bm25Terms.map(\.score).reduce(0, +) == row.bm25 || row.bm25Terms.count > 1)
    #expect(row.shortText != nil)
    #expect(row.trigram > 0)
    #expect(row.cosinePlace != nil)
    #expect(row.value == max(row.shortValue, row.longValue, row.meaningValue))
  }

  @Test func aQueryWithOnlyTestsHasNoRow() async throws {
    let searcher = await Self.searcher()

    let explanation = await searcher.explainRetrieval(query: try .gmt("#x"))

    #expect(explanation.rows.isEmpty)
  }
}
