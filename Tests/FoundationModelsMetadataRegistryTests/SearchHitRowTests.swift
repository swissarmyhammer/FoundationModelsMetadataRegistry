import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// `SearchHit.row(noun:)` gives the one row of the unified search.
struct SearchHitRowTests {
  static let items = [
    QueryItem("plan", "the steps to ship the release", ["name": "Deploy plan"]),
    QueryItem("notes", "\n   \n  First line of notes  \nSecond line"),
    QueryItem("blank", "   "),
  ]

  /// The row of the item with an id, for a query.
  static func row(
    _ query: String, id: String, snippet: SearchSnippet.Form? = nil,
  ) async throws -> SearchRow {
    let page = try await QuerySearchTests.searcher(items: items).search(
      query: .gmt(query), limit: QuerySearchTests.limit, snippet: snippet)
    return try #require(page.hits.first { $0.id == id }).row(noun: "notes")
  }

  @Test func theRowHasTheIdTheNounTheNameAndTheMatchedKeys() async throws {
    let row = try await Self.row("deploy", id: "plan")

    #expect(row.id == ToolkitID("plan"))
    #expect(row.noun == "notes")
    #expect(row.title == "Deploy plan")
    #expect(row.matchedKeys == ["name"])
    #expect(row.snippet == nil)
  }

  @Test func theSnippetIsTheTextOfTheSnippet() async throws {
    let row = try await Self.row("release", id: "plan", snippet: .sentence)

    #expect(row.snippet?.contains("release") == true)
  }

  @Test func withNoNameTheTitleIsTheFirstLineThatIsNotBlank() async throws {
    #expect(try await Self.row("^notes", id: "notes").title == "First line of notes")
  }

  @Test func withNoNameAndNoTextTheTitleIsTheID() async throws {
    #expect(try await Self.row("^blank", id: "blank").title == "blank")
  }
}
