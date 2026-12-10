import FoundationModelsExtras
import FoundationModelsMetadataRegistry
import Testing

@testable import BenchmarkSupport

/// The copy of the rule of main in `MixedCatalogBenchmark` (`MainRuleCopy`) has the
/// order of `MetadataSearcher`.
@Suite("The copy of the rule of main")
struct MainRuleCopyTests {
  /// Equal scores share the place of the first of them, as `RetrievalScorer.ranking`.
  @Test func equalScoresShareOnePlace() {
    let places = MainRuleCopy.places([3, nil, 5, 3, 1])
    #expect(places.map(\.position) == [2, 0, 3, 4])
    #expect(places.map(\.rank) == [0, 1, 1, 3])
    let values = MainRuleCopy.placeValues([3, nil, 5, 3])
    #expect(values[0] == values[3])
    #expect(values[1] == nil)
    #expect(values[2] == 1)
  }

  /// The find rule of `ShortTextMatch`: `commit` does not find `MIT`, and a plural
  /// finds its singular by the S-stem (card 01M9EANVKNS5TMAX3QH43PW642), but not a
  /// word inside it, and not a stem that shares no trigram with the query word.
  @Test func theFindRuleIsTheRuleOfShortTextMatch() {
    #expect(MainRuleCopy.shortValue(query: "commit", text: "MIT") == 0)
    #expect(MainRuleCopy.shortValue(query: "commits", text: "MIT") == 0)
    #expect(MainRuleCopy.shortValue(query: "comit", text: "commit") > 0)
    #expect(MainRuleCopy.shortValue(query: "go", text: "go") == 1)
    #expect(MainRuleCopy.shortValue(query: "commits", text: "commit") > 0)
    #expect(MainRuleCopy.shortValue(query: "its", text: "it") == 0)
    #expect(MainRuleCopy.shortValue(query: "ios", text: "fileIO") == 0)
  }

  /// Two query words and one text word with no shared trigram: the Dice
  /// coefficient of the words counts each text word one time, so the value is not
  /// more than 1 (`ShortTextStemTests`).
  @Test func theWordDiceValueOfTwoQueryWordsAndOneTextWordIsAtMostOne() {
    #expect((0...1).contains(MainRuleCopy.shortValue(query: "it its", text: "it")))
  }

  /// Two query words with one stem (`query` of `queries` and of `querys`): only the
  /// stem finds the text `query`, and its value is more than 0 and not more than 1.
  @Test func twoQueryWordsWithOneStemFindATextWordWithAValueOfAtMostOne() {
    let value = MainRuleCopy.shortValue(query: "queries querys", text: "query")
    #expect(value > 0 && value <= 1)
  }

  /// A text that a word of the query finds is a better find than a text that only
  /// the S-stem finds (`ShortTextMatch.Find`).
  @Test func aWordFindIsBetterThanAStemFind() {
    #expect(MainRuleCopy.shortFind(query: "list files", text: "fs list directory").find == .word)
    #expect(MainRuleCopy.shortFind(query: "list files", text: "fs copy file").find == .stem)
  }

  /// A position with `isFirst` is before each position without it, and only equal
  /// keys share a place (`RetrievalScorer.ranking`).
  @Test func aFirstPositionIsBeforeAHigherScore() {
    let places = MainRuleCopy.places([3, 5, 3], isFirst: [true, false, false])
    #expect(places.map(\.position) == [0, 1, 2])
    #expect(places.map(\.rank) == [0, 1, 2])
  }

  /// The vectors of `LetterEmbedder` for the long texts and the queries.
  ///
  /// - Parameters:
  ///   - items: the catalog.
  ///   - queries: the queries.
  /// - Returns: the vector of each text.
  static func letterVectors(items: [MixedItem], queries: [String]) -> [String: [Float]] {
    let texts = Set(items.compactMap(\.longText) + queries)
    return Dictionary(uniqueKeysWithValues: texts.map { ($0, LetterEmbedder.vector(of: $0)) })
  }

  /// For each probe of `MixedCatalog` and each round of each layout, the copy has
  /// the order of the registry: with no embedder, with an embedder of many cosines,
  /// and with an embedder that gives each item the same cosine (one shared place).
  @Test(arguments: ["no embedder", "letters", "constant"])
  func theCopyHasTheOrderOfTheRegistry(embedderName: String) async throws {
    let queries = MixedCatalog.probes.map(\.text)
    for layout in MixedCatalog.layouts {
      for hasLongText in layout.rounds {
        let items = MixedCatalog.items(hasLongText: hasLongText)
        let embedder: (any PooledEmbedding)?
        var vectors: [String: [Float]] = [:]
        switch embedderName {
        case "letters":
          embedder = LetterEmbedder()
          vectors = Self.letterVectors(items: items, queries: queries)
        case "constant":
          embedder = ConstantEmbedder()
          let texts = Set(items.compactMap(\.longText) + queries)
          vectors = Dictionary(uniqueKeysWithValues: texts.map { ($0, ConstantEmbedder.vector) })
        default:
          embedder = nil
        }
        let differences = try await MixedCatalogCheck.differences(
          items: items, queries: queries, embedder: embedder, vectors: vectors)
        #expect(
          differences.isEmpty,
          "\(layout.name): \(differences.prefix(3).map { "\($0.query): copy \($0.copy.prefix(5)), registry \($0.registry.prefix(5))" })"
        )
      }
    }
  }
}
