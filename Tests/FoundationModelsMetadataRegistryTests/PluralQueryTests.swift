import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// A query with the plural of an id word finds the item with the singular (card
/// 01M9EANVKNS5TMAX3QH43PW642). The catalog is a small part of the benchmark catalog
/// (`Benchmarks/Sources/BenchmarkSupport/BenchmarkCatalog.swift`), with the same texts.
@Suite struct PluralQueryTests {
  static let items = [
    QueryItem("gitCommit", "Record the staged changes in the repository with a commit message."),
    QueryItem("gitRebase", "Replay your local commits on top of the updated upstream branch."),
    QueryItem("gitStash", "Stash uncommitted changes and restore a clean working tree."),
    QueryItem("cookBoilPasta", "Boil pasta in salted water until it is tender."),
    QueryItem("fsCopyFile", "Copy a file to another folder."),
  ]

  /// The first page of a `.retrieval` search with no embedder (BM25 and trigram).
  static func hits(_ query: String) async throws -> [SearchHit<QueryItem>] {
    let searcher = MetadataSearcher(items: items, mode: .retrieval, onDiagnostic: { _ in })
    return try await searcher.search(query: .gmt(query), limit: 10, snippetLength: nil).hits
  }

  /// "pastas" finds `cookBoilPasta` by its id: the key `id` is a matched key.
  @Test func thePluralOfAnIdWordFindsTheItemByItsID() async throws {
    let hit = try await Self.hits("pastas").first { $0.id == "cookBoilPasta" }
    #expect(hit?.matchedKeys.contains(SearchMetadata.Key.id) == true)
  }
}
