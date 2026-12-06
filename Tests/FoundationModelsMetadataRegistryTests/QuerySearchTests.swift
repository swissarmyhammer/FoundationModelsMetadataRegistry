import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for `search(query:limit:snippetLength:cursor:visible:)` and
/// `searchGroups(...)` with no embedder and no model, so each order is
/// deterministic.
struct QuerySearchTests {
  /// A limit that is larger than each catalog.
  static let limit = 20

  /// The catalog of most tests. The catalog order is not the order of the
  /// dates.
  static let items = [
    QueryItem(
      "login", "the login page has a retry budget",
      ["tags": ["bug", "UI"], "priority": 1, "updated": "2026-01-02", "archived": false],
      references: [
        MetadataReference(noun: "column", id: "c1", moniker: "todo"),
        MetadataReference(noun: "person", id: "p1", moniker: "Alice", role: "assignee"),
      ]),
    QueryItem(
      "logout", "the logout page has a budget and a retry",
      ["tags": ["bug"], "priority": 2, "updated": "2026-01-04T08:00:00Z"],
      references: [MetadataReference(noun: "person", id: "todo")]),
    QueryItem(
      "search", "find a login in the list", ["tags": "docs", "updated": "2026-01-03"]),
    QueryItem("old", "an old login", ["archived": true, "updated": "2026-01-01"]),
    QueryItem("zero", "no metadata here"),
    QueryItem("alpha", "no metadata and no date"),
  ]

  /// The ids of a query.
  static func ids(
    _ text: String, limit: Int = limit, defaultQuery: String? = nil,
    visible: (@Sendable (String) -> Bool)? = nil,
  ) async throws -> [String] {
    let searcher = MetadataSearcher(
      items: items, mode: .retrieval, defaultQuery: try defaultQuery.map(SearchQuery.gmt),
      onDiagnostic: { _ in })
    let page = try await searcher.search(
      query: .gmt(text), limit: limit, snippetLength: nil, visible: visible)
    return page.hits.map(\.id)
  }

  // MARK: - Terms

  @Test(arguments: [
    ("#bug", ["logout", "login"]),
    ("#ui", ["login"]),
    ("tags:docs", ["search"]),
    ("^login", ["login"]),
    ("id:LOGIN", ["login"]),
    ("priority:2", ["logout"]),
    ("@todo", ["logout", "login"]),
    ("column:todo", ["login"]),
    ("@alice", ["login"]),
    ("@p1", ["login"]),
    ("assignee:alice", ["login"]),
    ("assignee:todo", []),
    ("is:archived", ["old"]),
    ("archived:true", ["old"]),
    ("not:archived", ["logout", "search", "login", "alpha", "zero"]),
    ("after:2026-01-03", ["logout", "search"]),
    ("before:2026-01-02", ["old"]),
    ("updated:2026-01-02..2026-01-03", ["search", "login"]),
    ("updated:2026-01-04", ["logout"]),
    ("created:2026-01-04", []),
    ("#bug -#ui", ["logout"]),
    ("#docs || priority:1", ["search", "login"]),
    ("!(#bug || #docs) after:2026-01-01", ["old"]),
  ])
  func aQueryWithOnlyTestsListsTheNewestFirst(text: String, expected: [String]) async throws {
    #expect(try await Self.ids(text) == expected)
  }

  @Test
  func aPhraseNeedsItsWordsOneAfterTheOther() async throws {
    #expect(try await Self.ids("\"retry budget\"") == ["login"])
  }

  @Test
  func aWordAndATestApplyTogether() async throws {
    #expect(try await Self.ids("login #bug") == ["login", "logout"])
    #expect(try await Self.ids("login -budget #bug || #docs") == ["search"])
  }

  @Test
  func anExcludedWordIsATestOfTheText() async throws {
    #expect(Set(try await Self.ids("login -budget")) == ["search", "old"])
  }

  @Test
  func anOrGivesAlsoTheItemsThatTheRankingDoesNotFind() async throws {
    let ids = try await Self.ids("metadata || #docs")

    #expect(Set(ids) == ["zero", "alpha", "search"])
    #expect(ids.last == "search")
  }

  // MARK: - Plain words

  @Test
  func aTermWhoseKeyNoItemHasIsAPlainWord() async throws {
    let unknown = try await Self.ids("login:page")

    #expect(unknown.first == "login")
    #expect(unknown == (try await Self.ids("\(Self.word("login:page"))")))
  }

  /// The text of a query whose tokens are the tokens of `text`.
  static func word(_ text: String) -> String { text.replacing(":", with: " ") }

  @Test
  func aSigilIsAPlainWordWhenNoItemHasItsMetadata() async throws {
    let searcher = MetadataSearcher(
      items: [QueryItem("a", "the include of todo"), QueryItem("b", "other")], mode: .retrieval,
      onDiagnostic: { _ in })

    for text in ["#include", "@todo"] {
      let page = try await searcher.search(query: .gmt(text), limit: 5, snippetLength: nil)
      #expect(page.hits.map(\.id) == ["a"])
      #expect(page.tier == .retrieval)
    }
  }

  // MARK: - Default query, access and limit

