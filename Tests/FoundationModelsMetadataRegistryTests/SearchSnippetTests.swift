import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for the snippet of a hit. They are the tests of the snippet of the
/// session search of FoundationModelsACPAgent, with the length as an argument.
struct SearchSnippetTests {
  /// The length of the snippets.
  static let length = 200

  /// A text with the word `quokka` in its middle, longer than a snippet.
  static let longText =
    Array(repeating: "filler", count: 60).joined(separator: " ") + " The quokka! "
    + Array(repeating: "padding", count: 60).joined(separator: " ")

  /// The snippet of a text.
  static func snippet(_ tokens: Set<String>, _ text: String, length: Int = length) -> SearchSnippet
  {
    SearchSnippet(of: tokens, in: text, maximumLength: length)
  }

  /// The marked texts of a snippet.
  static func marked(_ snippet: SearchSnippet) -> [String] {
    let characters = Array(snippet.text)
    return snippet.ranges.map { String(characters[$0]) }
  }

  @Test
  func aSnippetOfALongTextHasWholeWordsAroundTheMatch() {
    let snippet = Self.snippet(["quokka"], Self.longText)

    #expect(Self.marked(snippet) == ["quokka"])
    #expect(snippet.text.count <= Self.length)
    #expect(
      Set(snippet.text.split(separator: " ")).isSubset(of: Self.longText.split(separator: " ")))
    let source = Array(Self.longText)
    #expect(String(source[snippet.start..<(snippet.start + snippet.text.count)]) == snippet.text)
  }

  @Test(arguments: [
    ("the", "The cat saw the dog.", ["The", "the"]),
    ("user", "Call getUser now.", ["getUser"]),
    ("straße", "Die Straße ist lang.", ["Straße"]),
    ("quokka", "Two quokkas live here.", []),
  ])
  func aWordMatchesWithTheTokensOfTheRanker(token: String, text: String, expected: [String]) {
    #expect(Self.marked(Self.snippet([token], text)) == expected)
  }

  @Test
  func theWindowWithTheMostDifferentWordsWins() {
    let gap = Array(repeating: "filler", count: 20).joined(separator: " ")
    let snippet = Self.snippet(["red", "blue"], "red red red \(gap) red blue", length: 20)

    #expect(Self.marked(snippet) == ["red", "blue"])
  }

  @Test
  func aTextWithNoQueryWordGivesItsStart() {
    let snippet = Self.snippet(["zebra"], "  The quokka lives.", length: 10)

    #expect(snippet.text == "The quokka")
    #expect(snippet.start == 2)
    #expect(snippet.ranges.isEmpty)
  }

  @Test(arguments: [("", 5, ""), ("  ", 5, ""), ("abcdefgh", 5, "abcde"), ("abc", 0, "")])
  func anEdgeLengthOrTextIsSafe(text: String, length: Int, expected: String) {
    #expect(Self.snippet(["abcdefgh"], text, length: length).text == expected)
  }

  @Test
  func aHitHasItsSnippetOnlyWhenTheCallerGivesALength() async throws {
    let searcher = MetadataSearcher(
      items: [QueryItem("a", "The quokka lives.")], mode: .retrieval, onDiagnostic: { _ in })

    let with = try await searcher.search(query: .gmt("quokka"), limit: 1, snippetLength: 10)
    let without = try await searcher.search(query: .gmt("quokka"), limit: 1, snippetLength: nil)

    #expect(with.hits.first?.snippet.map(Self.marked) == ["quokka"])
    #expect(without.hits.first?.snippet == nil)
  }
}
