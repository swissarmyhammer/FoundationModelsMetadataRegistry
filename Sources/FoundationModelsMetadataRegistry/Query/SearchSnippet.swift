/// A part of a text around the most words of a query, cut at word ends.
///
/// A word is a run of characters that are not white space. A word matches when
/// one of its tokens is a token of the query, so the snippet marks the words
/// with the rule of the BM25 signal. All offsets count characters.
public struct SearchSnippet: Sendable, Hashable {
  /// What a search gives as the snippet of a match.
  public enum Form: Sendable, Hashable {
    /// The sentence of the long text with the most different words of the query,
    /// then the most words, then the first one. With no word of the query, the
    /// sentence at the part that the embedding found best. The sentence ends are
    /// those of the cut of a long text for the embedder. There is no count.
    case sentence

    /// A part of at most this count of characters around the most words of the
    /// query, cut at word ends.
    case characters(Int)
  }

  /// One word of a text.
  private struct Word {
    /// The characters of the word, with its punctuation.
    let span: Range<Int>

    /// The characters of the word with no punctuation at its two ends, or
    /// `nil` when the word does not match.
    let match: Range<Int>?
  }

  /// The sides of the matched words that share the free characters: before
  /// and after.
  private static let sideCount = 2

  /// The text of the snippet.
  public let text: String

  /// The offset of the snippet in its source text.
  public let start: Int

  /// The matched words, as ranges of `text`.
  public let ranges: [Range<Int>]

  /// Makes the snippet of a text. A text with no word of the query gives the
  /// part at `bestPartStart` and no range.
  ///
  /// - Parameters:
  ///   - queryTokens: the tokens of the query.
  ///   - source: the text.
  ///   - maximumLength: the most characters of the snippet.
  ///   - bestPartStart: the offset of the part that the embedding found best.
  ///     Defaults to the start of the text.
  init(
    of queryTokens: Set<String>, in source: String, maximumLength: Int, bestPartStart: Int = 0,
  ) {
    let characters = Array(source)
    let words = Self.words(of: characters, queryTokens: queryTokens)
    let start: Int
    let end: Int
    if let core = Self.bestWindow(of: words, characters: characters, maximumLength: maximumLength) {
      // The free characters of the snippet are before and after the matched
      // words, one half at each side.
      let before = max(0, maximumLength - core.count) / Self.sideCount
      let wanted = max(0, min(core.lowerBound - before, characters.count - maximumLength))
      start = words.first { $0.span.lowerBound >= wanted }?.span.lowerBound ?? core.lowerBound
      end = max(
        Self.cutEnd(of: words, from: start, maximumLength: maximumLength),
        min(core.upperBound, start + maximumLength))
    } else {
      start =
        (words.first { $0.span.lowerBound >= bestPartStart } ?? words.first)?.span.lowerBound ?? 0
      end = Self.cutEnd(of: words, from: start, maximumLength: maximumLength)
    }
    text = String(characters[start..<end])
    self.start = start
    ranges = words.compactMap(\.match)
      .filter { $0.lowerBound >= start && $0.upperBound <= end }
      .map { ($0.lowerBound - start)..<($0.upperBound - start) }
  }

