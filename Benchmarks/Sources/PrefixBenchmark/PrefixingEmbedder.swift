import Foundation
import FoundationModelsExtras
import Synchronization

/// An embedder that puts a prefix before each text, and then asks a base
/// embedder.
///
/// The registry calls only `embed(texts:)`, for the items and for the query,
/// so the text does not tell its kind. This embedder uses the order of the
/// measurement: while the catalog embeds, each text is a document. After
/// `startQueries()`, each text is a query. Thus the measurement uses the full
/// search of the registry with no change of the registry.
///
/// The phase and the query texts are in a `Mutex`, so the compiler checks that
/// the type is `Sendable`.
final class PrefixingEmbedder: PooledEmbedding, Sendable {
  /// The state that changes during the measurement.
  private struct State {
    /// Whether each text is a query now.
    var isQueryPhase = false

    /// The texts that the registry embedded as queries, with no prefix.
    var queryTexts: [String] = []

    /// The texts that the registry embedded as documents, with no prefix.
    var documentTexts: [String] = []
  }

  /// The embedder that makes the vectors.
  private let base: any PooledEmbedding

  /// The text before each document.
  private let documentPrefix: String

  /// The text before each query.
  private let queryPrefix: String

  /// The phase and the query texts.
  private let state = Mutex(State())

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
    state.withLock { $0.isQueryPhase = true }
  }

  /// The texts that the registry embedded as queries, with no prefix.
  var embeddedQueryTexts: [String] {
    state.withLock { $0.queryTexts }
  }

  /// The texts that the registry embedded as documents, with no prefix.
  var embeddedDocumentTexts: [String] {
    state.withLock { $0.documentTexts }
  }

  /// The prefix of the phase now.
  private var currentPrefix: String {
    state.withLock { prefix(for: $0) }
  }

  /// The one rule of the prefix: the query prefix in the query phase, else the
  /// document prefix.
  ///
  /// - Parameter state: the state of the phase.
  /// - Returns: the prefix.
  private func prefix(for state: State) -> String {
    state.isQueryPhase ? queryPrefix : documentPrefix
  }

  func embed(texts: [String]) async throws -> [[Float]] {
    let prefix = state.withLock { state in
      if state.isQueryPhase {
        state.queryTexts += texts
      } else {
        state.documentTexts += texts
      }
      return prefix(for: state)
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
