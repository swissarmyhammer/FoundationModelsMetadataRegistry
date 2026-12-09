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

  /// The words of an id after the first one (the domain).
  ///
  /// - Parameter id: the id.
  /// - Returns: the words, in the order of the id.
  static func idWords(of id: String) -> [String] {
    Array(Tokenizer.tokenize(text: id).dropFirst())
  }

  /// Whether set A makes a plural of a word: the word has at least
  /// `trigramLength` letters, and `plural(of:)` gives a plural.
  ///
  /// - Parameter word: the word, in lowercase.
  /// - Returns: the plural, or `nil` when set A skips the word.
  static func setAPlural(of word: String) -> String? {
    word.count >= trigramLength ? plural(of: word) : nil
  }

  /// Set A, the plural of each id word. For each item, each word of
  /// `idWords(of:)` with a plural of `setAPlural(of:)` gives the query of its
  /// plural. The targets are the items whose id words have the word or the plural:
  /// "tracks" finds `healthTrackSleep` ("track") and `musicMixTracks` ("tracks").
  /// Each query is here one time.
  public static let pluralIntents: [LabeledIntent] = {
    var seen: Set<String> = []
    var intents: [LabeledIntent] = []
    for item in BenchmarkCatalog.items {
      for word in idWords(of: item.id) {
        guard let query = setAPlural(of: word), seen.insert(query).inserted else { continue }
        let targets = BenchmarkCatalog.items.filter {
          let words = idWords(of: $0.id)
          return words.contains(word) || words.contains(query)
        }
        intents.append(
          LabeledIntent(text: query, relevantIDs: Set(targets.map(\.id)), kind: .lexical))
      }
    }
    return intents
  }()

  /// One id word that set A skips, and the cause.
  public struct SkippedWord: Sendable, Equatable {
    /// The id word.
    public let word: String

    /// Why set A has no query for it.
    public let reason: String
  }

  /// The cause of a skip for a word of fewer than `trigramLength` letters.
  public static let tooShortReason =
    "fewer than \(trigramLength) letters: the word has no trigram, so only an equal word finds it (ShortTextMatch)"

  /// The cause of a skip for a word that ends in `s`.
  public static let endsInSReason =
    "ends in s: the regular rule gives no plural (it can be a plural already)"

  /// The id words (`idWords(of:)`) that set A skips, each one time, in the order of
  /// the catalog.
  public static let pluralSkippedWords: [SkippedWord] = {
    var seen: Set<String> = []
    return BenchmarkCatalog.items.flatMap { idWords(of: $0.id) }.compactMap { word in
      guard setAPlural(of: word) == nil, seen.insert(word).inserted else { return nil }
      return SkippedWord(
        word: word, reason: word.count < trigramLength ? tooShortReason : endsInSReason)
    }
  }()

  /// Set A, the second part: each lexical intent with its first word that is an id
  /// word of its target (`idWords(of:)`, with a plural of `setAPlural(of:)`) in the
  /// plural. Punctuation next to the word stays: "(branch)," becomes "(branches),". The
  /// targets stay. An intent with no such word is
  /// not here.
  public static let pluralLexicalIntents: [LabeledIntent] = sourceIntents.filter {
    $0.kind == .lexical
  }.compactMap(pluralOfFirstIDWord(in:))

  /// The intent with its first word that is an id word of a target in the plural
  /// (the rule of `pluralLexicalIntents`).
  ///
  /// - Parameter intent: the intent.
  /// - Returns: the new intent with the same targets, or `nil` when no word of the
  ///   intent is such an id word.
  static func pluralOfFirstIDWord(in intent: LabeledIntent) -> LabeledIntent? {
    let targetWords = Set(intent.relevantIDs.flatMap(idWords(of:)))
    var pieces = intent.text.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
    for (index, piece) in pieces.enumerated() {
      let parts = letterCore(of: piece)
      let word = parts.core.lowercased()
      guard targetWords.contains(word), let plural = setAPlural(of: word) else { continue }
      pieces[index] = parts.before + plural + parts.after
      return LabeledIntent(
        text: pieces.joined(separator: " "), relevantIDs: intent.relevantIDs, kind: intent.kind)
    }
    return nil
  }

  /// A piece of text in three parts: the characters before its first letter, the
  /// letters and the characters between them, and the characters after its last
  /// letter. "(branch)," gives "(", "branch" and "),".
  ///
  /// - Parameter piece: the piece, with no space.
  /// - Returns: the three parts. A piece with no letter is all in `before`.
  static func letterCore(of piece: String) -> (before: String, core: String, after: String) {
    guard let first = piece.firstIndex(where: \.isLetter),
      let last = piece.lastIndex(where: \.isLetter)
    else { return (piece, "", "") }
    return (
      String(piece[..<first]), String(piece[first...last]),
      String(piece[piece.index(after: last)...])
    )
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

    /// The items that are not targets and that have the cut last word as a whole
    /// word of their id (`Tokenizer.tokenize(text:)`): the cut makes a word of
    /// another item. "music mix track" finds `healthTrackSleep` ("track").
    public let otherItemsWithCutWord: [String]
  }

  /// The items that are not in `targets` and that have the last word of `text` as
  /// a whole word of their id.
  ///
  /// - Parameters:
  ///   - text: the cut text.
  ///   - targets: the targets of the query.
  /// - Returns: the ids, in the order of the catalog.
  static func otherItems(withLastWordOf text: String, targets: Set<String>) -> [String] {
    guard let word = Tokenizer.tokenize(text: text).last else { return [] }
    return BenchmarkCatalog.items.map(\.id).filter {
      !targets.contains($0) && Tokenizer.tokenize(text: $0).contains(word)
    }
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
          intent: LabeledIntent(text: $0.text, relevantIDs: intent.relevantIDs, kind: intent.kind),
          otherItemsWithCutWord: otherItems(withLastWordOf: $0.text, targets: intent.relevantIDs))
      }
    }
    + BenchmarkCatalog.items.flatMap { item in
      partials(of: name(of: item.id)).map {
        PartialQuery(
          source: "name", lettersCut: $0.lettersCut,
          intent: LabeledIntent(text: $0.text, relevantIDs: [item.id], kind: .lexical),
          otherItemsWithCutWord: otherItems(withLastWordOf: $0.text, targets: [item.id]))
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
