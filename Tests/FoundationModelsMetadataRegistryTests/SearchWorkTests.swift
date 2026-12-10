import Testing

@_spi(Measurement) @testable import FoundationModelsMetadataRegistry

/// The work of a search, counted with no clock (card 01M9FZAGF4NW01C7KKCQ9MPT0D):
/// it does not grow with the count of hits or of query words, and the default
/// `not:trashed` tests only the items in the Trash. The counts are the same on
/// each Mac, so these tests fail when the work comes back.
@Suite struct SearchWorkTests {
  /// The count of items of the catalog.
  static let itemCount = 600

  /// The count of the items in the Trash: each `trashStep`-th item.
  static let trashStep = 200

  /// A catalog with ids in the form of the scale corpus (`session-<n>/<m>`),
  /// each with the words of the queries, and some items in the Trash.
  static func searcher() -> MetadataSearcher<QueryItem> {
    let items = (0..<itemCount).map { number in
      QueryItem(
        "session-\(number / 20)/\(number % 20)", "note alpha beta gamma delta \(number)",
        number % trashStep == 0 ? [SearchMetadata.Key.trashed: true] : [:])
    }
    return MetadataSearcher(items: items, mode: .retrieval, signals: [.bm25, .trigram])
  }

  /// Queries of one to four words that find each item and no id.
  static let queries = ["alpha", "alpha beta", "alpha beta gamma", "alpha beta gamma delta"]

  @Test(arguments: queries, [10, itemCount])
  func noIDIsTokenizedForAQueryThatCannotFindIt(query: String, limit: Int) async throws {
    let work = try await Self.searcher().searchWork(query: .gmt(query), limit: limit)

    #expect(work.idTrigramSets == 0)
  }

  @Test func eachIDThatAQueryCanFindIsTokenizedOneTime() async throws {
    let limit = 10
    let work = try await Self.searcher().searchWork(query: .gmt("session"), limit: limit)

    #expect(work.idTrigramSets == limit)
  }

  @Test(arguments: queries)
  func theDefaultTestsOnlyTheItemsInTheTrash(query: String) async throws {
    let work = try await Self.searcher().searchWork(query: .gmt(query), limit: 10)

    #expect(work.trashTests == Self.itemCount / Self.trashStep)
  }

  @Test func anotherFilterTestsOnlyTheItemsInTheTrashForTheDefault() async throws {
    let work = try await Self.searcher().searchWork(query: .gmt("alpha not:archived"), limit: 10)

    #expect(work.trashTests == Self.itemCount / Self.trashStep)
  }

  @Test func eachItemIsTestedWhenTheItemsTakeTheKeyFromTheirParents() async throws {
    let searcher = TrashDefaultTests.InheritingItem.searcher()

    let work = try await searcher.searchWork(query: .gmt("note"), limit: 10)

    #expect(work.trashTests == TrashDefaultTests.InheritingItem.items.count)
  }
}
