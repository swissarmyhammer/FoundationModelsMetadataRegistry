import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// `searchPage` gives a search in the one form of a list of
/// FoundationModelsExtras: the standard `search` field of each noun.
struct SearchPageListTests {
  /// The list of the tests.
  static let list = PageList("searchNotes")

  /// One page of a query over the catalog of `QuerySearchTests`.
  static func page(
    _ text: String, first: Int?, after: String? = nil, list: PageList = list,
  ) async throws -> Page<SearchHit<QueryItem>> {
    try await QuerySearchTests.searcher().searchPage(
      query: .gmt(text), first: first, after: after, list: list, snippet: nil)
  }

  @Test(arguments: ["login", "not:archived", "metadata || #bug"])
  func thePagesTogetherAreTheWholeResult(text: String) async throws {
    var ids: [String] = []
    var after: String?
    repeat {
      let page = try await Self.page(text, first: 2, after: after)
      ids += page.items.map(\.id)
      after = page.nextCursor
    } while after != nil

    #expect(ids == (try await QuerySearchTests.ids(text)))
    #expect(ids.count > 2)
  }

  @Test func aCursorAfterAShownHitStartsAtTheNextHit() async throws {
    let page = try await Self.page("not:archived", first: 3)
    let after = try #require(page.cursor(afterShowing: 1))
    let next = try await Self.page("not:archived", first: 2, after: after)

    #expect(page.items.count == 3)
    #expect(next.items.map(\.id) == page.items.dropFirst().prefix(2).map(\.id))
    #expect(page.cursor(afterShowing: 3) == page.nextCursor)
  }

  /// The queries of the tests of the cursor after each hit: one of the
  /// retrieval tier and one of the listing tier, each with more than two hits.
  static let cursorQueries = ["login", "not:archived"]

  /// The cursor after a hit is the next cursor of a smaller page that ends at
  /// that hit.
  @Test(arguments: cursorQueries)
  func theCursorAfterAHitIsTheNextCursorOfAPageThatEndsAtTheHit(text: String) async throws {
    let page = try await Self.page(text, first: QuerySearchTests.limit)
    var cursors: [String?] = []
    var nextCursors: [String?] = []
    for count in 1..<page.items.count {
      cursors.append(page.cursor(afterShowing: count))
      nextCursors.append(try await Self.page(text, first: count).nextCursor)
    }

    #expect(page.items.count > 2)
    #expect(cursors == nextCursors)
  }

  /// The cursor after a hit holds the key of each hit up to that hit, and no
  /// other key.
  @Test(arguments: cursorQueries)
  func theCursorAfterAHitGivesTheHitsUpToTheHit(text: String) async throws {
    let page = try await Self.page(text, first: QuerySearchTests.limit)
    let ids = page.items.map(\.id)
    let places = (1..<ids.count).map { count in
      page.cursor(afterShowing: count).flatMap(SearchCursor.init)?.place
    }

    #expect(ids.count > 2)
    #expect(places == (1..<ids.count).map { .given(ids.prefix($0).map { "i" + $0 }) })
  }

  /// On a page that an `after` cursor opens, the cursor after a hit holds the
  /// keys of the pages before and the key of each hit of this page up to that
  /// hit, and no other key.
  @Test(arguments: cursorQueries)
  func theCursorAfterAHitOfALaterPageGivesTheHitsOfThePagesBefore(text: String) async throws {
    let ids = try await QuerySearchTests.ids(text)
    let first = try await Self.page(text, first: 1)
    let page = try await Self.page(text, first: QuerySearchTests.limit, after: first.nextCursor)
    let places = (1..<page.items.count).map { count in
      page.cursor(afterShowing: count).flatMap(SearchCursor.init)?.place
    }

    #expect(page.items.count > 1)
    #expect(places == (1..<page.items.count).map { .given(ids.prefix(1 + $0).map { "i" + $0 }) })
  }

  /// The order that the selection model of the tests gives to the items of
  /// `QuerySearchModelTierTests.items`.
  static let selectedIDs = ["c", "b", "a", "d"]

  /// In the selection tier, the cursor after a hit holds the id of each match
  /// after that hit, also of the matches after the page, and no other id.
  @Test func theCursorAfterAHitOfTheSelectionTierGivesTheMatchesAfterTheHit() async throws {
    let answer = #"{"ids":["c","b","a","d"]}"#
    let searcher = MetadataSearcher(
      items: QuerySearchModelTierTests.items, mode: .selection,
      selection: SelectionConfig(model: ScriptedLanguageModel([answer])), onDiagnostic: { _ in })
    let page = try await searcher.searchPage(
      query: .gmt("release"), first: 3, after: nil, list: Self.list, snippet: nil)
    let places = (1...page.items.count).map { count in
      page.cursor(afterShowing: count).flatMap(SearchCursor.init)?.place
    }

    #expect(page.items.map(\.id) == Array(Self.selectedIDs.prefix(3)))
    #expect(places == (1...3).map { .remaining(Array(Self.selectedIDs.dropFirst($0))) })
  }

  /// A cursor after a hit opens the page of the hits after that hit.
  @Test(arguments: cursorQueries)
  func theCursorAfterAHitOpensTheHitsAfterIt(text: String) async throws {
    let page = try await Self.page(text, first: QuerySearchTests.limit)
    let ids = page.items.map(\.id)
    var rests: [[String]] = []
    for count in 1..<ids.count {
      let after = page.cursor(afterShowing: count)
      rests.append(
        try await Self.page(text, first: QuerySearchTests.limit, after: after).items.map(\.id))
    }

    #expect(ids.count > 2)
    #expect(rests == (1..<ids.count).map { Array(ids.dropFirst($0)) })
  }

  @Test func noFirstGivesTheDefaultSize() async throws {
    let page = try await Self.page("not:archived", first: nil)
    let all = try await QuerySearchTests.ids("not:archived")

    #expect(page.items.count == min(all.count, ListPaging.defaultSize))
  }

  @Test func aFirstBelowOneIsAnError() async throws {
    await #expect(throws: PageError.pageSizeBelowOne) {
      try await Self.page("login", first: 0)
    }
  }

  @Test(arguments: ["no cursor", PageCursor(id: "a", orderValue: nil, list: list.key).text])
  func aTextThatIsNotASearchCursorIsAnInvalidCursor(after: String) async throws {
    await #expect(throws: PageError.invalidCursor) {
      try await Self.page("login", first: 1, after: after)
    }
  }

  /// The error of each list, also for a cursor of another list, so no package
  /// maps the error of a search.
  @Test func aCursorOfAnotherListIsTheErrorOfAList() async throws {
    let after = try #require(try await Self.page("login", first: 1).nextCursor)

    await #expect(throws: PageError.invalidCursor) {
      try await Self.page("login", first: 1, after: after, list: PageList("searchTasks"))
    }
  }

  @Test func thePageGivesTheTotalOfTheSearch() async throws {
    let page = try await Self.page("not:archived", first: 2)
    let all = try await QuerySearchTests.ids("not:archived")

    #expect(page.items.count == 2)
    #expect(page.total == all.count)
  }

  @Test func thePageGivesTheUnknownKeys() async throws {
    let page = try await Self.page("error:x", first: 1)

    #expect(page.items.isEmpty)
    #expect(page.unknownKeys == ["error"])
    #expect(page.nextCursor == nil)
  }
}
