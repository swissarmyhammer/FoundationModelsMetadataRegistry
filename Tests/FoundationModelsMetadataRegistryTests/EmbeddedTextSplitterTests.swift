import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// The cut of a long text into parts that are in the limit of an embedder.
@Suite struct EmbeddedTextSplitterTests {
  /// The parts of `text`, as texts, with one token for each word.
  private func parts(of text: String, words limit: Int) async throws -> [String] {
    let splitter = EmbeddedTextSplitter(limit: limit) {
      $0.split(whereSeparator: \.isWhitespace).count
    }
    return try await splitter.parts(of: text).map { String(text[$0]) }
  }

  @Test("a text in the limit is one part", arguments: ["", "one", "one two\n\nthree"])
  func shortText(text: String) async throws {
    #expect(try await parts(of: text, words: 3) == [text])
  }

  @Test func aPartEndsAtTheLastParagraphEndInTheLimit() async throws {
    #expect(
      try await parts(of: "a b\n\nc d\n\ne f\ng", words: 4) == ["a b\n\nc d\n\n", "e f\ng"])
  }

  @Test func aLongParagraphEndsAtALine() async throws {
    #expect(try await parts(of: "a b. c\nd e f", words: 4) == ["a b. c\n", "d e f"])
  }

  @Test func aLongLineEndsAtASentence() async throws {
    #expect(
      try await parts(of: "One two. Three four. Five six.", words: 5)
        == ["One two. Three four. ", "Five six."])
  }

  @Test func aLongSentenceEndsAtAWord() async throws {
    #expect(try await parts(of: "a b c d e", words: 2) == ["a b ", "c d ", "e"])
  }

  @Test func aLongWordEndsAtACharacter() async throws {
    let text = "abcdefg"
    let splitter = EmbeddedTextSplitter(limit: 3) { $0.count }
    #expect(try await splitter.parts(of: text).map { String(text[$0]) } == ["abc", "def", "g"])
  }

  @Test func aCharacterOverTheLimitIsAPartOfItsOwn() async throws {
    let text = "éé"
    let splitter = EmbeddedTextSplitter(limit: 1) { $0.utf8.count }
    #expect(try await splitter.parts(of: text).map { String(text[$0]) } == ["é", "é"])
  }

  @Test("the parts follow the limit and hold the whole text", arguments: [1, 2, 7, 40])
  func wholeText(limit: Int) async throws {
    let text = (0..<30).map { "Word\($0) is here. It has\nmore words.\n\n" }.joined()
    let parts = try await parts(of: text, words: limit)
    #expect(parts.joined() == text)
    #expect(parts.allSatisfy { $0.split(whereSeparator: \.isWhitespace).count <= limit })
  }

  @Test func textAtTheEndChangesOnlyTheLastPart() async throws {
    let text = "a b\n\nc d\n\ne"
    let before = try await parts(of: text, words: 2)
    let after = try await parts(of: text + " f", words: 2)
    #expect(before.dropLast() == after.dropLast())
    #expect(after.last == "e f")
  }
}
