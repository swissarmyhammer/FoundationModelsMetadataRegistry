/// The embedder that the benchmark programs load by default.
public enum BenchmarkEmbedder {
  /// The embedder of the hosts: the first entry of `defaultEmbeddingCandidates`
  /// in FoundationModelsRouter (`Sources/FoundationModelsRouter/Core/ProfileDefinition.swift`).
  /// A Core ML model, which `CoreMLModelLoader` loads from the Hugging Face cache.
  public static let hostModelRef = "erjigit17/embeddinggemma-300m-ane-coreml"
}
