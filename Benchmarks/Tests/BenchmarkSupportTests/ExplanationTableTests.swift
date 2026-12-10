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
  /// "commits" is only in the block of `gitRebase` (1 of 62 blocks), so its IDF is
  /// `log(1 + (62 - 1 + 0.5) / (1 + 0.5)) = 3.738`, and it is a rare word.
  @Test func theFactsAreTheTermsAndTheRareWords() async throws {
    let explanation = try await Self.explanation()
    #expect(
      ExplanationTable.facts(of: explanation) == """
        BM25 terms of the query: commits (idf 3.738).
        Rare words (the key): commits.

        """)
  }

  /// The table is the head and one line for each row, with the target marked. The
  /// first row is `gitRebase`: it has the rare word "commits" in its long text, and
  /// no short text of it is found.
  @Test func theTableIsTheHeadAndOneLineForEachRow() async throws {
    let rows = try await Self.explanation().rows.prefix(1)
    #expect(
      ExplanationTable.table(rows, isTarget: { $0 == "gitCommit" }) == """
        | Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
        |---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
        | 1 | gitRebase | yes | 1.000 | 1.000 | 0.000 | 1.000 | 0.000 | 3.281 (1) | 0.000 (-) | 0.000 (-) | commits 3.281 | - |

        """)
  }
}
