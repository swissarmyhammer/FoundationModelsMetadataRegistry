/// When a short text is found by a query, and its value in the trigram list.
///
/// A short text is found when, for one word of the query, a word of the text (or
/// two words of the text with no space between them):
///
/// - is the query word, or
/// - contains the query word: the query word is also its start, or
/// - is one edit from the query word: one letter that is absent, added or wrong,
///   or two letters that change places. A word of the text that is inside the
///   query word is not found, so the value `MIT` is not found by `commit`.
///
/// For the second and the third rule, the two words must share a trigram. The
/// source of the one edit is Damerau, "A technique for computer detection and
/// correction of spelling errors", CACM 7(3), 1964: the method assumes that a
/// misspelled word has at most one such error.
///
/// The value of a found text is the Dice coefficient of the trigrams of the query
/// and of the text, as before. A text of fewer than three letters has no
/// trigram: it is found only by an equal word, and its value is the Dice
/// coefficient of the words.
struct ShortTextMatch: Sendable {
  /// The distinct words of the query, with their trigrams.
  private let words: [(word: String, trigrams: Set<String>)]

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
    words = Tokenizer.tokenize(text: query).filter { seen.insert($0).inserted }.map {
      ($0, Set(Tokenizer.charTrigrams(text: $0)))
    }
    queryTrigrams = Trigram.canonicalTrigramSet(text: query)
    wordHashes = Self.hashes(of: words.map(\.word))
  }

  /// Whether this query can find a short text, from the stored hashes of the
  /// text. `false` means that `score(of:)` of the text is 0. `true` means only
  /// that `score(of:)` must decide.
  ///
  /// The query finds a text only when a word of the query is a candidate word of
  /// the text, or when the two share a trigram (see `isFound`). Each of the two
  /// puts one equal hash in `wordHashes` and in `text.values`. Two different
  /// texts can have the same hash, so an equal hash proves nothing.
  ///
  /// - Parameter text: the hashes of the short text.
  /// - Returns: whether `score(of:)` can be more than 0.
  func mayFind(_ text: ShortTextHashes) -> Bool {
    text.values.contains(where: wordHashes.contains)
  }

  /// The value of a short text, or 0 when it is not found.
  ///
  /// - Parameter text: the short text.
  /// - Returns: the value, from 0 to 1.
  func score(of text: String) -> Double {
    let tokens = Tokenizer.tokenize(text: text)
    guard isFound(tokens) else { return 0 }
    let dice = Trigram.dice(
      querySet: queryTrigrams, targetSet: PreparedFeatures.canonicalTrigrams(of: tokens))
    guard dice == 0 else { return dice }
    let (query, target) = (Set(words.map(\.word)), Set(tokens))
    return 2 * Double(query.intersection(target).count) / Double(query.count + target.count)
  }

  /// Whether the words of a short text find the text (see `ShortTextMatch`).
  ///
  /// The trigrams of each candidate are made one time, not one time for each
  /// word of the query: each hit of a search tests its id here
  /// (`SearchHit.matchedKeys`), and that cost grew with the count of query
  /// words (card 01M9FZAGF4NW01C7KKCQ9MPT0D).
  private func isFound(_ tokens: [String]) -> Bool {
    let candidates = Self.candidates(of: tokens).map {
      (text: $0, trigrams: Tokenizer.charTrigrams(text: $0))
    }
    return words.contains { word, trigrams in
      candidates.contains { candidate, candidateTrigrams in
        if candidate == word { return true }
        guard !trigrams.isDisjoint(with: candidateTrigrams) else { return false }
        return candidate.contains(word)
          || !word.contains(candidate) && Self.isOneEdit(word, candidate)
      }
    }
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

  /// The words that `isFound` compares with a word of the query: each token of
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
