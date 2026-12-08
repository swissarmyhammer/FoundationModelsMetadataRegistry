import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// `SearchHit.matchedKeys` says which keys made an item a match, and
/// `SearchPage.total` and `SearchGroupPage.total` count the matches.
struct SearchHitFactsTests {
  /// The catalog: a short name, a long body, a tag and a parent.
  static let items = [
    QueryItem("plan", "the steps to ship the release", ["name": "Deploy plan", "tags": ["ops"]]),
    QueryItem("notes", "how to deploy the service", ["name": "Notes", "tags": ["ops", "docs"]]),
    QueryItem("todo", "nothing about it", ["name": "Todo", "priority": 2]),
    QueryItem(
      "m1", "a message of the session", ["name": "First"],
      references: [MetadataReference(noun: "session", id: "s1", role: "parent")]),
    QueryItem(
      "m2", "another message of the session", ["name": "Second"],
      references: [MetadataReference(noun: "session", id: "s1", role: "parent")]),
  ]

  /// The searcher of the catalog.
  static func searcher(defaultQuery: String? = nil) throws -> MetadataSearcher<QueryItem> {
    try QuerySearchTests.searcher(items: items, defaultQuery: defaultQuery)
  }

  /// The matched keys of each hit of a query, by id.
  static func matchedKeys(
    _ text: String, filter: String? = nil, defaultQuery: String? = nil,
  ) async throws -> [String: [String]] {
    let page = try await searcher(defaultQuery: defaultQuery).search(
      query: .gmt(text), filter: filter.map(SearchQuery.gmt), limit: QuerySearchTests.limit,
      snippetLength: nil)
    return Dictionary(uniqueKeysWithValues: page.hits.map { ($0.id, $0.matchedKeys) })
  }

  // MARK: - Matched keys

  @Test func aKeyTestGivesItsKey() async throws {
    #expect(try await Self.matchedKeys("#docs") == ["notes": ["tags"]])
    #expect(try await Self.matchedKeys("priority:2") == ["todo": ["priority"]])
  }

  @Test func aWordInAShortTextGivesTheKeyOfTheText() async throws {
    let keys = try await Self.matchedKeys("deploy")

    #expect(keys["plan"] == ["name"])
    // The word is only in the long text of `notes`.
    #expect(keys["notes"] == [])
  }

  @Test func aWordThatFindsTheIdGivesTheKeyID() async throws {
    #expect(try await Self.matchedKeys("todo")["todo"] == ["id", "name"])
  }

  @Test func theFilterGivesItsKeys() async throws {
    let keys = try await Self.matchedKeys("deploy", filter: "#ops")

    #expect(keys["plan"] == ["name", "tags"])
    #expect(keys["notes"] == ["tags"])
  }

  @Test func aTestBelowANotGivesNoKey() async throws {
    let keys = try await Self.matchedKeys("deploy -#docs")

    #expect(keys["plan"] == ["name"])
    #expect(keys["notes"] == nil)
    #expect(try await Self.matchedKeys("not:priority")["plan"] == [])
  }

  @Test func theDefaultQueryGivesNoKey() async throws {
    #expect(try await Self.matchedKeys("deploy", defaultQuery: "#ops")["plan"] == ["name"])
  }

  // MARK: - The total

  /// A page of one match, so that each search with two or more matches is cut.
  @Test(arguments: [
    "deploy",  // a ranking: a short text and a long text
    "message",  // a ranking: two long texts
    "#ops",  // tests only: a list
    "deploy || #ops",  // a ranking or a test
  ])
  func theTotalIsTheCountOfEachMatch(text: String) async throws {
    let searcher = try Self.searcher()
    let all = try await searcher.search(
      query: .gmt(text), limit: QuerySearchTests.limit, snippetLength: nil)
    var page = try await searcher.search(query: .gmt(text), limit: 1, snippetLength: nil)

    #expect(all.hits.count > 1)
    #expect(all.total == all.hits.count)
    #expect(page.total == all.hits.count)
    var rest = all.hits.count
    while let next = page.next {
      rest -= page.hits.count
      page = try await searcher.search(
        query: .gmt(text), limit: 1, snippetLength: nil, cursor: next)
      #expect(page.total == rest)
    }
  }

  @Test func theTotalOfGroupsCountsTheMatches() async throws {
    let page = try await Self.searcher().searchGroups(
      query: .gmt("message"), limit: 1, hitsPerGroup: 1, snippetLength: nil)

    #expect(page.groups.count == 1)
    #expect(page.groups.first?.hitCount == 2)
    #expect(page.total == 2)
  }

  @Test func noMatchGivesAZeroTotal() async throws {
    let page = try await Self.searcher().search(
      query: .gmt("#none"), limit: 1, snippetLength: nil)

    #expect(page.hits.isEmpty)
    #expect(page.total == 0)
  }
}
