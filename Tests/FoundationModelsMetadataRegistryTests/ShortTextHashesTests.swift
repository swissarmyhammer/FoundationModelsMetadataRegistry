import Testing

@testable import FoundationModelsMetadataRegistry

/// The stored hashes of a short text tell at once that a query does not find the
/// text, and never hide a text that the query finds.
@Suite struct ShortTextHashesTests {
  /// Queries with each rule of `ShortTextMatch`: the word, the start of a word,
  /// one edit, two words written together, a word of two letters, and words
  /// that find nothing.
  static let queries = [
    "commit", "comm", "comit", "commmit", "quiz mainbranch", "go", "golang", "mit", "orancre",
    "habriguJo failed", "session", "sesion 12",
  ]

  /// Short texts, among them ids in the form of the scale corpus.
  static let texts = [
    "commit", "main-branch", "go", "gopher", "MIT", "session-12/3", "habriguJo", "lint", "",
  ]

  @Test func eachTextThatAQueryFindsMayBeFound() {
    let missed = Self.queries.flatMap { query in
      let match = ShortTextMatch(query: query)
      return Self.texts.filter { text in
        match.score(of: text) > 0 && !match.mayFind(ShortTextHashes(text: text))
      }.map { "\(query) -> \($0)" }
    }

    #expect(missed.isEmpty)
  }

  @Test func aTextWithNoTrigramAndNoWordOfTheQueryIsNotFound() {
    #expect(!ShortTextMatch(query: "orancre").mayFind(ShortTextHashes(text: "session-12/3")))
  }
}
