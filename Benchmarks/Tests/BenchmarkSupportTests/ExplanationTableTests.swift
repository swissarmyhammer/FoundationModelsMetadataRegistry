import Foundation
@_spi(Measurement) import FoundationModelsMetadataRegistry
import Testing

@_spi(Measurement) @testable import BenchmarkSupport

/// The text of `ExplanationTable` that `ParaphraseExplain` and `PrefixBenchmark`
/// write for each explained query.
@Suite("The explanation table")
struct ExplanationTableTests {
  /// The explanation of the query "commits" over the benchmark catalog, with no
  /// embedder (BM25 and trigram).
  static func explanation() async throws -> RetrievalExplanation {
    let searcher = MetadataSearcher<BenchmarkItem>(
      items: BenchmarkCatalog.items, mode: .retrieval, signals: [.bm25, .trigram])
    return await searcher.explainRetrieval(
      query: try SearchQuery(parsing: "commits", timeZone: .gmt))
  }

  /// The facts are two lines: the BM25 terms and the rare words of the query.
  @Test func theFactsAreTheTermsAndTheRareWords() async throws {
    let explanation = try await Self.explanation()
    #expect(
      ExplanationTable.facts(of: explanation) == """
        BM25 terms of the query: \(ExplanationTable.terms(of: explanation)).
        Rare words (the key): \(ExplanationTable.rareWords(of: explanation)).

        """)
  }

  /// The table is the head and one line for each row, with the target marked.
  @Test func theTableIsTheHeadAndOneLineForEachRow() async throws {
    let rows = try await Self.explanation().rows.prefix(3)
    let lines = rows.map { ExplanationTable.row($0, isTarget: $0.id == "gitCommit") + "\n" }
    #expect(
      ExplanationTable.table(rows, isTarget: { $0 == "gitCommit" })
        == ExplanationTable.header + lines.joined())
  }
}
