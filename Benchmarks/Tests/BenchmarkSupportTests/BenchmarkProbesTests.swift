import Testing

@testable import BenchmarkSupport

/// The rules of the typo set and of the common-word probes.
@Suite("Benchmark probes")
struct BenchmarkProbesTests {
  /// The longest word gets the next letter at its middle.
  @Test func theTypoChangesTheMiddleLetterOfTheLongestWord() {
    #expect(BenchmarkProbes.typo(of: "commit my staged changes") == "commit my staged chaoges")
  }

  /// Of two words of the same length, the first one changes; `z` becomes `a`, and
  /// the case stays.
  @Test func theTypoTakesTheFirstLongestWordAndWrapsTheAlphabet() {
    #expect(BenchmarkProbes.typo(of: "fizz buzz") == "fiaz buzz")
    #expect(BenchmarkProbes.typo(of: "AZB") == "AAB")
  }

  /// A hyphen and a comma end a word.
  @Test func theTypoReadsOnlyLetters() {
    #expect(BenchmarkProbes.typo(of: "half-done edits") == "half-done edjts")
    #expect(BenchmarkProbes.typo(of: "branch,tag") == "braoch,tag")
  }

  /// A letter that is not ASCII ends a word: "résumé" gives the words "r" and "sum".
  @Test func theTypoReadsOnlyASCIILetters() {
    #expect(BenchmarkProbes.typo(of: "naïve résumé") == "naïve résvmé")
  }

  /// A word of one or two letters gets the typo too: the middle of "go" is "o".
  @Test func theTypoChangesAShortWord() {
    #expect(BenchmarkProbes.typo(of: "go to") == "gp to")
    #expect(BenchmarkProbes.typo(of: "a") == "b")
  }

  /// A text with no letter stays the same.
  @Test func aTextWithNoWordHasNoTypo() {
    #expect(BenchmarkProbes.typo(of: "42 - 7") == "42 - 7")
  }

  /// Each derived query differs from its intent, and keeps its targets.
  @Test func eachTypoQueryHasOneChangedLetter() {
    #expect(BenchmarkProbes.typoIntents.count == BenchmarkProbes.sourceIntents.count)
    for (typo, intent) in zip(BenchmarkProbes.typoIntents, BenchmarkProbes.sourceIntents) {
      #expect(typo.relevantIDs == intent.relevantIDs)
      #expect(typo.kind == intent.kind)
      let changed = zip(typo.text, intent.text).count { $0 != $1 }
      #expect(typo.text.count == intent.text.count && changed == 1, "\(typo.text)")
    }
  }

  /// A common word is in at least one half of the texts; an empty text does not
  /// count.
  @Test func aCommonWordIsInAtLeastOneHalfOfTheTexts() {
    let texts = ["the cat", "the dog", "a bird", "the fish and a cat", ""]
    #expect(BenchmarkProbes.commonWords(in: texts) == ["the", "a", "cat"])
  }

