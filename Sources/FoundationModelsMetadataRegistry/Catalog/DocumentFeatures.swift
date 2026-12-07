/// The keyword statistics of one catalog entry, as text: the input of
/// `DocumentFeatures`.
///
/// It uses no `Lexicon`, so many entries can be prepared in parallel.
struct PreparedFeatures: Sendable {
  /// The count of each term in the long text. A term that only a short text
  /// has is here with the count 0: a word test finds it, and BM25 does not
  /// count it.
  let termCounts: [String: UInt32]

  /// The count of tokens of the long text.
  let length: Int

  /// The canonical trigram set of each short text. Equal sets are here one
  /// time.
  let shortTrigrams: [Set<String>]

  /// Tokenizes one entry, and makes the trigrams of its short texts.
  ///
  /// - Parameters:
  ///   - shortTexts: the short texts of the entry.
  ///   - longText: the long text of the entry.
  init(shortTexts: [String], longText: String) {
    let longTokens = Tokenizer.tokenize(text: longText)
    var counts: [String: UInt32] = [:]
    for token in longTokens { counts[token, default: 0] += 1 }
    var trigrams: [Set<String>] = []
    for text in shortTexts {
      let tokens = Tokenizer.tokenize(text: text)
      for token in tokens { counts[token, default: 0] += 0 }
      let set = Self.canonicalTrigrams(of: tokens)
      if !set.isEmpty, !trigrams.contains(set) { trigrams.append(set) }
    }
    termCounts = counts
    length = longTokens.count
    shortTrigrams = trigrams
  }

  /// The canonical trigram set of a text, from its tokens: the character
  /// trigrams of the tokens joined with one space, as
  /// `Trigram.canonicalTrigramSet(text:)` computes it.
  ///
  /// - Parameter tokens: the tokens of the text.
  /// - Returns: the set of character trigrams of the joined tokens.
  static func canonicalTrigrams(of tokens: [String]) -> Set<String> {
    Set(Tokenizer.charTrigrams(text: tokens.joined(separator: " ")))
  }
}

/// The keyword statistics of one catalog entry, as interned ids in one
/// contiguous array.
///
/// The layout of `words`:
///
/// | Words | Content |
/// |---|---|
/// | 0 | the count of distinct terms, `t` |
/// | 1 | the count of short texts, `s` |
/// | 2 | the count of tokens of the long text |
/// | 3 ..< 3+t | the term ids, ascending |
/// | 3+t ..< 3+2t | the count of each term in the long text, or 0 |
/// | 3+2t ..< 3+2t+s | the count of trigrams of each short text |
/// | then | the trigram ids of each short text, ascending in each text |
///
/// One array for each entry keeps the allocations few, and the persisted form
/// is the same words.
struct DocumentFeatures: Sendable, Equatable {
  /// The places of the header words in the layout above.
  enum Header {
    static let termCount = 0
    static let shortTextCount = 1
    static let length = 2
  }

  /// The count of header words before the lists.
  static let headerCount = Header.length + 1

  /// The place of the first trigram count: after the term ids and the term
  /// counts, which have the same length.
  ///
  /// - Parameter termCount: the count of distinct terms.
  static func trigramCountsStart(termCount: Int) -> Int {
    headerCount + termCount + termCount
  }

  /// The words of the layout above.
  let words: [UInt32]

  /// Makes features from stored words.
  ///
  /// - Parameter words: words in the layout above.
  /// - Returns: the features, or `nil` when the counts do not agree with the
  ///   count of words.
  init?(words: [UInt32]) {
    guard words.count >= Self.headerCount else { return nil }
    let countsStart = Self.trigramCountsStart(termCount: Int(words[Header.termCount]))
    let trigramStart = countsStart + Int(words[Header.shortTextCount])
    guard trigramStart <= words.count else { return nil }
    let trigramCount = words[countsStart..<trigramStart].reduce(0) { $0 + Int($1) }
    guard trigramStart + trigramCount == words.count else { return nil }
    self.words = words
  }

  /// Interns prepared features into `lexicon`.
  ///
  /// - Parameters:
  ///   - prepared: the features as text.
  ///   - lexicon: the lexicon that gives the ids. New terms and trigrams
  ///     get new ids.
  init(_ prepared: PreparedFeatures, interning lexicon: inout Lexicon) {
    let terms = prepared.termCounts.map { (lexicon.internTerm($0.key), $0.value) }
      .sorted { $0.0 < $1.0 }
    let trigrams = prepared.shortTrigrams.map { set in
      set.map { lexicon.internTrigram($0) }.sorted()
    }
    var words = [UInt32(terms.count), UInt32(trigrams.count), UInt32(prepared.length)]
    words.reserveCapacity(
      Self.trigramCountsStart(termCount: terms.count) + trigrams.reduce(0) { $0 + 1 + $1.count })
    words.append(contentsOf: terms.map(\.0))
    words.append(contentsOf: terms.map(\.1))
    words.append(contentsOf: trigrams.map { UInt32($0.count) })
    words.append(contentsOf: trigrams.joined())
    self.words = words
  }

  /// The count of distinct terms.
  var termCount: Int { Int(words[Header.termCount]) }

  /// The count of tokens of the long text.
  var length: Int { Int(words[Header.length]) }

  /// The ids of the terms.
  var termIDs: ArraySlice<UInt32> {
    words[Self.headerCount..<(Self.headerCount + termCount)]
  }

  /// The trigram ids of all short texts.
  var trigramIDs: ArraySlice<UInt32> {
    words[(Self.trigramCountsStart(termCount: termCount) + Int(words[Header.shortTextCount]))...]
  }

  /// Whether the document has a term.
  ///
  /// - Parameter termID: the id of the term in the lexicon.
  /// - Returns: `true` when a short text or the long text has the term.
  func contains(termID: UInt32) -> Bool {
    let start = Self.headerCount
    return words.withUnsafeBufferPointer {
      RetrievalScorer.find(termID, in: $0, from: start, to: start + termCount) != nil
    }
  }

  /// Calls `body` with the id of each term of the long text.
  ///
  /// - Parameter body: the closure to call.
  func forEachLongTermID(_ body: (UInt32) -> Void) {
    let start = Self.headerCount
    for index in start..<(start + termCount) where words[index + termCount] > 0 {
      body(words[index])
    }
  }
}
