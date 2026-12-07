import FoundationModelsExtras

/// A test embedder that reads each text as a whole: it has no real limit, and
/// each character is a token. Thus a test that does not examine the limit gets
/// no `.embeddingTokenLimitUnknown`.
protocol WholeTextEmbedding: PooledEmbedding {}

extension WholeTextEmbedding {
  func tokenLimit() async throws -> Int? { .max }

  func tokenCounts(of texts: [String]) async throws -> [Int] { texts.map(\.count) }
}
