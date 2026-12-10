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

  /// Two query words and one text word with no shared trigram: the Dice
  /// coefficient of the words counts each text word one time. Thus the value is
  /// not more than 1. The stem `it` of `its` has no trigram, so it finds nothing.
  @Test func theWordDiceValueOfTwoQueryWordsAndOneTextWordIsAtMostOne() {
    #expect((0...1).contains(ShortTextMatch(query: "it its").score(of: "it")))
  }

  /// Two query words with one stem (`query` of `queries` and of `querys`) and the
  /// text `query`: only the stem finds the text. The value is the trigram Dice
  /// value, so it is more than 0 and not more than 1.
  @Test func twoQueryWordsWithOneStemFindATextWordWithAValueOfAtMostOne() {
    let value = ShortTextMatch(query: "queries querys").score(of: "query")
    #expect(value > 0 && value <= 1)
  }

  /// A limit of the S stemmer: it reads only the ending of a word, so it also
  /// removes the "s" of a word that is not a plural.
  @Test(arguments: [("news", "createNew"), ("lens", "strLen")])
  func aWordThatEndsInSFindsTheWordWithNoS(query: String, text: String) {
    #expect(ShortTextMatch(query: query).score(of: text) > 0)
  }

  /// A limit of the S stemmer: rule 2 keeps the "e" of "es", so the stem of
  /// `boxes` is `boxe` and the stem of `branches` is `branche`.
  @Test(arguments: [("boxes", "box"), ("branches", "branch")])
  func aPluralInEsDoesNotFindItsSingular(query: String, text: String) {
    #expect(ShortTextMatch(query: query).score(of: text) == 0)
  }

  /// A stem find does not lower the item that gets it: it can only raise its
  /// short value. Two items have the same block; only `cookBoilPasta` has the
  /// stem `pasta` of the query word `pastas`. The other item is first in the
  /// catalog and first by its id, so a tie puts it first.
  @Test func anItemWithAStemFindIsNotBelowAnEqualItemWithNoFind() async throws {
    let block = "Boil pastas in salted water."
    let searcher = MetadataSearcher(
      items: [QueryItem("cookBoilBeans", block), QueryItem("cookBoilPasta", block)],
      mode: .retrieval, onDiagnostic: { _ in })
    let ids = try await searcher.search(query: .gmt("pastas"), limit: 10, snippetLength: nil)
      .hits.map(\.id)
    #expect(ids.prefix(1) == ["cookBoilPasta"], "order: \(ids)")
  }

  /// The search does not find `fly` for `flies`: the stem shares no trigram with
  /// the query word.
  @Test func theSearchDoesNotFindAStemThatSharesNoTrigramWithTheQuery() async throws {
    let searcher = MetadataSearcher(
      items: [QueryItem("fly", ""), QueryItem("bee", "")], mode: .retrieval,
      onDiagnostic: { _ in })
    #expect(try await searcher.ids("flies").isEmpty)
  }

  /// A text that a rule of main finds (the word, a word that contains it, or a
  /// word one edit from it) is a better find than a text that only the stem
  /// finds, at each Dice value. "files" finds `fs copy file` only by the stem,
  /// with the higher Dice value; "list" finds `fs list directory` as a word.
  @Test func aTextThatAWordFindsIsBeforeATextThatOnlyTheStemFinds() {
    let match = ShortTextMatch(query: "list files")
    #expect(match.value(of: "fs list directory") > match.value(of: "fs copy file"))
  }

  /// In the trigram list, an item with a word find is before an item whose only
  /// find is a stem find. Neither item has a long text. Without the key,
  /// `fsCopyFile` is first: its Dice value with "list files" is higher
  /// (card 01M9EANVKNS5TMAX3QH43PW642, `MixedCatalogBenchmark`).
  @Test func anItemWithAWordFindIsBeforeAnItemWithOnlyAStemFind() async throws {
    let searcher = MetadataSearcher(
      items: [QueryItem("fsCopyFile", ""), QueryItem("fsListDirectory", "")], mode: .retrieval,
      onDiagnostic: { _ in })
    let ids = try await searcher.search(query: .gmt("list files"), limit: 10, snippetLength: nil)
      .hits.map(\.id)
    #expect(ids == ["fsListDirectory", "fsCopyFile"])
  }

  /// The key acts only in the trigram list: it does not lower an item that its
  /// long text ranks. `fsCopyFile` has "files" in its long text, and BM25 puts it
  /// first in the long list; only the stem finds its id. `fsListFiles` has the
  /// word "files" in its id and no long text. The two values are equal, and the
  /// stem find adds to the evidence of `fsCopyFile`, so it is first. A key before
  /// the fused value puts it second. ("files" is in one half of the long texts,
  /// so it is not a rare word.)
  @Test func theStemKeyDoesNotLowerAnItemThatItsLongTextRanks() async throws {
    let searcher = MetadataSearcher(
      items: [
        QueryItem("fsListFiles", ""), QueryItem("fsCopyFile", "Copy files to a folder."),
        QueryItem("noteTakeNote", "Write a short note."),
      ], mode: .retrieval, onDiagnostic: { _ in })
    let ids = try await searcher.search(query: .gmt("files"), limit: 10, snippetLength: nil)
      .hits.map(\.id)
    #expect(ids.prefix(2) == ["fsCopyFile", "fsListFiles"], "order: \(ids)")
  }

  /// The stored hashes of an id do not rule out a stem find
  /// (`ShortTextMatch.mayFind(_:)`): the stem shares a trigram with its query word,
  /// so the hash of that trigram is in the hashes of the query and of the id.
  @Test(arguments: [
    ("pastas", "cookBoilPasta"), ("cherries", "cookPickCherry"), ("commits", "gitCommit"),
    ("news", "createNew"),
  ])
  func theHashesDoNotRuleOutAStemFind(query: String, id: String) {
    #expect(ShortTextMatch(query: query).mayFind(ShortTextHashes(text: id)))
  }
}
