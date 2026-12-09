import FoundationModelsExtras

/// A FoundationModelsExtras `PooledEmbedding` that loads nothing: the vector of a
/// text is the count of each letter from `a` to `z` in it, in lowercase.
///
/// Two texts with other letters have other cosines, so the cosine list has many
/// places, and a test can make the same vectors with no model.
struct LetterEmbedder: PooledEmbedding {
  /// The letters of the vector, in order.
  static let letters = Array("abcdefghijklmnopqrstuvwxyz")

  /// The vector of one text.
  ///
  /// - Parameter text: the text.
  /// - Returns: the count of each letter of `letters`.
  static func vector(of text: String) -> [Float] {
    let lowercased = text.lowercased()
    return letters.map { letter in Float(lowercased.count { $0 == letter }) }
  }

  /// Gives the vector of each text.
  ///
  /// - Parameter texts: the texts.
  /// - Returns: one vector for each text.
  func embed(texts: [String]) async throws -> [[Float]] {
    texts.map(Self.vector(of:))
  }
}
