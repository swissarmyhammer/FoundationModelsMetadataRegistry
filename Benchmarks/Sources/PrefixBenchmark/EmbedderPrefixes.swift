import BenchmarkSupport
import FoundationModelsExtras

/// The prefixes of one embedder model: the text before a query and the text
/// before a document, and the loader of the model.
struct EmbedderPrefixes: Sendable {
  /// The runtime that loads a model.
  enum Runtime: String, Sendable {
    /// A Core ML model for the Apple Neural Engine (`CoreMLModelLoader`).
    case coreML = "Core ML"

    /// An MLX model (`HubModelLoader`, the loader of `ModelPool.shared`).
    case mlx = "MLX"
  }

  /// The text before each query.
  let query: String

  /// The text before each document, or `nil` when the model has no document
  /// prefix.
  let document: String?

  /// The runtime that loads the model.
  let runtime: Runtime

  /// Where the texts come from.
  let source: String

  /// The embedder of the hosts: the first entry of `defaultEmbeddingCandidates`
  /// in FoundationModelsRouter (`Sources/FoundationModelsRouter/Core/ProfileDefinition.swift`).
  static let hostDefaultModelRef = "erjigit17/embeddinggemma-300m-ane-coreml"

  /// The prefixes of each embedder that this benchmark knows, by the model ref.
  ///
  /// Copy each text exactly from its source. Do not write a text that no
  /// source gives.
  static let byModelRef: [String: EmbedderPrefixes] = [
    // EmbeddingGemma on the Apple Neural Engine, the embedder of the hosts. The
    // model reads 128 tokens, and the prefix uses some of them (FoundationModelsRouter
    // `docs/ane-embedding.md`).
    // Source of the texts: FoundationModelsRouter
    // `Sources/FoundationModelsRouter/EmbeddingPrefix.swift`, lines 33-37, which
    // `RoutedEmbedder.embed(queries:)` and `embed(documents:)` use. The same texts
    // are `prompts.query` and `prompts.document` of `config_sentence_transformers.json`
    // in https://huggingface.co/mlx-community/embeddinggemma-300m-bf16 and
    // https://huggingface.co/unsloth/embeddinggemma-300m. The Google card
    // (https://huggingface.co/google/embeddinggemma-300m) is gated and was not read.
    hostDefaultModelRef: EmbedderPrefixes(
      query: "task: search result | query: ",
      document: "title: none | text: ",
      runtime: .coreML,
      source:
        "FoundationModelsRouter Sources/FoundationModelsRouter/EmbeddingPrefix.swift:33-37; the same texts are in config_sentence_transformers.json of https://huggingface.co/mlx-community/embeddinggemma-300m-bf16 (the Google card is gated and was not read)"
    ),
    // Qwen3-Embedding, the second choice of the hosts: the query has an
    // instruction, and the document has none.
    // Source: https://huggingface.co/Qwen/Qwen3-Embedding-0.6B
    // (`config_sentence_transformers.json`, `prompts.query`; `prompts.document` is
    // empty; the README: "No need to add instruction for retrieval documents").
    // The MLX model is a conversion of that model.
    "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ": EmbedderPrefixes(
      query:
        "Instruct: Given a web search query, retrieve relevant passages that answer the query\nQuery:",
      document: nil,
      runtime: .mlx,
      source:
        "https://huggingface.co/Qwen/Qwen3-Embedding-0.6B (config_sentence_transformers.json, prompts.query; prompts.document is empty)"
    ),
  ]

  /// An embedder of `ref` with the loader of its runtime. It loads nothing
  /// before its first embed.
  ///
  /// - Parameter ref: the model ref.
  /// - Returns: the embedder.
  func embedder(ref: String) -> PooledEmbedder {
    switch runtime {
    case .coreML:
      PooledEmbedder(ref: ModelRef(ref), pool: ModelPool(loader: CoreMLModelLoader()))
    case .mlx:
      PooledEmbedder(ref: ModelRef(ref))
    }
  }
}

/// One way to embed the texts of a measurement.
enum PrefixCondition: String, CaseIterable, Codable, Sendable {
  /// No prefix: the registry today, which calls only `embed(texts:)`.
  case noPrefix = "no prefix"

  /// The query prefix only.
  case queryPrefix = "query prefix"

  /// The query prefix and the document prefix.
  case bothPrefixes = "query prefix and document prefix"

  /// The prefix before a query in this condition.
  func queryPrefix(of prefixes: EmbedderPrefixes) -> String {
    self == .noPrefix ? "" : prefixes.query
  }

  /// The prefix before a document in this condition.
  func documentPrefix(of prefixes: EmbedderPrefixes) -> String {
    guard self == .bothPrefixes else { return "" }
    guard let document = prefixes.document else {
      // `conditions(for:)` gives `.bothPrefixes` only for a model with a
      // document prefix, so this is a defect of the caller.
      assertionFailure("PrefixCondition.bothPrefixes for a model with no document prefix")
      log("error: the condition with two prefixes has no document prefix")
      return ""
    }
    return document
  }

  /// The conditions that a model can have: the two prefixes only when the model
  /// has a document prefix.
  static func conditions(for prefixes: EmbedderPrefixes) -> [PrefixCondition] {
    prefixes.document == nil ? [.noPrefix, .queryPrefix] : allCases
  }
}
