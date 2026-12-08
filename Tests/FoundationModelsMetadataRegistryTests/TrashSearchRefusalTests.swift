import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// The Trash is a list, not a search (decision of the user, 2026-12-07). A
/// searcher made with a plural refuses a search that asks for the Trash; a
/// searcher with no plural reports it in `namesTrash`. A list filter is never
/// refused.
@Suite struct TrashSearchRefusalTests {
  static let items = [
    QueryItem("live", "note live", references: [MetadataReference(noun: "folder", id: "f")]),
    QueryItem(
      "binned", "note binned", [SearchMetadata.Key.trashed: true],
      references: [MetadataReference(noun: "folder", id: "f")]),
  ]

  static func searcher(nouns: String?) -> MetadataSearcher<QueryItem> {
    MetadataSearcher(items: items, mode: .retrieval, nouns: nouns)
  }

  /// The corrective of the refusal, or `nil` when the search is not refused.
  static func refusal(_ query: String, filter: String? = nil, grouped: Bool = false) async throws
    -> String?
  {
    let searcher = searcher(nouns: "notes")
    do {
      if grouped {
        _ = try await searcher.searchGroups(
          query: .gmt(query), filter: try filter.map(SearchQuery.gmt), limit: 10, hitsPerGroup: 5,
          snippet: nil)
      } else {
        _ = try await searcher.search(
          query: .gmt(query), filter: try filter.map(SearchQuery.gmt), limit: 10, snippet: nil)
      }
      return nil
    } catch let error as SearchQueryError {
      guard case .trashIsAList(let corrective) = error.problem else { throw error }
      return corrective
    }
  }

  static let corrective = "The Trash is a list: use list notes with is:trashed."

  @Test(arguments: [
    "is:trashed", "note is:trashed", "note || is:trashed", "trashed:true", "-not:trashed",
    "!not:trashed",
  ])
  func aSearchThatAsksForTheTrashIsRefused(query: String) async throws {
    #expect(try SearchQuery.gmt(query).asksForTrash)
    #expect(try await Self.refusal(query) == Self.corrective)
    #expect(try await Self.refusal(query, grouped: true) == Self.corrective)
  }

  @Test func aFilterThatAsksForTheTrashIsRefused() async throws {
    #expect(try await Self.refusal("note", filter: "is:trashed") == Self.corrective)
    #expect(try await Self.refusal("note", filter: "trashed:true", grouped: true) == Self.corrective)
  }

  @Test(arguments: ["note", "not:trashed", "note not:trashed"])
  func notTrashedIsTheDefaultAndIsNotRefused(query: String) async throws {
    #expect(try !SearchQuery.gmt(query).asksForTrash)
    #expect(try await Self.refusal(query) == nil)
    #expect(try await Self.searcher(nouns: "notes").ids(query) == ["live"])
  }

  @Test func theErrorHasTheCorrectiveAndTheTerm() async throws {
    do {
      _ = try await Self.searcher(nouns: "notes").search(
        query: .gmt("note is:trashed"), limit: 10, snippet: nil)
      Issue.record("no error")
    } catch let error as SearchQueryError {
      #expect(error.term == "is:trashed")
      #expect(error.localizedDescription == Self.corrective)
    }
  }

  @Test func aSearcherWithNoPluralReportsTheTrash() async throws {
    let searcher = Self.searcher(nouns: nil)

    let page = try await searcher.search(query: .gmt("is:trashed"), limit: 10, snippet: nil)
    #expect(page.namesTrash)
    #expect(page.hits.map(\.id) == ["binned"])
    let groups = try await searcher.searchGroups(
      query: .gmt("note"), filter: .gmt("is:trashed"), limit: 10, hitsPerGroup: 5, snippet: nil)
    #expect(groups.namesTrash)
    let plain = try await searcher.search(query: .gmt("note not:trashed"), limit: 10, snippet: nil)
    #expect(!plain.namesTrash)
  }

  @Test func aListFilterIsNeverRefused() throws {
    let query = try SearchQuery.gmt("is:trashed")

    #expect(query.matches(Self.items[1], defaultQuery: nil))
    #expect(!query.matches(Self.items[0], defaultQuery: nil))
  }
}