  /// Each common-word probe is an intent with one common word at its end.
  @Test func eachCommonWordProbeEndsWithACommonWord() {
    let words = BenchmarkProbes.commonWords
    #expect(!words.isEmpty)
    #expect(
      BenchmarkProbes.commonWordIntents.count == words.count * BenchmarkProbes.sourceIntents.count)
    for probe in BenchmarkProbes.commonWordIntents {
      #expect(words.contains { probe.text.hasSuffix(" \($0)") })
    }
  }

  /// The plural rule of set A.
  @Test func thePluralFollowsTheRegularRule() {
    #expect(BenchmarkProbes.plural(of: "branch") == "branches")
    #expect(BenchmarkProbes.plural(of: "box") == "boxes")
    #expect(BenchmarkProbes.plural(of: "push") == "pushes")
    #expect(BenchmarkProbes.plural(of: "entry") == "entries")
    #expect(BenchmarkProbes.plural(of: "key") == "keys")
    #expect(BenchmarkProbes.plural(of: "commit") == "commits")
    #expect(BenchmarkProbes.plural(of: "glass") == nil)
  }

  /// Each plural query of set A is here one time, and each target has the word.
  @Test func eachPluralQueryIsUniqueAndHasItsTargets() {
    let texts = BenchmarkProbes.pluralIntents.map(\.text)
    #expect(Set(texts).count == texts.count)
    let branches = BenchmarkProbes.pluralIntents.first { $0.text == "branches" }
    #expect(branches?.relevantIDs == ["gitBranch", "gardenPruneBranch"])
    #expect(!texts.contains("gits"))
  }

  /// The targets of a plural are the items with the word or with the plural as an
  /// id word: "tracks" finds "track" and "tracks".
  @Test func aPluralQueryTargetsTheWordAndThePlural() {
    let tracks = BenchmarkProbes.pluralIntents.first { $0.text == "tracks" }
    #expect(tracks?.relevantIDs == ["healthTrackSleep", "musicMixTracks"])
  }

  /// Set A skips an id word of fewer than 3 letters and an id word that ends in
  /// `s`, and names the cause.
  @Test func setASkipsShortWordsAndWordsThatEndInS() {
    let skipped = BenchmarkProbes.pluralSkippedWords
    #expect(
      skipped.contains(.init(word: "in", reason: BenchmarkProbes.tooShortReason)))
    #expect(
      skipped.contains(.init(word: "tracks", reason: BenchmarkProbes.endsInSReason)))
    #expect(!BenchmarkProbes.pluralIntents.map(\.text).contains("ins"))
    #expect(Set(skipped.map(\.word)).count == skipped.count)
  }

  /// Set A2 puts the first id word of the target in the plural.
  @Test func aLexicalIntentGetsThePluralOfItsIdWord() {
    let texts = BenchmarkProbes.pluralLexicalIntents.map(\.text)
    #expect(texts.contains("commits my staged changes"))
    #expect(texts.contains("create a new branches"))
  }

  /// Set A2 keeps the punctuation next to the word, and skips a word of fewer than 3
  /// letters.
  @Test func setA2KeepsPunctuationAndSkipsShortWords() {
    let comma = LabeledIntent(
      text: "make a (branch), now", relevantIDs: ["gitBranch"], kind: .lexical)
    #expect(BenchmarkProbes.pluralOfFirstIDWord(in: comma)?.text == "make a (branches), now")
    let short = LabeledIntent(
      text: "in online", relevantIDs: ["travelOnlineCheckIn"], kind: .lexical)
    #expect(BenchmarkProbes.pluralOfFirstIDWord(in: short)?.text == "in onlines")
    let none = LabeledIntent(text: "in", relevantIDs: ["travelOnlineCheckIn"], kind: .lexical)
    #expect(BenchmarkProbes.pluralOfFirstIDWord(in: none) == nil)
  }

  /// A piece of text in three parts around its letters.
  @Test func theLetterCoreKeepsTheCharactersAroundTheLetters() {
    #expect(BenchmarkProbes.letterCore(of: "(branch),") == ("(", "branch", "),"))
    #expect(BenchmarkProbes.letterCore(of: "half-done") == ("", "half-done", ""))
    #expect(BenchmarkProbes.letterCore(of: "42") == ("42", "", ""))
  }

  /// Set B1 has one query for each domain, with each item of the domain.
  @Test func eachDomainValueFindsItsItems() {
    #expect(BenchmarkProbes.domainIntents.count == BenchmarkDomain.allCases.count)
    #expect(
      BenchmarkProbes.domainIntents.map(\.relevantIDs.count).reduce(0, +)
        == BenchmarkCatalog.items.count)
  }

  /// Set B3 has one query for each item: its domain value and the rarest word of its
  /// long text. The target is the item.
  @Test func eachItemHasADomainAndRareWordQuery() {
    let intents = BenchmarkProbes.domainAndRareWordIntents
    let items = BenchmarkCatalog.items
    #expect(intents.count == items.count)
    let rarest = BenchmarkProbes.wordsByRarity(of: items.map(\.block)).map(\.first)
    for (intent, (item, word)) in zip(intents, zip(items, rarest)) {
      #expect(intent.relevantIDs == [item.id])
      #expect(intent.text == "\(item.domain.rawValue) \(word ?? "")")
    }
  }

  /// A cut can make a whole id word of another item, and set C names that item.
  @Test func aCutWordOfAnotherItemIsMarked() {
    let track = BenchmarkProbes.partialQueries.first { $0.intent.text == "music mix track" }
    #expect(track?.otherItemsWithCutWord == ["healthTrackSleep"])
    let pasta = BenchmarkProbes.partialQueries.first { $0.intent.text == "cook boil past" }
    #expect(pasta?.otherItemsWithCutWord == [])
  }

  /// An empty text and a text that ends in a space have no partial: the last word
  /// is empty.
  @Test func aTextWithNoLastWordHasNoPartial() {
    #expect(BenchmarkProbes.partials(of: "").isEmpty)
    #expect(BenchmarkProbes.partials(of: "boil pasta ").isEmpty)
  }

  /// Set C cuts the last word to each length from 3 to its length less one.
  @Test func thePartialsCutTheLastWord() {
    let partials = BenchmarkProbes.partials(of: "boil pasta")
    #expect(partials.map(\.text) == ["boil past", "boil pas"])
    #expect(partials.map(\.lettersCut) == [1, 2])
    #expect(BenchmarkProbes.partials(of: "git tag").isEmpty)
    #expect(BenchmarkProbes.partials(of: "merge").map(\.text) == ["merg", "mer"])
  }

  /// The common words have the word that the review named.
  @Test func theCommonWordsHaveTheWordOfTheReview() {
    #expect(BenchmarkProbes.commonWords.contains("in"))
  }
}
