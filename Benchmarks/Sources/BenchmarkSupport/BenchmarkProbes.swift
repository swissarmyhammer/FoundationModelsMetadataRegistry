import FoundationModelsMetadataRegistry

/// The derived query sets of card 01M9BEG0X2B4M0XHEMN8ADAWV4: the typo set, the
/// common-word probes, the inflected forms (set A), the queries of a shared
/// metadata value (set B) and the partial last word (set C). A derived query of a
/// labeled intent has the targets of that intent.
///
/// No random number makes a derived query. Each rule is written here, so that a
/// run gives the same queries each time.
public enum BenchmarkProbes {
  /// The kinds of intent that the derived queries come from: each kind with a
  /// target. An off-topic intent has no target, so a derived query of it has no
  /// rank to measure.
  public static let sourceKinds: [LabeledIntent.Kind] = [.lexical, .paraphrase, .multiStep]

  /// The typo set: each intent of `sourceKinds` with one edit in one word
  /// (`typo(of:)`).
  public static let typoIntents: [LabeledIntent] = sourceIntents.map {
    LabeledIntent(text: typo(of: $0.text), relevantIDs: $0.relevantIDs, kind: $0.kind)
  }

  /// The common-word probes: each intent of `sourceKinds` with one common word
  /// (`commonWords`) added at its end, one probe for each common word.
  public static let commonWordIntents: [LabeledIntent] = commonWords.flatMap { word in
    sourceIntents.map {
      LabeledIntent(text: "\($0.text) \(word)", relevantIDs: $0.relevantIDs, kind: $0.kind)
    }
  }

  /// The common words of the probes: `commonWords(in:)` over the blocks of
  /// `BenchmarkCatalog.items`, and then `in`. The independent review of card
  /// 01M9BEG0X2B4M0XHEMN8ADAWV4 named `in`: it is a word of the ids
  /// `travelOnlineCheckIn` and `healthWeighIn`, so a short text has it as a whole
  /// word, and 13 of the 62 blocks have it. The words over the line of
  /// `commonWords(in:)` are in no id of the catalog.
  public static let commonWords =
    commonWords(in: BenchmarkCatalog.items.map(\.block)).filter { $0 != reviewWord }
    + [reviewWord]

  /// The common word that the independent review named (see `commonWords`).
  static let reviewWord = "in"

  /// The intents that the derived queries come from, in the order of
  /// `BenchmarkIntents.all`.
  static let sourceIntents = BenchmarkIntents.all.filter { sourceKinds.contains($0.kind) }

  /// The query with one wrong letter. The rule:
  ///
  /// 1. A word is a run of ASCII letters. Of the words of the text, take the
  ///    longest one; of two words of the same length, the first one.
  /// 2. In that word, take the letter at the middle: the index `count / 2`, from 0.
  /// 3. Put the next letter of the alphabet in its place, in the same case; `z`
  ///    becomes `a`.
  ///
  /// So "commit my staged changes" becomes "commit my staged chaoges". A wrong
  /// letter is one of the four errors of Damerau ("A technique for computer
  /// detection and correction of spelling errors", CACM 7(3), 1964), the source of
  /// the one-edit rule of `ShortTextMatch` in the registry.
  ///
  /// - Parameter text: the query.
  /// - Returns: the query with one letter changed, or `text` when it has no word.
  public static func typo(of text: String) -> String {
    var characters = Array(text)
    var longest: Range<Int>?
    var start: Int?
    for index in 0...characters.count {
      let isLetter = index < characters.count && isASCIILetter(characters[index])
      if isLetter, start == nil { start = index }
      if !isLetter, let first = start {
        if (longest?.count ?? 0) < index - first { longest = first..<index }
        start = nil
      }
    }
    guard let word = longest else { return text }
    let middle = word.lowerBound + word.count / 2
    characters[middle] = nextLetter(characters[middle])
    return String(characters)
  }

