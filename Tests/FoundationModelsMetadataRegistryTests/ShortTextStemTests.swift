import Testing

@testable import FoundationModelsMetadataRegistry

/// A short text word that is the S-stem of a query word is found as an equal word
/// (`ShortTextMatch`, card 01M9EANVKNS5TMAX3QH43PW642).
@Suite struct ShortTextStemTests {
  @Test func aPluralFindsItsSingular() {
    #expect(ShortTextMatch(query: "pastas").score(of: "cookBoilPasta") > 0)
    #expect(ShortTextMatch(query: "cherries").score(of: "cookPickCherry") > 0)
  }

  /// The stem is inside the query word only by the plural ending: another word
  /// inside the query word stays not found.
  @Test func aPluralDoesNotFindAWordInsideIt() {
    #expect(ShortTextMatch(query: "commits").score(of: "MIT") == 0)
    #expect(ShortTextMatch(query: "commits").score(of: "comm") == 0)
  }

  /// A stem with no trigram counts as an equal word in the Dice coefficient of
  /// the words.
  @Test func aStemWithNoTrigramIsASharedWord() {
    #expect(ShortTextMatch(query: "its").score(of: "it") == 1)
  }

  /// `fly` shares no trigram with `flies`, so the stored trigrams do not find the
  /// item: the scorer looks for the stem as a term.
  @Test func theSearchFindsAStemThatSharesNoTrigramWithTheQuery() async throws {
    let searcher = MetadataSearcher(
      items: [QueryItem("fly", ""), QueryItem("bee", "")], mode: .retrieval,
      onDiagnostic: { _ in })
    #expect(try await searcher.ids("flies") == ["fly"])
  }
}
