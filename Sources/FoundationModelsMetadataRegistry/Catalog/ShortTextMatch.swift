/// When a short text is found by a query, and its value in the trigram list.
///
/// A short text is found when one of its words matches one word of the query.
/// Two words of the text with no space between them also count as one word. A
/// text word matches a query word when the text word:
///
/// - is the query word;
/// - is the S-stem of the query word (`SStem`);
/// - contains the query word, at its start or at another place; or
/// - is one edit from the query word.
///
/// One edit is one letter that is absent, added or wrong, or two letters that
/// change places. A text word that is inside the query word is not found. Thus
/// the value `MIT` is not found by `commit`.
///
/// For the second, the third and the fourth rule, the two words must share a
/// trigram.
///
/// The source of the stem is the S stemmer of Harman. It makes the plural and the
/// singular one index term. Thus `pastas` finds `cookBoilPasta`, and `commits`
/// finds `gitCommit`. The stem is inside the query word only by the plural
/// ending. Thus the rule "inside the query word" does not stop it. `commits`
/// still does not find `MIT`.
///
/// A stem that shares no trigram with its query word is not found. A stem of
/// fewer than three letters has no trigram. Thus `ios` does not find `IO` or
/// `fileIO`, and `its` does not find `it`. Also, `fly` shares no trigram with
/// `flies`.
///
/// Limits: the S-stem is not always the singular of a plural. These are errors
/// of the S stemmer itself (Harman). This rule keeps them and adds no list of
/// words.
///
/// - The rules read only the ending of a word. Thus they also remove the "s" of a
///   word that is not a plural: `news` finds `createNew`, and `lens` finds
///   `strLen`.
/// - Rule 2 keeps the "e" of "es". Thus the stem of `boxes` is `boxe`, and the
///   stem of `branches` is `branche`. `boxes` does not find `box`, and `branches`
///   does not find `branch`.
///
/// The source of the one edit is Damerau, "A technique for computer detection
/// and correction of spelling errors", CACM 7(3), 1964. The method assumes that
/// a misspelled word has at most one such error.
///
/// A text that a rule other than the stem finds is a better find than a text that
/// only the stem finds (`Find`), at each Dice value. Thus a stem find adds an item
/// to the trigram list, but after each item that the other rules find. The order
/// of the items that the other rules find is the order before the stem rule. The
/// source of this order is a measurement (card 01M9EANVKNS5TMAX3QH43PW642,
/// `MixedCatalogBenchmark --places`): with the stem as an equal find, "files" finds
/// the id word `file` of `fsCopyFile`, and its higher Dice value put it before
/// `fsListDirectory` for the query "list files". There is no weight.
///
/// The value of a found text is the Dice coefficient of the trigrams of the query
/// and of the text. A text with the stem as one word shares a trigram with the
/// query, so it has this value. A text of fewer than three letters has no
/// trigram: only an equal word finds it. When the query and the text share no
/// trigram, the value is the Dice coefficient of the words. The shared words are
/// the words that are in the two sets of words. Thus each word of the text counts
/// one time, and the value is from 0 to 1.
struct ShortTextMatch: Sendable {
  /// How the words of the query find a short text. A later case is a better find.
  enum Find: Comparable, Sendable {
    /// No word of the query finds the text.
    case none

    /// Only the S-stem of a query word finds the text.
    case stem

    /// A rule other than the stem finds the text: a text word is the query word,
    /// contains it, or is one edit from it.
    case word
  }

  /// The value of a short text in the trigram list: the find, then the Dice value.
  /// A better find is a better value at each Dice value.
  struct Value: Comparable, Sendable {
    /// How the query finds the text.
    let find: Find

    /// The Dice value of the text, from 0 to 1; 0 when the text is not found.
    let dice: Double

    static func < (lhs: Value, rhs: Value) -> Bool {
      (lhs.find, lhs.dice) < (rhs.find, rhs.dice)
    }
  }

  /// The distinct words of the query, with the S-stem that finds a text word (or
  /// `nil`, see `findingStem(of:trigrams:)`) and the trigrams.
  private let words: [(word: String, stem: String?, trigrams: Set<String>)]

  /// The canonical trigram set of the query.
  let queryTrigrams: Set<String>

  /// The hash of each word of the query and of each trigram of a word, for
  /// `mayFind(_:)`.
  private let wordHashes: Set<Int>

  /// The words of the query of fewer than three letters: only an equal word finds
  /// them.
  var wordsWithNoTrigram: [String] {
    words.filter { $0.trigrams.isEmpty }.map(\.word)
  }

  /// Makes the match of a query.
  ///
  /// - Parameter query: the ranking text of the query.
  init(query: String) {
    var seen: Set<String> = []
    words = Tokenizer.tokenize(text: query).filter { seen.insert($0).inserted }.map { word in
      let trigrams = Set(Tokenizer.charTrigrams(text: word))
      return (word, Self.findingStem(of: word, trigrams: trigrams), trigrams)
    }
    queryTrigrams = Trigram.canonicalTrigramSet(text: query)
    wordHashes = Self.hashes(of: words.map(\.word))
  }

  /// Whether this query can find a short text, from the stored hashes of the
  /// text. `false` means that `score(of:)` of the text is 0. `true` means only
  /// that `score(of:)` must decide.
  ///
  /// The query finds a text only when a word of the query is a candidate word of
  /// the text, or when the two share a trigram (see `find(_:)`). Each of the two
  /// puts one equal hash in `wordHashes` and in `text.values`. A stem find needs no
  /// hash of its own: the candidate word is the stem, and the stem shares a
  /// trigram with its query word (`findingStem(of:trigrams:)`), so the hash of that
  /// trigram is in the two sets. Two different texts can have the same hash, so an
  /// equal hash proves nothing.
  ///
  /// - Parameter text: the hashes of the short text.
  /// - Returns: whether `score(of:)` can be more than 0.
  func mayFind(_ text: ShortTextHashes) -> Bool {
    text.values.contains(where: wordHashes.contains)
  }

