import Foundation

/// Cuts a text into parts that are in the token limit of an embedder.
///
/// The parts follow each other and hold the whole text: no part of the text
/// is lost and none is in two parts. A part ends at the last paragraph end
/// that is in the limit. When no paragraph end is in the limit, it ends at a
/// line end, then at a sentence end, then at a word end, then at a character.
///
/// There is no size constant. The embedder gives the limit and the count.
struct EmbeddedTextSplitter {
  /// The kinds of place where a part can end, the best one first.
  enum Boundary: CaseIterable {
    case paragraph
    case line
    case sentence
    case word
    case character
  }

  /// The most tokens that one part can have.
  let limit: Int

  /// Gives the count of tokens of a text, as the embedder counts them.
  let tokenCount: (String) async throws -> Int

  /// Cuts `text` into parts.
  ///
  /// One character with more tokens than the limit is a part of its own,
  /// because a text cannot be cut in a character.
  ///
  /// - Parameter text: the text to cut.
  /// - Returns: the ranges of the parts, in the order of the text. A text in
  ///   the limit, also an empty one, gives one range.
  /// - Throws: the error of `tokenCount`.
  func parts(of text: String) async throws -> [Range<String.Index>] {
    let whole = text.startIndex..<text.endIndex
    guard try await tokenCount(text) > limit else { return [whole] }
    var ends: [Boundary: [String.Index]] = [:]
    var parts: [Range<String.Index>] = []
    var start = text.startIndex
    while start < text.endIndex {
      var end: String.Index?
      for boundary in Boundary.allCases where end == nil {
        let all = ends[boundary] ?? Self.ends(of: boundary, in: text)
        ends[boundary] = all
        end = try await lastFittingEnd(in: all, from: start, of: text)
      }
      let partEnd = end ?? text.index(after: start)
      parts.append(start..<partEnd)
      start = partEnd
    }
    return parts
  }

  /// The last end for which the text from `start` is in the limit.
  ///
  /// The search doubles its step until a text is too long, and then starts
  /// again with a small step from the last end that is in the limit. Thus it
  /// counts texts of about the size of one part, not the rest of a long text.
  ///
  /// - Parameters:
  ///   - ends: the possible ends in `text`, ascending.
  ///   - start: the start of the part.
  ///   - text: the text to cut.
  /// - Returns: the end, or `nil` when the first possible end is too far.
  private func lastFittingEnd(
    in ends: [String.Index], from start: String.Index, of text: String,
  ) async throws -> String.Index? {
    let first = Self.firstPosition(after: start, in: ends)
    var fitting = first - 1
    var tooFar = ends.count
    var step = 1
    while fitting + 1 < tooFar {
      let doubled = fitting + step
      let position = doubled < tooFar ? doubled : (fitting + tooFar) / 2
      let probe = max(position, fitting + 1)
      if try await tokenCount(String(text[start..<ends[probe]])) <= limit {
        fitting = probe
        step *= 2
      } else {
        tooFar = probe
        step = 1
      }
    }
    return fitting >= first ? ends[fitting] : nil
  }

  /// The position of the first end after `start`.
  private static func firstPosition(after start: String.Index, in ends: [String.Index]) -> Int {
    var low = 0
    var high = ends.count
    while low < high {
      let middle = (low + high) / 2
      if ends[middle] <= start { low = middle + 1 } else { high = middle }
    }
    return low
  }

  /// The ends of one kind in `text`, ascending. The end of the text is always
  /// the last one. White space after an end is before the cut, so a part does
  /// not start with it.
  private static func ends(of boundary: Boundary, in text: String) -> [String.Index] {
    var ends: [String.Index] = []
    switch boundary {
    case .paragraph: ends = whitespaceEnds(in: text) { $0.count(where: \.isNewline) > 1 }
    case .line: ends = whitespaceEnds(in: text) { $0.contains(where: \.isNewline) }
    case .sentence:
      text.enumerateSubstrings(
        in: text.startIndex..., options: [.bySentences, .substringNotRequired],
      ) { _, _, enclosing, _ in ends.append(enclosing.upperBound) }
    case .word: ends = whitespaceEnds(in: text) { _ in true }
    case .character: ends = text.indices.dropFirst().map { $0 }
    }
    if ends.last != text.endIndex { ends.append(text.endIndex) }
    return ends
  }

  /// The end of each run of white space that `isBoundary` accepts.
  private static func whitespaceEnds(
    in text: String, where isBoundary: (Substring) -> Bool,
  ) -> [String.Index] {
    var ends: [String.Index] = []
    var position = text.startIndex
    while let start = text[position...].firstIndex(where: \.isWhitespace) {
      let end = text[start...].firstIndex { !$0.isWhitespace } ?? text.endIndex
      if isBoundary(text[start..<end]) { ends.append(end) }
      position = end
    }
    return ends
  }
}