  /// Makes the snippet of a text: one sentence (see `Form.sentence`).
  ///
  /// - Parameters:
  ///   - queryTokens: the tokens of the query.
  ///   - source: the text.
  ///   - bestPartStart: the offset of the part that the embedding found best.
  init(sentenceOf queryTokens: Set<String>, in source: String, bestPartStart: Int = 0) {
    let characters = Array(source)
    var sentences: [Range<Int>] = []
    var place = (index: source.startIndex, offset: 0)
    func offset(of index: String.Index) -> Int {
      place = (index, place.offset + source.distance(from: place.index, to: index))
      return place.offset
    }
    source.enumerateSubstrings(
      in: source.startIndex..., options: [.bySentences, .substringNotRequired]
    ) { _, range, _, _ in
      let start = offset(of: range.lowerBound)
      var end = offset(of: range.upperBound)
      // The white space after a sentence is not a part of it.
      while end > start, characters[end - 1].isWhitespace { end -= 1 }
      sentences.append(start..<end)
    }
    if sentences.isEmpty { sentences = [0..<characters.count] }
    let matched = Self.words(of: characters, queryTokens: queryTokens).compactMap(\.match)
    func score(_ sentence: Range<Int>) -> (distinct: Int, count: Int) {
      let inside = matched.filter { sentence.contains($0.lowerBound) }
      return (Set(inside.map { String(characters[$0]).lowercased() }).count, inside.count)
    }
    var best = sentences.first { $0.upperBound > bestPartStart } ?? sentences[0]
    var bestScore = (distinct: 0, count: 0)
    for sentence in sentences {
      let value = score(sentence)
      if (value.distinct, value.count) > (bestScore.distinct, bestScore.count) {
        (best, bestScore) = (sentence, value)
      }
    }
    text = String(characters[best])
    start = best.lowerBound
    ranges = matched.filter { best.contains($0.lowerBound) && $0.upperBound <= best.upperBound }
      .map { ($0.lowerBound - best.lowerBound)..<($0.upperBound - best.lowerBound) }
  }

  /// The words of a text, in order.
  private static func words(of characters: [Character], queryTokens: Set<String>) -> [Word] {
    characters.indices.split { characters[$0].isWhitespace }.map { run in
      let span = run.startIndex..<run.endIndex
      let text = String(characters[span])
      guard mayHold(queryTokens, text),
        !queryTokens.isDisjoint(with: Tokenizer.tokenize(text: text)),
        let first = span.first(where: { isWordCharacter(characters[$0]) }),
        let last = span.last(where: { isWordCharacter(characters[$0]) })
      else { return Word(span: span, match: nil) }
      return Word(span: span, match: first..<(last + 1))
    }
  }

  /// Whether a character is a letter or a digit.
  private static func isWordCharacter(_ character: Character) -> Bool {
    character.isLetter || character.isNumber
  }

  /// Whether a word can have a token of the query, with no tokenize. Each
  /// token of an ASCII word is a part of the word in lower case. Another word
  /// can change its length in lower case, so it always gets the tokenize.
  private static func mayHold(_ queryTokens: Set<String>, _ word: String) -> Bool {
    guard !queryTokens.isEmpty else { return false }
    guard word.utf8.allSatisfy(Unicode.ASCII.isASCII) else { return true }
    let lowercased = word.lowercased()
    return queryTokens.contains { lowercased.contains($0) }
  }

  /// The characters from the first to the last matched word of the best
  /// window: the most different matched words, then the most matched words,
  /// then the first window.
  ///
  /// - Returns: the characters, or `nil` when no word matches.
  private static func bestWindow(of words: [Word], characters: [Character], maximumLength: Int)
    -> Range<Int>?
  {
    let matched = words.filter { $0.match != nil }
    var best: (window: Range<Int>, distinct: Int, count: Int)?
    for (place, first) in matched.enumerated() {
      let limit = first.span.lowerBound + maximumLength
      let inside = matched[place...].prefix { $0.span.upperBound <= limit }
      let texts = Set(
        inside.compactMap { $0.match.map { String(characters[$0]).lowercased() } })
      if best.map({ (texts.count, inside.count) > ($0.distinct, $0.count) }) ?? true {
        let last = inside.last ?? first
        best = (first.span.lowerBound..<last.span.upperBound, texts.count, inside.count)
      }
    }
    return best?.window
  }

  /// The end of a snippet: the end of the last word that fits. A first word
  /// that does not fit is cut.
  private static func cutEnd(of words: [Word], from start: Int, maximumLength: Int) -> Int {
    let limit = start + max(0, maximumLength)
    let following = words.drop { $0.span.lowerBound < start }
    let fitting = following.prefix { $0.span.upperBound <= limit }
    return fitting.last?.span.upperBound ?? min(following.first?.span.upperBound ?? start, limit)
  }
}