  /// The words that at least one half of the long texts have. These are the words
  /// that are not rare by the line of `RetrievalScorer` in the registry: a word is
  /// rare when fewer than one half of the long texts have it (its weight of
  /// Robertson and Sparck Jones, `log((N - n + 0.5) / (n + 0.5))`, is above 0).
  /// So the line comes from the scorer, and this program adds no number.
  ///
  /// - Parameter texts: the long texts. An empty text (no token) is not a long text.
  /// - Returns: the words, the word that the most texts have first; at the same
  ///   count, in alphabetical order.
  public static func commonWords(in texts: [String]) -> [String] {
    let sets = texts.map { Set(Tokenizer.tokenize(text: $0)) }.filter { !$0.isEmpty }
    var counts: [String: Int] = [:]
    for set in sets {
      for word in set { counts[word, default: 0] += 1 }
    }
    return counts.filter { $0.value + $0.value >= sets.count }
      .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
      .map(\.key)
  }

  // MARK: - Set A: inflected forms

  /// The regular English plural of a word, or `nil` for a word that ends in `s`.
  /// The rule: a word that ends in `x`, `z`, `ch` or `sh` takes `es`; a consonant
  /// and then `y` becomes `ies`; each other word takes `s`.
  ///
  /// - Parameter word: the word, in lowercase.
  /// - Returns: the plural, or `nil`.
  public static func plural(of word: String) -> String? {
    guard let last = word.last, last != "s" else { return nil }
    if last == "x" || last == "z" || word.hasSuffix("ch") || word.hasSuffix("sh") {
      return word + "es"
    }
    let beforeLast = word.dropLast().last
    if last == "y", let beforeLast, !"aeiou".contains(beforeLast) {
      return word.dropLast() + "ies"
    }
    return word + "s"
  }

  /// The length of a trigram: a word of fewer letters has no trigram, so the
  /// trigram signal finds it only as an equal word (`ShortTextMatch` of the
  /// registry, `Tokenizer.charTrigrams`).
  static let trigramLength = 3

  /// Set A, the plural of each id word. For each item, each word of
  /// `Tokenizer.tokenize(text: id)` after the first one (the domain) with at least
  /// `trigramLength` letters gives the query of its plural (`plural(of:)`). The
  /// targets are the items whose id has the word. Each query is here one time.
  public static let pluralIntents: [LabeledIntent] = {
    var seen: Set<String> = []
    var intents: [LabeledIntent] = []
    for item in BenchmarkCatalog.items {
      for word in Tokenizer.tokenize(text: item.id).dropFirst()
      where word.count >= trigramLength {
        guard let query = plural(of: word), seen.insert(query).inserted else { continue }
        let targets = BenchmarkCatalog.items.filter {
          Tokenizer.tokenize(text: $0.id).dropFirst().contains(word)
        }
        intents.append(
          LabeledIntent(text: query, relevantIDs: Set(targets.map(\.id)), kind: .lexical))
      }
    }
    return intents
  }()

  /// Set A, the second part: each lexical intent with its first word that is a
  /// word of the id of its target (after the domain, with a plural) in the plural.
  /// The targets stay. An intent with no such word is not here.
  public static let pluralLexicalIntents: [LabeledIntent] = sourceIntents.filter {
    $0.kind == .lexical
  }.compactMap { intent in
    let idWords = Set(intent.relevantIDs.flatMap { Tokenizer.tokenize(text: $0).dropFirst() })
    var words = intent.text.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
    guard
      let index = words.firstIndex(where: {
        idWords.contains($0.lowercased()) && plural(of: $0.lowercased()) != nil
      }), let plural = plural(of: words[index].lowercased())
    else { return nil }
    words[index] = plural
    return LabeledIntent(
      text: words.joined(separator: " "), relevantIDs: intent.relevantIDs, kind: intent.kind)
  }

  // MARK: - Set B: a shared metadata value

  /// The metadata key of the domain in the catalog variant of set B.
  public static let domainKey = "domain"

  /// Set B1: each domain value alone. The targets are the items of the domain.
  public static let domainIntents: [LabeledIntent] = BenchmarkDomain.allCases.map { domain in
    LabeledIntent(
      text: domain.rawValue,
      relevantIDs: Set(BenchmarkCatalog.items.filter { $0.domain == domain }.map(\.id)),
      kind: .lexical)
  }

