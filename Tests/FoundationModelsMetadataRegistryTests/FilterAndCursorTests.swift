import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// A filter is a test as in `matches`, and a cursor does not give a match two
/// times when the catalog changes.
@Suite struct FilterAndCursorTests {
  typealias Items = QuerySearchTests

  static func searcher() -> MetadataSearcher<QueryItem> {
    MetadataSearcher(items: Items.items, mode: .retrieval, onDiagnostic: { _ in })
  }

  /// The plain word of a filter is a test of the text, and not a ranking word.
  @Test(arguments: [
    ("login", "retry"), ("budget", "#bug"), ("page", "-retry"), ("#bug", "login || #docs"),
    ("login", "is:archived"), ("list", "zzz"),
  ])
  func aFilterKeepsOnlyTheItemsThatPassIt(query: String, filter: String) async throws {
    let filterQuery = try SearchQuery.gmt(filter)
    let all = try await Self.searcher().search(
      query: .gmt(query), limit: 100, snippetLength: nil
    ).hits.map(\.id)

    let filtered = try await Self.searcher().search(
      query: .gmt(query), filter: filterQuery, limit: 100, snippetLength: nil
    ).hits.map(\.id)

    let passing = Set(Items.items.filter { filterQuery.matches($0) }.map(\.id))
    #expect(filtered == all.filter(passing.contains))
  }

  @Test func theUnknownKeysAreThoseOfTheQueryAndOfTheFilter() async throws {
    let page = try await Self.searcher().search(
      query: .gmt("login gone:1"), filter: .gmt("none:x #bug"), limit: 5, snippetLength: nil)

    #expect(page.unknownKeys == ["gone", "none"])
  }

  @Test func theCursorOfAnotherFilterIsAMismatch() async throws {
    let searcher = Self.searcher()
    let first = try await searcher.search(
      query: .gmt("page"), filter: .gmt("#bug"), limit: 1, snippetLength: nil)
    let next = try #require(first.next)

    await #expect(throws: SearchCursorMismatch.self) {
      try await searcher.search(
        query: .gmt("page"), filter: .gmt("#docs"), limit: 1, snippetLength: nil, cursor: next)
    }
  }

  /// A new item that ranks first comes on the next page, and no item comes two
  /// times.
  @Test(arguments: ["login", "#bug || #docs || is:archived || -#bug"])
  func aChangeBetweenTwoPagesGivesNoItemTwoTimes(query: String) async throws {
    let searcher = Self.searcher()
    let first = try await searcher.search(query: .gmt(query), limit: 2, snippetLength: nil)
    await searcher.update(upserting: [
      QueryItem("new", "login login login retry budget page list", ["tags": ["bug"]])
    ])

    var ids = first.hits.map(\.id)
    var cursor = first.next
    while let next = cursor {
      let page = try await searcher.search(
        query: .gmt(query), limit: 2, snippetLength: nil, cursor: next)
      ids += page.hits.map(\.id)
      cursor = page.next
    }

    #expect(Set(ids).count == ids.count, "\(ids)")
    let now = try await searcher.search(query: .gmt(query), limit: 100, snippetLength: nil)
    #expect(Set(ids) == Set(now.hits.map(\.id)))
  }

  @Test func aGroupThatAPageGaveDoesNotComeAgain() async throws {
    let message = { (id: String) in
      QueryItem(
        id, "login", [:],
        references: [
          MetadataReference(noun: "session", id: "s1", role: MetadataReference.Role.parent)
        ])
    }
    let searcher = MetadataSearcher(
      items: [message("m1"), QueryItem("other", "login")], mode: .retrieval, onDiagnostic: { _ in })
    let first = try await searcher.searchGroups(
      query: .gmt("login"), limit: 1, hitsPerGroup: 5, snippetLength: nil)
    await searcher.update(upserting: [message("m2")])

    let second = try await searcher.searchGroups(
      query: .gmt("login"), limit: 5, hitsPerGroup: 5, snippetLength: nil, cursor: first.next)

    #expect(first.groups.map { $0.parent?.id } == ["s1"])
    #expect(second.groups.map { $0.hits.map(\.id) } == [["other"]])
  }
}
