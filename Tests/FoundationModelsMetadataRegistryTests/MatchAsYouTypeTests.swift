import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// The rule "Match as you type" of a list filter (QUERY.md): the last plain
/// word of the query also passes as the start of a word.
@Suite struct MatchAsYouTypeTests {
  /// An item with a name and a body.
  struct Item: SearchableMetadata {
    let id: String
    let name: String
    let body: String

    func renderBlock() -> String { body }
    var searchMetadata: SearchMetadata {
      SearchMetadata([SearchMetadata.Key.name: .text(name), SearchMetadata.Key.tags: ["bug"]])
    }
  }

  /// The item of each test: a ULID id, the name "Code review", the tag
  /// `bug`, and a body.
  static let review = Item(
    id: "01kexample0000000000000000", name: "Code review", body: "Each bug fixes a follow-up parser")

  /// Whether the item passes a filter.
  static func passes(_ text: String) throws -> Bool {
    try SearchQuery.gmt(text).matches(review)
  }

  @Test(arguments: [
    "rev", "REV", "code rev", "bug fix", "par", "zzz || rev", "follow-u", "#bug rev", "rev (", "#bug (re",
  ])
  func theLastPlainWordPassesAsTheStartOfAWord(text: String) throws {
    #expect(try Self.passes(text))
  }

  @Test(arguments: [
    "rev code",  // an earlier word is a whole word
    "-review rev",  // the last word passes, but the not excludes the item
    "\"code rev\"",  // a word in a phrase is a whole word
    "rev #bug",  // the last term is not a plain word (the item has the tag)
    "01",  // the id is a whole word
    "01k",  // the id is a whole word
    "view",  // the start of a word, not a part of it
  ])
  func eachOtherWordIsAWholeWord(text: String) throws {
    #expect(try !Self.passes(text))
  }

  @Test func aNegatedLastWordExcludesOnlyTheWholeWord() throws {
    #expect(try Self.passes("code -rev"))
    #expect(try Self.passes("code -review") == false)
  }

  @Test func aDefaultQueryDoesNotTakeTheStartMatch() throws {
    let defaultQuery = try SearchQuery.gmt("rev")

    // The query has a term after the default term: a wrong place would give
    // the start match to `rev` of the default query.
    #expect(try !SearchQuery.gmt("code").matches(Self.review, defaultQuery: defaultQuery))
    #expect(try SearchQuery.gmt("code").matches(Self.review, defaultQuery: SearchQuery.gmt("review")))
  }

  @Test func aListPageFollowsTheTypedWordAfterTheDefaultNotTrashed() throws {
    let page = try SearchQuery.listPage(
      of: [Self.review], filter: "code rev", order: nil, request: PageRequest(size: nil, cursor: nil),
      list: "items")

    #expect(page.items.map(\.id) == [Self.review.id])
  }
}