  @Test
  func theDefaultQueryAppliesUntilTheQueryNamesItsKey() async throws {
    #expect(!(try await Self.ids("login", defaultQuery: "not:archived")).contains("old"))
    #expect(try await Self.ids("is:archived", defaultQuery: "not:archived") == ["old"])
    #expect(
      try await Self.ids("is:archived", defaultQuery: "not:archived #bug") == [])
  }

  @Test
  func accessIsNotAPartOfTheQuery() async throws {
    #expect(try await Self.ids("#bug || login", visible: { $0 == "login" }) == ["login"])
  }

  @Test
  func theLimitAppliesAfterTheFilter() async throws {
    #expect(try await Self.ids("login is:archived", limit: 1) == ["old"])
    #expect(try await Self.ids("#bug", limit: 1) == ["logout"])
    #expect(try await Self.ids("#bug", limit: 0) == [])
  }

  /// The filter changes no word statistics: the candidates keep the order
  /// that they have in the whole catalog.
  @Test
  func theCandidatesKeepTheStatisticsOfTheWholeCatalog() throws {
    let index = MetadataIndex(items: Self.items)
    let candidates = [0, 2, 3]
    func scores(_ candidates: [Int]?) -> [Int: Double] {
      let scored = RetrievalScorer.topMatches(
        in: index, query: "login", queryVector: nil, weights: Weights(), limit: .max,
        candidates: candidates)
      return Dictionary(uniqueKeysWithValues: scored.map { ($0.position, $0.signals.bm25) })
    }

    let all = scores(nil)
    #expect(scores(candidates) == all.filter { candidates.contains($0.key) })
  }

  // MARK: - Pages

  @Test(arguments: ["login", "not:archived", "metadata || #bug"])
  func thePagesTogetherAreTheWholeResult(text: String) async throws {
    let searcher = MetadataSearcher(items: Self.items, mode: .retrieval, onDiagnostic: { _ in })
    var ids: [String] = []
    var cursor: SearchCursor?
    repeat {
      let page = try await searcher.search(
        query: .gmt(text), limit: 2, snippetLength: nil, cursor: cursor)
      #expect(page.hits.count == 2 || page.next == nil)
      ids += page.hits.map(\.id)
      cursor = try page.next.map { try #require(SearchCursor($0.description)) }
    } while cursor != nil

    #expect(ids == (try await Self.ids(text)))
    #expect(ids.count > 2)
  }

  @Test
  func aCursorOfAnotherSearchIsAnError() async throws {
    let searcher = MetadataSearcher(items: Self.items, mode: .retrieval, onDiagnostic: { _ in })
    let cursor = try #require(
      try await searcher.search(query: .gmt("#bug"), limit: 1, snippetLength: nil).next)

    await #expect(throws: SearchCursorMismatch.self) {
      try await searcher.search(query: .gmt("#ui"), limit: 1, snippetLength: nil, cursor: cursor)
    }
    await #expect(throws: SearchCursorMismatch.self) {
      try await searcher.searchGroups(
        query: .gmt("#bug"), limit: 1, hitsPerGroup: 1, snippetLength: nil, cursor: cursor)
    }
    #expect(SearchCursor("no cursor") == nil)
  }

  // MARK: - Groups

  @Test
  func theMatchesOfOneParentAreOneGroup() async throws {
    func chunk(_ id: String, _ day: String, of noun: String, _ parent: String) -> QueryItem {
      QueryItem(
        id, "text", ["updated": .text(day)],
        references: [MetadataReference(noun: noun, id: parent, role: "parent")])
    }
    let searcher = MetadataSearcher(
      items: [
        chunk("a1", "2026-01-01", of: "session", "a"),
        chunk("a2", "2026-01-05", of: "session", "a"),
        chunk("b1", "2026-01-04", of: "session", "b"),
        chunk("a3", "2026-01-03", of: "session", "a"),
        chunk("t1", "2026-01-02", of: "task", "a"), QueryItem("alone", "text"),
      ], mode: .retrieval, onDiagnostic: { _ in })
    let query = try SearchQuery.gmt("not:archived")

    let first = try await searcher.searchGroups(
      query: query, limit: 2, hitsPerGroup: 2, snippetLength: nil)
    #expect(first.groups.map(\.parent?.id) == ["a", "b"])
    #expect(first.groups.map(\.hitCount) == [3, 1])
    #expect(first.groups.map { $0.hits.map(\.id) } == [["a2", "a3"], ["b1"]])

    let second = try await searcher.searchGroups(
      query: query, limit: 2, hitsPerGroup: 2, snippetLength: nil, cursor: first.next)
    #expect(second.groups.map(\.parent?.noun) == ["task", nil])
    #expect(second.groups.map { $0.hits.map(\.id) } == [["t1"], ["alone"]])
    #expect(second.next == nil)
  }

  // MARK: - One item with no index

  @Test(arguments: [
    ("#bug", true), ("login", true), ("logout", false), ("login -budget", false),
    ("\"retry budget\" @todo", true), ("unknown:key", false), ("logout || priority:1", true),
    ("updated:2026-01-02", true), ("is:archived", false),
  ])
  func aQueryTestsOneItemWithNoIndex(text: String, expected: Bool) throws {
    #expect(try SearchQuery.gmt(text).matches(Self.items[0]) == expected)
  }

  // MARK: - The search that stays

  @Test
  func theSearchWithAnIntentKeepsItsOrderAndReadsNoQuery() async throws {
    let searcher = MetadataSearcher(
      items: Self.items, mode: .retrieval, defaultQuery: try .gmt("not:archived"),
      onDiagnostic: { _ in })

    let matches = try await searcher.matches(intent: "login", limit: Self.limit)
    let page = try await searcher.search(
      query: .gmt("login || is:archived"), limit: Self.limit, snippetLength: nil)

    #expect(matches.map(\.id).contains("old"))
    #expect(matches.first?.id == "login")
    #expect(page.hits.first?.id == "login")
  }
}
