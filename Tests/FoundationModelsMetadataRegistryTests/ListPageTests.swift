import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// `SearchQuery.listPage` is the one list with a filter of each noun, and
/// `SearchQueryError` is a `CodedError` with the one code `INVALID_QUERY`.
@Suite struct ListPageTests {
  /// An item that takes `archived` from its parent.
  struct Part: SearchableMetadata {
    static let keysFromParent: Set<String> = ["archived"]
    let id: String
    func renderBlock() -> String { "part" }
  }

  static let items = [
    QueryItem("a", "note a", ["tags": ["red"]]),
    QueryItem("b", "note b", ["tags": ["blue"]]),
    QueryItem("c", "note c", ["tags": ["red"]]),
    QueryItem("binned", "note binned", ["tags": ["red"], SearchMetadata.Key.trashed: true]),
  ]

  /// The unknown keys of the first page.
  static func unknownKeys(filter: String?, items: [QueryItem] = items) throws -> [String] {
    try SearchQuery.listPage(
      of: items, filter: filter, order: nil, request: PageRequest(size: 1, cursor: nil),
      list: "notes", timeZone: .gmt
    ).unknownKeys
  }

  /// The ids of one page.
  static func ids(
    filter: String?, size: Int? = nil, cursor: String? = nil, items: [QueryItem] = items
  ) throws -> (ids: [String], next: String?) {
    let page = try SearchQuery.listPage(
      of: items, filter: filter, order: nil, request: PageRequest(size: size, cursor: cursor),
      list: "notes", timeZone: .gmt)
    return (page.items.map(\.id), page.nextCursor)
  }

  @Test func aBadFilterThrowsTheOneCodeAndItsMessage() throws {
    let error = try #require(throws: SearchQueryError.self) { try Self.ids(filter: "red ) blue") }

    #expect(error.code == "INVALID_QUERY")
    #expect(SearchQueryError.code == "INVALID_QUERY")
    #expect(error.message.hasPrefix(try #require(error.errorDescription)))
    #expect(!error.message.isEmpty)
  }

  @Test func aFilterKeepsOnlyThePassingItems() throws {
    #expect(try Self.ids(filter: "#red").ids == ["a", "c"])
    #expect(try Self.ids(filter: "#blue || ^a").ids == ["a", "b"])
  }

  @Test(arguments: [nil, "", "   ", "#red", "note"])
  func anItemInTheTrashIsHiddenWithNoTrashTerm(filter: String?) throws {
    #expect(try !Self.ids(filter: filter).ids.contains("binned"))
  }

  @Test func isTrashedShowsTheTrash() throws {
    #expect(try Self.ids(filter: "is:trashed").ids == ["binned"])
    #expect(try Self.ids(filter: "#red ( is:trashed || not:trashed )").ids == ["a", "c", "binned"])
  }

  @Test func noFilterAndABlankFilterAreOneList() throws {
    let first = try Self.ids(filter: nil, size: 1)
    let next = try #require(first.next)

    #expect(try Self.ids(filter: "  ", size: 1, cursor: next).ids == ["b"])
    #expect(try Self.ids(filter: "", size: 1, cursor: next).ids == ["b"])
  }

  @Test func aFilterIsTrimmedAtTheEnds() throws {
    let first = try Self.ids(filter: "#red", size: 1)
    let next = try #require(first.next)

    #expect(try Self.ids(filter: "  #red\n", size: 1, cursor: next).ids == ["c"])
  }

  @Test func aCursorOfAnotherFilterThrows() throws {
    let first = try Self.ids(filter: "#red", size: 1)
    let next = try #require(first.next)

    #expect(throws: PageError.invalidCursor) { try Self.ids(filter: "#blue", size: 1, cursor: next) }
    #expect(throws: PageError.invalidCursor) { try Self.ids(filter: nil, size: 1, cursor: next) }
  }

  @Test func thePagesGiveEachItemOneTime() throws {
    var seen: [String] = []
    var cursor: String?
    repeat {
      let page = try Self.ids(filter: "note", size: 2, cursor: cursor)
      seen += page.ids
      cursor = page.next
    } while cursor != nil

    #expect(seen == ["a", "b", "c"])
  }

  @Test func theParentGivesItsNamedKeys() throws {
    let page = try SearchQuery.listPage(
      of: [Part(id: "p")], filter: "is:archived", order: nil,
      request: PageRequest(size: nil, cursor: nil), list: "parts", timeZone: .gmt,
      parent: { _ in SearchMetadata(["archived": true]) })

    #expect(page.items.map(\.id) == ["p"])
  }

  @Test func anEmptyFirstPageGivesTheKeysThatNoItemHas() throws {
    #expect(try Self.unknownKeys(filter: "error:x #red") == ["error"])
    #expect(try Self.unknownKeys(filter: "zeta:1 alpha:2") == ["alpha", "zeta"])
  }

  @Test func anEmptyPageWithKnownKeysGivesNoKey() throws {
    #expect(try Self.unknownKeys(filter: "#green") == [])
    #expect(try Self.unknownKeys(filter: "nothing") == [])
  }

  @Test func aPageWithItemsGivesNoKey() throws {
    #expect(try Self.unknownKeys(filter: "#red || error:x") == [])
  }

  @Test func noFilterGivesNoKey() throws {
    #expect(try Self.unknownKeys(filter: nil, items: []) == [])
  }

  @Test func aKeyOfAnItemInTheTrashIsKnown() throws {
    #expect(try Self.unknownKeys(filter: "#red trashed:false is:trashed not:trashed") == [])
  }

  @Test func aKeyFromTheParentIsKnown() throws {
    let page = try SearchQuery.listPage(
      of: [Part(id: "p")], filter: "is:archived owner:x", order: nil,
      request: PageRequest(size: nil, cursor: nil), list: "parts", timeZone: .gmt,
      parent: { _ in SearchMetadata(["archived": true]) })

    #expect(page.items.isEmpty)
    #expect(page.unknownKeys == ["owner"])
  }
}
