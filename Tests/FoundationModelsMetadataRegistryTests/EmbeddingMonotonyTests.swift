import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// An item does not go down when it gets an embedding (card
/// 01M9BEG0X2B4M0XHEMN8ADAWV4, the review of candidate 1b+2a). In a catalog with
/// some items embedded and some not, a trigram find with an embedding at a low
/// cosine place stays over a weaker trigram find with no embedding.
@Suite
struct EmbeddingMonotonyTests {
  typealias Item = RetrievalScorerReferenceTests.ParityItem

  /// The query vector. Each filler is near it, and the strong find is far from it.
  static let queryVector: [Float] = [1, 0]

  /// A catalog: the strong find `deploy` (embedded at the last cosine place), the
  /// weaker find `deploy-tool` (no long text, so no embedding), and 40 fillers
  /// (embedded, near the query, no word of the query).
  static func index() -> MetadataIndex<Item> {
    let fillers = (0..<40).map { Item(id: "filler-\($0)", block: "a note about the weather") }
    var index = MetadataIndex(
      items: [Item(id: "deploy", block: "ship the code to a server"), Item(id: "deploy-tool", block: "")]
        + fillers,
      onDiagnostic: { _ in })
    for (id, vector) in [("deploy", [Float(0), 1])]
      + fillers.enumerated().map({ ($1.id, [Float(1), Float($0) * 0.01]) })
    {
      let digest = index.entry(forID: id)!.digests.embeddedText
      index.setParts(
        [EmbeddedPart(digest: digest, range: 0..<0, vector: vector)], forID: id,
        embeddedTextDigest: digest)
    }
    return index
  }

  /// The ids of the rank of `query`, best first.
  static func order(_ query: String) -> [String] {
    let index = index()
    return RetrievalScorer.topMatches(
      in: index, query: query, queryVectors: PreparedQueryVectors([queryVector]),
      signals: SearchSignal.all, limit: 100
    ).map { index.ids[$0.position] }
  }

  /// The exact name (`deploy` for "deploy") stays over a near name
  /// (`deploy-tool`), although only the exact name has an embedding.
  @Test func anExactNameWithAnEmbeddingStaysOverANearNameWithNone() throws {
    let order = Self.order("deploy")
    let exact = try #require(order.firstIndex(of: "deploy"))
    let near = try #require(order.firstIndex(of: "deploy-tool"))
    #expect(exact < near, "order: \(order.prefix(5))")
  }

  /// A one-edit find with the best Dice value (`deploy` for "deploi") stays over
  /// a weaker one-edit find (`deploy-tool`), although only the first has an
  /// embedding.
  @Test func aOneEditFindWithAnEmbeddingStaysOverAWeakerFindWithNone() throws {
    let order = Self.order("deploi")
    let strong = try #require(order.firstIndex(of: "deploy"))
    let weak = try #require(order.firstIndex(of: "deploy-tool"))
    #expect(strong < weak, "order: \(order.prefix(5))")
  }
}
