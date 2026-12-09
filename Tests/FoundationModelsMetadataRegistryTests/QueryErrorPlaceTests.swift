import Foundation
import FoundationModelsExtras
import GraphQL
import Testing

@testable import FoundationModelsMetadataRegistry

/// `INVALID_QUERY` gives the place of a problem in the message and as `start`
/// and `end` in `extensionFields`: one contract for each noun.
@Suite struct QueryErrorPlaceTests {
  @Test func aWrongDateGivesItsPlace() throws {
    let error = try SearchQueryTests.error(of: "push after:soon")

    #expect(error.message.hasSuffix(" The place in the query is 5..15."))
    #expect(error.extensionFields == ["start": .number(5), "end": .number(15)])
  }

  @Test(arguments: ["a ) b", "( ) a", "after: a", "a || && b", "after:2026-02-01..2026-01-01"])
  func eachProblemWithAPlaceGivesIt(text: String) throws {
    let error = try SearchQueryTests.error(of: text)
    let start = try #require(error.extensionFields["start"])
    let end = try #require(error.extensionFields["end"])

    #expect(start == .number(Number(error.position.lowerBound)))
    #expect(end == .number(Number(error.position.upperBound)))
    #expect(
      error.message
        == (error.errorDescription ?? "")
        + " The place in the query is \(error.position.lowerBound)..\(error.position.upperBound).")
  }

  /// The part of the query is a JSON string, so a line break or a quote in it
  /// does not start a line of an answer (the line rule of the `sessions` tool of
  /// FoundationModelsMultitool).
  @Test(arguments: ["after:\"2026\n-13\"", "after:\"a \\\" b\""])
  func theMessageIsOneLineWithTheTermAsAJSONString(text: String) throws {
    let error = try SearchQueryTests.error(of: text)
    let message = try #require(error.errorDescription)

    #expect(!message.contains("\n"), "message: \(message)")
    #expect(message.contains(SearchQueryError.quoted(error.term)), "message: \(message)")
  }

  @Test func aTermIsQuotedAsAJSONString() {
    #expect(SearchQueryError.quoted("a\nb") == #""a\nb""#)
    #expect(SearchQueryError.quoted(#"say "hi""#) == #""say \"hi\"""#)
    #expect(SearchQueryError.quoted("a/b") == #""a/b""#)
  }

  @Test func anEmptyQueryHasNoPlace() throws {
    let error = try SearchQueryTests.error(of: "   ")

    #expect(error.extensionFields.isEmpty)
    #expect(error.message == error.errorDescription)
  }

  @Test func theTrashRefusalHasNoPlace() {
    let error = SearchQueryError(
      problem: .trashIsAList(corrective: Trash.searchCorrective(nouns: "notes")),
      term: "is:trashed", position: 0..<0)

    #expect(error.extensionFields.isEmpty)
    #expect(error.message == Trash.searchCorrective(nouns: "notes"))
  }
}
