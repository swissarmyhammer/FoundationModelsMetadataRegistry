import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// Each signal reads the kind of text that it is good on (`QUERY.md`, "Short
/// metadata and long text").
@Suite struct ShortAndLongTextTests {
  /// An item with short metadata, a description and a body.
  struct TextItem: SearchableMetadata {
    let id: String
    var values: [String: MetadataValue] = [:]
    var body: String?

    func renderBlock() -> String { "id: \(id)" + (body.map { "\n\($0)" } ?? "") }
    func renderBody(from _: String) -> String? { body }
    var searchMetadata: SearchMetadata { SearchMetadata(values) }
  }

  static func searcher(_ items: [TextItem], _ embedder: (any PooledEmbedding)? = nil)
    -> MetadataSearcher<TextItem>
  {
    MetadataSearcher(items: items, mode: .retrieval, embedder: embedder, onDiagnostic: { _ in })
  }

  static func signals(_ query: String, _ item: TextItem) async throws -> Signals? {
    try await searcher([item]).matches(intent: query, limit: 1).first?.rankSignals
  }

  // MARK: - Which signal reads which text

  @Test(arguments: [
    TextItem(id: "deploy"), TextItem(id: "x", values: ["name": "deploy"]),
    TextItem(id: "x", values: ["tags": ["other", "deploy"]]),
    TextItem(id: "x", values: [SearchMetadata.Key.aliases: ["deploy"]]),
    TextItem(id: "x", values: ["layer": "deploy"]),
  ])
  func theTrigramSignalReadsEachShortTextAlone(item: TextItem) async throws {
    let signals = try #require(try await Self.signals("deploy", item))

    #expect(signals.trigram == 1.0)
    #expect(signals.bm25 == 0.0)
  }

  @Test(arguments: [
    TextItem(id: "x", values: ["description": "deploy the service"]),
    TextItem(id: "x", body: "deploy the service"),
  ])
  func bm25ReadsTheDescriptionAndTheBody(item: TextItem) async throws {
    let signals = try #require(try await Self.signals("deploy", item))

    #expect(signals.trigram == 0.0)
    #expect(signals.bm25 > 0.0)
  }

