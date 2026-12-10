import Testing

@testable import FoundationModelsMetadataRegistry

/// A short text word that is the S-stem of a query word is found, when the stem
/// shares a trigram with the query word (`ShortTextMatch`, card
/// 01M9EANVKNS5TMAX3QH43PW642).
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

  /// A stem that shares no trigram with its query word is not a find: a stem of
  /// one or two letters (`io` of `ios`, `it` of `its`, `ha` of `has`) has no
  /// trigram, and `fly` shares none with `flies`.
  @Test(arguments: [
    ("ios", "IO"), ("its", "it"), ("has", "ha"), ("ios", "fileIO"), ("flies", "fly"),
  ])
  func aStemThatSharesNoTrigramWithItsQueryWordIsNotFound(query: String, text: String) {
    #expect(ShortTextMatch(query: query).score(of: text) == 0)
  }

  /// Two query words of one stem and one text word: the Dice coefficient of the
  /// words counts each text word one time, so the value is not more than 1.
  @Test func theValueOfTwoQueryWordsOfOneStemIsAtMostOne() {
    #expect((0...1).contains(ShortTextMatch(query: "it its").score(of: "it")))
  }

  /// The search does not find `fly` for `flies`: the stem shares no trigram with
  /// the query word.
  @Test func theSearchDoesNotFindAStemThatSharesNoTrigramWithTheQuery() async throws {
    let searcher = MetadataSearcher(
      items: [QueryItem("fly", ""), QueryItem("bee", "")], mode: .retrieval,
      onDiagnostic: { _ in })
    #expect(try await searcher.ids("flies").isEmpty)
  }
}