  /// The Dice value of a short text, or 0 when it is not found.
  ///
  /// - Parameter text: the short text.
  /// - Returns: the value, from 0 to 1.
  func score(of text: String) -> Double {
    value(of: text).dice
  }

  /// The value of a short text in the trigram list: how the query finds it, and
  /// its Dice value.
  ///
  /// - Parameter text: the short text.
  /// - Returns: the value; its find is `.none` and its Dice value is 0 when the text
  ///   is not found.
  func value(of text: String) -> Value {
    let tokens = Tokenizer.tokenize(text: text)
    let find = self.find(tokens)
    guard find != .none else { return Value(find: .none, dice: 0) }
    let dice = Trigram.dice(
      querySet: queryTrigrams, targetSet: PreparedFeatures.canonicalTrigrams(of: tokens))
    guard dice == 0 else { return Value(find: find, dice: dice) }
    let (query, target) = (Set(words.map(\.word)), Set(tokens))
    return Value(
      find: find,
      dice: 2 * Double(query.intersection(target).count) / Double(query.count + target.count))
  }

  /// The S-stem of a query word, when it can find a text word: the stem shares a
  /// trigram with the word.
  ///
  /// - Parameters:
  ///   - word: a word of the query.
  ///   - trigrams: the trigrams of the word.
  /// - Returns: the stem, or `nil` when it shares no trigram with the word.
  private static func findingStem(of word: String, trigrams: Set<String>) -> String? {
    let stem = SStem.stem(word)
    return trigrams.isDisjoint(with: Tokenizer.charTrigrams(text: stem)) ? nil : stem
  }

  /// How the words of a short text find the text (see `ShortTextMatch`).
  ///
  /// The trigrams of each candidate are made one time, not one time for each
  /// word of the query: each hit of a search tests its id here
  /// (`SearchHit.matchedKeys`), and that cost grew with the count of query
  /// words (card 01M9FZAGF4NW01C7KKCQ9MPT0D).
  private func find(_ tokens: [String]) -> Find {
    let candidates = Self.candidates(of: tokens).map {
      (text: $0, trigrams: Tokenizer.charTrigrams(text: $0))
    }
    let findsByWord = words.contains { word, _, trigrams in
      candidates.contains { candidate, candidateTrigrams in
        if candidate == word { return true }
        guard !trigrams.isDisjoint(with: candidateTrigrams) else { return false }
        return candidate.contains(word)
          || !word.contains(candidate) && Self.isOneEdit(word, candidate)
      }
    }
    if findsByWord { return .word }
    let findsByStem = words.contains { _, stem, _ in
      candidates.contains { candidate, _ in candidate == stem }
    }
    return findsByStem ? .stem : .none
  }

  /// The hash of each word and of each trigram of a word: the one rule of the
  /// hashes of `mayFind(_:)`, for the words of the query and for the candidate
  /// words of a short text (`ShortTextHashes`). `mayFind(_:)` is exact only
  /// because the two sides use this one rule.
  ///
  /// - Parameter words: the words.
  /// - Returns: the hashes.
  static func hashes(of words: [String]) -> Set<Int> {
    Set(words.flatMap { [$0] + Tokenizer.charTrigrams(text: $0) }.map(\.hashValue))
  }

  /// The words that `find(_:)` compares with a word of the query: each token of
  /// the text, and each two neighbor tokens written together.
  ///
  /// - Parameter tokens: the tokens of the short text.
  /// - Returns: the candidate words.
  static func candidates(of tokens: [String]) -> [String] {
    tokens + zip(tokens, tokens.dropFirst()).map { $0 + $1 }
  }

  /// Whether one edit makes one word from the other: one letter that is absent,
  /// added or wrong, or two neighbor letters that change places.
  static func isOneEdit(_ first: String, _ second: String) -> Bool {
    let (a, b) = (Array(first), Array(second))
    guard abs(a.count - b.count) <= 1 else { return false }
    let start = zip(a, b).prefix { $0 == $1 }.count
    let (x, y) = (a[start...], b[start...])
    if x.count != y.count {
      return x.count > y.count ? x.dropFirst().elementsEqual(y) : y.dropFirst().elementsEqual(x)
    }
    if x.dropFirst().elementsEqual(y.dropFirst()) { return true }
    return x.count >= 2 && x.prefix(2).reversed().elementsEqual(y.prefix(2))
      && x.dropFirst(2).elementsEqual(y.dropFirst(2))
  }
}

/// The hashes of one short text that `ShortTextMatch.mayFind(_:)` reads: the hash
/// of each candidate word of the text and of each trigram of a candidate.
///
/// The index makes them one time for the id of each item
/// (`MetadataIndex.Entry.idHashes`), so the matched keys of a hit do not
/// tokenize the id again for each search (card 01M9FZAGF4NW01C7KKCQ9MPT0D). A
/// hash of Swift is the same only in one process, so the hashes are never
/// stored in a file: the index makes them again at each start.
struct ShortTextHashes: Sendable {
  /// The hashes, each one time.
  let values: [Int]

  /// Makes the hashes of a short text.
  ///
  /// - Parameter text: the short text.
  init(text: String) {
    values = Array(
      ShortTextMatch.hashes(of: ShortTextMatch.candidates(of: Tokenizer.tokenize(text: text))))
  }
}