  @Test func theLongTextHasTheDescriptionOneTime() {
    let description: [String: MetadataValue] = ["description": "what it does"]
    #expect(
      TextItem(id: "x", values: description, body: "the steps").longText(from: "")
        == "what it does\n\nthe steps")
    #expect(
      TextItem(id: "x", values: description, body: "what it does, in steps").longText(from: "")
        == "what it does, in steps")
    #expect(TextItem(id: "x").longText(from: "id: x").isEmpty)
  }

  /// FoundationModelsMultitool found this problem: over a long text, the trigram
  /// signal ranks by the size of the text. It put `shell.getLines` before
  /// `shell.execute` for "terminal run command". The texts here are made for
  /// this test, and the first expectation shows that they have the problem.
  @Test func theSizeOfALongTextDoesNotGiveATrigramRank() async throws {
    let filler = (0..<200).map { "detail\($0)" }.joined(separator: " ")
    let runnerBody = "Run a command in the terminal. \(filler)"
    let readerBody = "Get the lines of a terminal command."
    let query = "terminal run command"
    #expect(
      Trigram.dice(query: query, target: readerBody)
        > Trigram.dice(query: query, target: runnerBody))

    let searcher = Self.searcher([
      TextItem(id: "shell.getLines", body: readerBody),
      TextItem(id: "shell.execute", body: runnerBody),
    ])
    let matches = try await searcher.matches(intent: query, limit: 2)

    #expect(matches.map(\.id) == ["shell.execute", "shell.getLines"])
    for match in matches {
      #expect(match.rankSignals?.trigram == ShortTextMatch(query: query).score(of: match.id))
    }
  }

  // MARK: - The fusion

  /// The item with only short metadata is in one list, and each other item is
  /// in up to three. It must not be behind them for its own name.
  @Test func anItemWithNoLongTextIsNotBehindItemsInMoreLists() async throws {
    let long = (0..<5).map { number in
      TextItem(
        id: "item\(number)", values: ["name": .text("release note \(number)")],
        body: "a release note about the release \(number)")
    }
    let short = TextItem(id: "short", values: ["name": "release notes"])
    let searcher = Self.searcher(long + [short], FakeEmbedder())

    await searcher.waitForEmbeddings()
    let page = try await searcher.search(query: .gmt("release notes"), limit: 6, snippetLength: nil)

    // The first item of the long lists can have the same value, and it is
    // earlier in the catalog.
    let firstIDs = page.hits.prefix(2).map { $0.id }
    #expect(firstIDs.contains("short"))
  }

  /// FoundationModelsRules found this problem: `main` and `keychain` share the
  /// letters `ain`, and the id was before the text that has each word. A shared
  /// trigram does not find a short text now (`ShortTextMatch`).
  @Test(arguments: ["main branch", "main"])
  func anItemWithEachWordIsBeforeAnItemThatSharesOnlyLetters(query: String) async throws {
    let searcher = Self.searcher([
      TextItem(id: "builtin:keychain-access", body: "Never read a password of the user."),
      TextItem(id: "user:no-push", body: "Never push to the main branch."),
    ])

    let page = try await searcher.search(query: .gmt(query), limit: 2, snippetLength: nil)

    #expect(page.hits.map(\.id) == ["user:no-push"])
  }

  /// Only "zero" and "above zero" are different. The deprecated weights go
  /// through this function.
  @Test(arguments: [
    (SignalWeights(), SearchSignal.all),
    (SignalWeights(bm25: 0.1, trigram: 0, cosine: 7), Set<SearchSignal>([.bm25, .cosine])),
    (SignalWeights(bm25: 0, trigram: 0.7, cosine: 0), Set<SearchSignal>([.trigram])),
  ])
  func aWeightAboveZeroMeansInUse(weights: SignalWeights, expected: Set<SearchSignal>) {
    #expect(SearchSignal.inUse(weights) == expected)
  }

  // MARK: - The embed

  @Test func onlyTheLongTextIsEmbedded() async throws {
    let embedder = FakeEmbedder()
    let items = [
      TextItem(
        id: "both", values: ["tags": ["red"], "description": "what it does"], body: "the steps"),
      TextItem(id: "short", values: ["name": "a name", "tags": ["blue"]]),
    ]
    let searcher = Self.searcher([], embedder)
    await searcher.update(items: items)
    await searcher.waitForEmbeddings()

    #expect(embedder.embeddedBatches == [["what it does\n\nthe steps"]])
    #expect(await searcher.index.pendingEmbeddingCount == 0)

    await searcher.update(upserting: [TextItem(id: "both")])
    #expect(await searcher.index.countOfTextsToEmbed == 0)
    #expect(await searcher.index.pendingEmbeddingCount == 0)
    await searcher.update(items: [])
    #expect(await searcher.index.countOfTextsToEmbed == 0)
  }

  @Test func aCatalogWithNoLongTextReportsNoMissingEmbedding() async throws {
    let recorder = DiagnosticRecorder()
    let searcher = MetadataSearcher(
      items: [TextItem(id: "deploy")], mode: .retrieval, embedder: FakeEmbedder(),
      onDiagnostic: { recorder.record($0) })

    let page = try await searcher.search(query: .gmt("deploy"), limit: 1, snippetLength: nil)

    #expect(page.hits.map(\.id) == ["deploy"])
    #expect(recorder.diagnostics.isEmpty)
  }

  // MARK: - The word tests

  @Test(arguments: [
    ("-blue", ["both"]), ("-steps", ["short"]), ("\"a name\"", ["short"]), ("-name", ["both"]),
  ])
  func aWordTestReadsTheTwoKindsOfText(query: String, expected: [String]) async throws {
    let items = [
      TextItem(id: "both", values: ["tags": ["red"]], body: "the steps"),
      TextItem(id: "short", values: ["name": "a name", "tags": ["blue"]]),
    ]
    let page = try await Self.searcher(items).search(
      query: .gmt(query), limit: 2, snippetLength: nil)

    #expect(page.hits.map(\.id) == expected)
    #expect(try items.filter { try SearchQuery.gmt(query).matches($0) }.map(\.id) == expected)
  }

  // MARK: - The snippet

  @Test func aSnippetWithNoWordOfTheQueryShowsTheBestPart() async throws {
    let embedder = LongTextEmbeddingTests.LimitedEmbedder(limit: LongTextEmbeddingTests.limit)
    let searcher = Self.searcher(
      [TextItem(id: "long", body: LongTextEmbeddingTests.longText)], embedder)

    await searcher.waitForEmbeddings()
    let page = try await searcher.search(
      query: .gmt(LongTextEmbeddingTests.LimitedEmbedder.query), limit: 1, snippetLength: 16)

    #expect(page.hits.first?.snippet?.text == LongTextEmbeddingTests.paragraphs[2])
    #expect(page.hits.first?.snippet?.ranges == [])
  }

  @Test func theSnippetOfAnItemWithNoLongTextShowsItsBlock() async throws {
    let page = try await Self.searcher([TextItem(id: "deploy")]).search(
      query: .gmt("deploy"), limit: 1, snippetLength: 50)

    #expect(page.hits.first?.snippet?.text == "id: deploy")
  }
}
