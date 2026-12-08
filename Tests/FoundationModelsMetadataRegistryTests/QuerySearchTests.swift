import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for `search(query:filter:limit:snippetLength:cursor:visible:)` and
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

  /// A searcher with no embedder and no model.
  ///
  /// - Parameters:
  ///   - items: the catalog. Defaults to `items`.
  ///   - defaultQuery: the default query of the searcher, or `nil`.
  /// - Returns: the searcher.
  static func searcher(
    items: [QueryItem] = items, defaultQuery: String? = nil
  ) throws -> MetadataSearcher<QueryItem> {
    MetadataSearcher(
      items: items, mode: .retrieval, defaultQuery: try defaultQuery.map(SearchQuery.gmt),
      onDiagnostic: { _ in })
  }

  /// The ids of a query.
  static func ids(
    _ text: String, items: [QueryItem] = items, limit: Int = limit,
    defaultQuery: String? = nil, visible: (@Sendable (String) -> Bool)? = nil,
  ) async throws -> [String] {
    let searcher = try searcher(items: items, defaultQuery: defaultQuery)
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
    // `logout` shares only letters with `login`, so the trigram signal does not
    // find it.
    #expect(try await Self.ids("login #bug") == ["login"])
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

  // MARK: - Cross references

  @Test
  func aCrossReferenceDoesNotMatchTheItemThatItNames() async throws {
    let items = [
      QueryItem("s1", "the session", ["updated": "2026-01-01"]),
      QueryItem(
        "m1", "a message", ["updated": "2026-01-02"],
        references: [MetadataReference(noun: "session", id: "s1", role: "parent")]),
    ]
    #expect(try await Self.ids("@s1", items: items) == ["m1"])
    #expect(try await Self.ids("^s1", items: items) == ["s1"])
    #expect(try await Self.ids("@s1 || ^s1", items: items) == ["m1", "s1"])

    let page = try await Self.searcher(items: items).searchGroups(
      query: .gmt("@s1"), limit: Self.limit, hitsPerGroup: Self.limit, snippetLength: nil)
    #expect(page.groups.map(\.parent?.id) == ["s1"])
    #expect(page.groups.map { $0.hits.map(\.id) } == [["m1"]])
  }

  @Test
  func aNameThatNoItemRefersToMatchesNothingAndExcludesNothing() async throws {
    #expect(try await Self.ids("@nobody") == [])
    #expect(
      try await Self.ids("-@nobody") == ["logout", "search", "login", "old", "alpha", "zero"])
  }

  // MARK: - Plain words

  @Test
  func aTermWhoseKeyNoItemHasIsATestAndThePageNamesTheKey() async throws {
    let searcher = try Self.searcher()
    func page(_ text: String, visible: (@Sendable (String) -> Bool)? = nil) async throws
      -> SearchPage<QueryItem>
    {
      try await searcher.search(
        query: .gmt(text), limit: Self.limit, snippetLength: nil, visible: visible)
    }

    let unknown = try await page("Login:page login is:gone login:other")
    #expect(unknown.hits.isEmpty)
    #expect(unknown.unknownKeys == ["login", "gone"])

    #expect(try await page("-login:page").hits.count == Self.items.count)
    #expect(try await page("#none @nobody column:none ^none login").unknownKeys == [])
    #expect(try await page("priority:1", visible: { $0 == "zero" }).unknownKeys == ["priority"])

    let groups = try await searcher.searchGroups(
      query: .gmt("login:page"), limit: Self.limit, hitsPerGroup: 1, snippetLength: nil)
    #expect(groups.unknownKeys == ["login"])
  }

  @Test(arguments: [
    ("@Test", []), ("-@Test", ["a", "b"]), ("\"@Test\"", ["a"]),
    ("#test", []), ("-#test", ["a", "b"]), ("\"#test\"", ["a"]),
    ("tags:test", []), ("^test", []), ("-^test", ["a", "b"]),
  ])
  func aSigilIsNeverAPlainWord(text: String, expected: [String]) async throws {
    // No item has a tag or a cross reference, and one item has the word.
    let items = [QueryItem("a", "a test of login"), QueryItem("b", "other")]

    #expect(try await Self.ids(text, items: items) == expected)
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
        in: index, query: "login", queryVectors: nil, signals: SearchSignal.all, limit: .max,
        candidates: candidates)
      return Dictionary(uniqueKeysWithValues: scored.map { ($0.position, $0.signals.bm25) })
    }

    let all = scores(nil)
    #expect(scores(candidates) == all.filter { candidates.contains($0.key) })
  }

  // MARK: - Pages

  /// With a list or with no list, the pages give the whole result one time.
  @Test(arguments: ["login", "not:archived", "metadata || #bug"], [nil, "board-a"])
  func thePagesTogetherAreTheWholeResult(text: String, board: String?) async throws {
    let list = board.map { PageList("searchTasks", parts: [$0]) }
    let searcher = try Self.searcher()
    var ids: [String] = []
    var cursor: SearchCursor?
    repeat {
      let page = try await searcher.search(
        query: .gmt(text), limit: 2, snippetLength: nil, cursor: cursor, list: list)
      #expect(page.hits.count == 2 || page.next == nil)
      ids += page.hits.map(\.id)
      cursor = try page.next.map { try #require(SearchCursor($0.description)) }
    } while cursor != nil

    #expect(ids == (try await Self.ids(text)))
    #expect(ids.count > 2)
  }

  @Test
  func aCursorOfAnotherSearchIsAnError() async throws {
    let searcher = try Self.searcher()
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

  /// A cursor opens only the list that made it, so two boards with the same
  /// query do not share cursors (the identity of the list, `PageList`).
  @Test
  func aCursorOfAnotherListIsAnError() async throws {
    let searcher = try Self.searcher()
    let board = PageList("searchTasks", parts: ["board-a"])
    let cursor = try #require(
      try await searcher.search(
        query: .gmt("#bug"), limit: 1, snippetLength: nil, list: board
      ).next)

    let error = await #expect(throws: SearchCursorMismatch.self) {
      try await searcher.search(
        query: .gmt("#bug"), limit: 1, snippetLength: nil, cursor: cursor,
        list: PageList("searchTasks", parts: ["board-b"]))
    }
    await #expect(throws: SearchCursorMismatch.self) {
      try await searcher.search(query: .gmt("#bug"), limit: 1, snippetLength: nil, cursor: cursor)
    }
    await #expect(throws: SearchCursorMismatch.self) {
      try await searcher.searchGroups(
        query: .gmt("#bug"), limit: 1, hitsPerGroup: 1, snippetLength: nil, cursor: cursor,
        list: board)
    }
    let next = try await searcher.search(
      query: .gmt("#bug"), limit: 1, snippetLength: nil, cursor: cursor, list: board)
    #expect(!next.hits.isEmpty)
    #expect(error?.code == PageError.invalidCursor.code)
    #expect(error?.message == PageError.invalidCursor.message)
  }

  /// The exact JSON shows that the keys are sorted. A comparison of two texts
  /// alone can pass by luck.
  @Test
  func twoEqualCursorsHaveTheSameText() throws {
    func cursor() -> SearchCursor {
      SearchCursor(tier: .retrieval, place: .given(["ia"]), fingerprint: Data([1, 2]))
    }
    let data = try #require(Data(base64Encoded: cursor().description))

    #expect(
      String(decoding: data, as: UTF8.self)
        == #"{"fingerprint":"AQI=","place":{"given":{"_0":["ia"]}},"tier":"retrieval"}"#)
    #expect(cursor().description == cursor().description)
    #expect(SearchCursor(cursor().description) == cursor())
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

  /// A query with no word that only ranks gives each item that passes, so the
  /// two answers must be the same set.
  @Test(
    arguments: [
      "#bug", "-#bug", "@todo", "-@nobody", "unknown:key", "-unknown:key", "is:archived",
      "not:archived", "archived:false", "-is:archived", "is:archived || #docs", "\"login\"",
      "login || #bug", "-budget", "after:2026-01-02", "priority:1 || priority:2",
    ],
    [nil, "not:archived", "not:archived #bug", "not:archived || #docs", "-login after:2026-01-02"]
  )
  func theTestOfOneItemAcceptsTheItemsOfTheSearch(text: String, defaultText: String?)
    async throws
  {
    let query = try SearchQuery.gmt(text)
    let defaultQuery = try defaultText.map(SearchQuery.gmt)

    let accepted = Self.items.filter { query.matches($0, defaultQuery: defaultQuery) }.map(\.id)

    #expect(Set(accepted) == Set(try await Self.ids(text, defaultQuery: defaultText)))
  }

  @Test
  func theDefaultQueryAppliesToOneItemUntilTheQueryNamesItsKey() throws {
    let archived = Self.items[3]
    let defaultQuery = try SearchQuery.gmt("not:archived")

    #expect(try !SearchQuery.gmt("login").matches(archived, defaultQuery: defaultQuery))
    #expect(try SearchQuery.gmt("login is:archived").matches(archived, defaultQuery: defaultQuery))
    #expect(try SearchQuery.gmt("login").matches(archived))
  }

  // MARK: - The search that stays

  @Test
  func theSearchWithAnIntentKeepsItsOrderAndReadsNoQuery() async throws {
    let searcher = try Self.searcher(defaultQuery: "not:archived")

    let matches = try await searcher.matches(intent: "login", limit: Self.limit)
    let page = try await searcher.search(
      query: .gmt("login || is:archived"), limit: Self.limit, snippetLength: nil)

    #expect(matches.map(\.id).contains("old"))
    #expect(matches.first?.id == "login")
    #expect(page.hits.first?.id == "login")
  }
}
