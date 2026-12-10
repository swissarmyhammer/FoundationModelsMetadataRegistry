import Testing

@testable import FoundationModelsMetadataRegistry

/// A short text matches when it has the letters of a query word, and not when a
/// query word has the letters of the short text.
@Suite struct ShortTextDirectionTests {
  struct Skill: SearchableMetadata {
    let id: String
    var license: String?

    func renderBlock() -> String { "Check the style. Run it." }

    var searchMetadata: SearchMetadata {
      SearchMetadata(license.map { ["license": .text($0)] } ?? [:])
    }
  }

  static func found(_ query: String, _ items: [Skill], _ signals: Set<SearchSignal>) async throws
    -> [String]
  {
    let searcher = MetadataSearcher(
      items: items, mode: .retrieval, signals: signals, onDiagnostic: { _ in })
    return try await searcher.search(query: .gmt(query), limit: 10, snippetLength: nil).hits
      .map(\.id)
  }

  @Test(arguments: [[SearchSignal.trigram], [.bm25, .trigram]])
  func aValueInsideALongerQueryWordIsNotFound(signals: [SearchSignal]) async throws {
    let items = [Skill(id: "lint", license: "MIT"), Skill(id: "commit", license: "MIT")]

    #expect(try await Self.found("commit", items, Set(signals)) == ["commit"])
  }

  @Test func anIdInsideALongerQueryWordIsNotFound() async throws {
    #expect(try await Self.found("commit", [Skill(id: "mit")], [.trigram]).isEmpty)
  }

  @Test func theTestOfOneItemDoesNotPassForAValueInsideAWord() throws {
    #expect(try !SearchQuery.gmt("commit").matches(Skill(id: "lint", license: "MIT")))
  }

  /// The word, the start of a longer word, and one wrong letter.
  @Test(arguments: ["commit", "comm", "comit", "commmit"])
  func aValueWithTheQueryWordIsFound(query: String) async throws {
    #expect(try await Self.found(query, [Skill(id: "commit")], [.trigram]) == ["commit"])
  }

  /// A word after the first word of the query finds a value whose two words it
  /// writes together.
  @Test func aLaterQueryWordFindsTwoWordsOfAValueWrittenTogether() async throws {
    #expect(
      try await Self.found("quiz mainbranch", [Skill(id: "main-branch")], [.trigram])
        == ["main-branch"])
  }

  /// A value of fewer than three letters has no trigram.
  @Test func aValueOfTwoLettersIsFoundByItsWholeWord() async throws {
    #expect(
      try await Self.found("go", [Skill(id: "go"), Skill(id: "gopher")], [.trigram]).contains("go"))
    #expect(try await Self.found("golang", [Skill(id: "go")], [.trigram]).isEmpty)
  }
}