  /// Set B3: for each item, its domain value and then the rarest word of its long
  /// text (`wordsByRarity`). The target is the item.
  public static let domainAndRareWordIntents: [LabeledIntent] = zip(
    BenchmarkCatalog.items, wordsByRarity(of: BenchmarkCatalog.items.map(\.block))
  ).compactMap { item, words in
    words.first.map {
      LabeledIntent(text: "\(item.domain.rawValue) \($0)", relevantIDs: [item.id], kind: .lexical)
    }
  }

  /// The distinct words of each text, the word that the fewest texts have first;
  /// at the same count, in the order of the text. The rule of the probes "one word
  /// of the text" of `MixedCatalogBenchmark`.
  ///
  /// - Parameter texts: the texts.
  /// - Returns: the words of each text, in the order of `texts`.
  public static func wordsByRarity(of texts: [String]) -> [[String]] {
    let words = texts.map { text in
      Tokenizer.tokenize(text: text).reduce(into: [String]()) {
        if !$0.contains($1) { $0.append($1) }
      }
    }
    let frequency = Dictionary(words.joined().map { ($0, 1) }, uniquingKeysWith: +)
    return words.map { words in
      words.enumerated().sorted {
        (frequency[$0.element, default: 0], $0.offset) < (
          frequency[$1.element, default: 0], $1.offset
        )
      }.map(\.element)
    }
  }

  // MARK: - Set C: a partial last word

  /// The words of an id: `gitCherryPick` gives `git cherry pick`.
  ///
  /// - Parameter id: the id.
  /// - Returns: the tokens of the id, with one space between them.
  public static func name(of id: String) -> String {
    Tokenizer.tokenize(text: id).joined(separator: " ")
  }

  /// One query of set C: a text with its last word cut, and the count of letters
  /// cut.
  public struct PartialQuery: Sendable {
    /// The source of the query: `lexical`, `multiStep` or `name`.
    public let source: String

    /// The count of letters cut from the last word.
    public let lettersCut: Int

    /// The query, with the targets of its source.
    public let intent: LabeledIntent
  }

  /// The texts of `text` with its last word cut to each length from
  /// `trigramLength` to the length of the word less one, the longest first.
  ///
  /// - Parameter text: the text. Its words have one space between them.
  /// - Returns: each cut text, with the count of letters cut.
  public static func partials(of text: String) -> [(text: String, lettersCut: Int)] {
    guard let space = text.lastIndex(of: " ").map({ text.index(after: $0) }) ?? text.indices.first
    else { return [] }
    let word = text[space...]
    guard word.count > trigramLength else { return [] }
    return (trigramLength..<word.count).reversed().map { length in
      (String(text[..<space]) + word.prefix(length), word.count - length)
    }
  }

  /// Set C: each lexical and multi-step intent, and the name of each item
  /// (`name(of:)`), with its last word cut (`partials(of:)`). The targets stay; the
  /// target of a name is its item.
  public static let partialQueries: [PartialQuery] =
    sourceIntents.filter { $0.kind == .lexical || $0.kind == .multiStep }.flatMap { intent in
      partials(of: intent.text).map {
        PartialQuery(
          source: intent.kind.rawValue, lettersCut: $0.lettersCut,
          intent: LabeledIntent(text: $0.text, relevantIDs: intent.relevantIDs, kind: intent.kind))
      }
    }
    + BenchmarkCatalog.items.flatMap { item in
      partials(of: name(of: item.id)).map {
        PartialQuery(
          source: "name", lettersCut: $0.lettersCut,
          intent: LabeledIntent(text: $0.text, relevantIDs: [item.id], kind: .lexical))
      }
    }

  /// Whether a character is a letter from `a` to `z` or from `A` to `Z`.
  static func isASCIILetter(_ character: Character) -> Bool {
    character.isASCII && character.isLetter
  }

  /// The next letter of the alphabet, in the same case; `z` gives `a`.
  static func nextLetter(_ letter: Character) -> Character {
    let (first, last): (Character, Character) = letter.isUppercase ? ("A", "Z") : ("a", "z")
    guard letter != last, let value = letter.asciiValue else { return first }
    return Character(UnicodeScalar(value + 1))
  }
}
