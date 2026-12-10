import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// Each catalog hides an item in the Trash by default (decision of the user,
/// 2026-12-07). A query that names `trashed` turns the default off, and a
/// change feed (`matches(_:)`) sees each item.
@Suite struct TrashDefaultTests {
  static let items = [
    QueryItem("kept", "note kept", [SearchMetadata.Key.trashed: false]),
    QueryItem("plain", "note plain"),
    QueryItem("binned", "note binned", [SearchMetadata.Key.trashed: true, "archived": true]),
  ]

  static func searcher(defaultQuery: String? = nil) throws -> MetadataSearcher<QueryItem> {
    MetadataSearcher(
      items: items, mode: .retrieval, defaultQuery: try defaultQuery.map(SearchQuery.gmt))
  }

  @Test(arguments: [
    ("note", ["kept", "plain"]),
    ("#x || note", ["kept", "plain"]),
    ("is:trashed", ["binned"]),
    ("note is:trashed", ["binned"]),
    ("not:trashed", ["kept", "plain"]),
    ("is:trashed || not:trashed", ["kept", "plain", "binned"]),
  ])
  func aSearchHidesTheTrashUntilTheQueryNamesTheKey(query: String, expected: [String])
    async throws
  {
    #expect(try await Self.searcher().ids(query) == Set(expected))
  }

  @Test func theTrashDefaultAppliesBesideTheDefaultOfTheCatalog() async throws {
    let searcher = try Self.searcher(defaultQuery: "not:archived")

    #expect(try await searcher.ids("note") == ["kept", "plain"])
    // `is:archived` turns off only the default of the catalog.
    #expect(try await searcher.ids("is:archived") == [])
    #expect(try await searcher.ids("is:archived is:trashed") == ["binned"])
  }

  @Test func aListHidesTheTrashAndAChangeFeedSeesIt() throws {
    let query = try SearchQuery.gmt("note")
    let binned = Self.items[2]

    #expect(!query.matches(binned, defaultQuery: nil))
    #expect(query.matches(binned))
    #expect(try SearchQuery.gmt("is:trashed").matches(binned, defaultQuery: nil))
  }

  @Test func aParentInTheTrashDoesNotHideItsItemsWithNoNamedKey() throws {
    // `trashed` comes from a parent only when the noun names it in
    // `keysFromParent`. `QueryItem` names no key.
    let query = try SearchQuery.gmt("note")

    #expect(
      query.matches(
        Self.items[1], defaultQuery: nil, parent: SearchMetadata([SearchMetadata.Key.trashed: true])
      ))
  }

  @Test func theDefaultIsNeverAnUnknownKey() throws {
    let query = try SearchQuery.gmt("note")

    #expect(query.unknownKeys(in: [QueryItem("a", "note a")]).isEmpty)
  }

  @Test func anItemThatGoesIntoTheTrashIsHiddenUntilItComesBack() async throws {
    let searcher = try Self.searcher()
    await searcher.update(
      upserting: [QueryItem("plain", "note plain", [SearchMetadata.Key.trashed: true])])
    #expect(try await searcher.ids("note") == ["kept"])

    await searcher.update(upserting: [QueryItem("plain", "note plain")])
    #expect(try await searcher.ids("note") == ["kept", "plain"])
  }

  /// A reference whose role is the key and whose target is `true` puts the item
  /// in the Trash, until the viewer cannot see the target.
  @Test(arguments: [(true, [String]()), (false, ["ref"])])
  func aReferenceToTheTrashCountsOnlyWhenTheViewerSeesIt(seesTarget: Bool, expected: [String])
    async throws
  {
    let item = QueryItem(
      "ref", "note ref",
      references: [MetadataReference(noun: "bin", id: "true", role: SearchMetadata.Key.trashed)])
    let searcher = MetadataSearcher(items: [item], mode: .retrieval)

    let page = try await searcher.search(
      query: .gmt("note"), limit: 10, snippet: nil, canSeeTarget: { _ in seesTarget })

    #expect(page.hits.map(\.id) == expected)
  }

  @Test func theDefaultIsTheTermNotTrashed() {
    #expect(SearchQuery.trashDefault.terms.map(\.text) == ["not:trashed"])
  }
}
