import Foundation
import FoundationModelsExtras

/// An embedder that puts a prefix before each text, and then asks a base
/// embedder.
///
/// The registry calls only `embed(texts:)`, for the items and for the query,
/// so the text does not tell its kind. This embedder uses the order of the
/// measurement: while the catalog embeds, each text is a document. After
/// `startQueries()`, each text is a query. Thus the measurement uses the full
/// search of the registry with no change of the registry.
///
/// `@unchecked Sendable`: `isQueryPhase` and `queryTexts` are guarded by `lock`.
final class PrefixingEmbedder: PooledEmbedding, @unchecked Sendable {
  /// The embedder that makes the vectors.
  private let base: any PooledEmbedding

  /// The text before each document.
  private let documentPrefix: String

  /// The text before each query.
  private let queryPrefix: String

  /// Guards `isQueryPhase` and `queryTexts`.
  private let lock = NSLock()

  /// Whether each text is a query now.
  private var isQueryPhase = false

  /// The texts that the registry embedded as queries, with no prefix.
  private var queryTexts: [String] = []

  /// Makes an embedder with prefixes.
  ///
  /// - Parameters:
  ///   - base: the embedder that makes the vectors.
  ///   - documentPrefix: the text before each document.
  ///   - queryPrefix: the text before each query.
  init(base: any PooledEmbedding, documentPrefix: String, queryPrefix: String) {
    self.base = base
    self.documentPrefix = documentPrefix
    self.queryPrefix = queryPrefix
  }

  /// After this call, each text is a query.
  func startQueries() {
    lock.withLock { isQueryPhase = true }
  }

  /// The texts that the registry embedded as queries, with no prefix.
  var embeddedQueryTexts: [String] {
    lock.withLock { queryTexts }
  }

  /// The prefix of the phase now.
  private var currentPrefix: String {
    lock.withLock { isQueryPhase ? queryPrefix : documentPrefix }
  }

  func embed(texts: [String]) async throws -> [[Float]] {
    let prefix = lock.withLock {
      if isQueryPhase { queryTexts += texts }
      return isQueryPhase ? queryPrefix : documentPrefix
    }
    return try await base.embed(texts: texts.map { prefix + $0 })
  }

  func tokenLimit() async throws -> Int? {
    try await base.tokenLimit()
  }

  func tokenCounts(of texts: [String]) async throws -> [Int] {
    let prefix = currentPrefix
    return try await base.tokenCounts(of: texts.map { prefix + $0 })
  }

  /// No identity: the vectors are not those of the base embedder, so no cache
  /// shares them.
  var embeddingIdentity: EmbeddingIdentity? { nil }
}
