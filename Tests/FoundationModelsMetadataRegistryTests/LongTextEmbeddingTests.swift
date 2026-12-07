import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// The embed of a text that is longer than the token limit of the embedder.
@Suite struct LongTextEmbeddingTests {
  /// An embedder with a token limit, where one word is one token. A text with
  /// the word `needle` has the vector of `query`, and each other text has a
  /// different one.
  struct LimitedEmbedder: PooledEmbedding {
    static let needle: [Float] = [1, 0]
    static let other: [Float] = [0, 1]
    /// The vector of the text `opposite`: no other text is near it.
    static let opposite: [Float] = [0, -1]
    static let query = "zzz"

    var limit: Int?
    var canCount = true
    let counter = EmbedCallCounter()

    func embed(texts: [String]) async throws -> [[Float]] {
      counter.record(texts)
      return texts.map {
        if $0 == "opposite" { return Self.opposite }
        return $0.contains("needle") || $0 == Self.query ? Self.needle : Self.other
      }
    }

    func tokenLimit() async throws -> Int? { limit }

    func tokenCounts(of texts: [String]) async throws -> [Int] {
      canCount ? texts.map { $0.split(whereSeparator: \.isWhitespace).count } : []
    }
  }

  static let paragraphs = ["one two three\n\n", "four five six\n\n", "seven the needle"]
  static let longText = paragraphs.joined()
  static let limit = 3

  private func index(_ text: String, _ embedder: LimitedEmbedder) async -> MetadataIndex<
    StoredItem
  > {
    await MetadataIndex.build(items: [StoredItem(id: "long", block: text)], embedder: embedder)
  }

  @Test func eachPartOfALongTextIsEmbedded() async {
    let embedder = LimitedEmbedder(limit: Self.limit)
    let index = await index(Self.longText, embedder)

    #expect(embedder.counter.batches == [Self.paragraphs])
    let parts = index.parts(forID: "long")
    #expect(
      parts.map(\.vector) == [LimitedEmbedder.other, LimitedEmbedder.other, LimitedEmbedder.needle])
    #expect(parts.first?.range.lowerBound == 0)
    #expect(parts.last?.range.upperBound == Self.longText.utf8.count)
    #expect(zip(parts, parts.dropFirst()).allSatisfy { $0.range.upperBound == $1.range.lowerBound })
  }

  @Test func aQueryThatMatchesOnlyTheLastPartFindsTheItemOneTime() async throws {
    let items = [
      StoredItem(id: "short", block: "alpha"), StoredItem(id: "long", block: Self.longText),
    ]
    // No keyword signal finds the item: the query has no word and no trigram
    // of the catalog.
    let embedder = LimitedEmbedder(limit: Self.limit)
    let searcher = MetadataSearcher(items: items, mode: .retrieval, embedder: embedder)
    await searcher.waitForEmbeddings()
    let matches = try await searcher.matches(intent: LimitedEmbedder.query, limit: 5)

    #expect(matches.map(\.id) == ["long", "short"])
    #expect(matches.first?.rankSignals?.cosine == 1.0)
  }

  // MARK: - A long query

  /// Only the last part of the query means the item. The other item has no vector
  /// in common with a part of the query, and no keyword signal is in use.
  @Test func aQueryWhoseLastPartMeansAnItemFindsTheItem() async throws {
    let items = [
      StoredItem(id: "opposite", block: "opposite"), StoredItem(id: "target", block: "the needle"),
    ]
    let embedder = LimitedEmbedder(limit: Self.limit)
    let searcher = MetadataSearcher(
      items: items, mode: .retrieval, signals: [.cosine], embedder: embedder)
    await searcher.waitForEmbeddings()
    let parts = ["q1 q2 q3 ", "q4 q5 q6 ", "q7 needle"]

    let matches = try await searcher.matches(intent: parts.joined(), limit: 5)

    #expect(embedder.counter.batches.last == parts)
    #expect(embedder.counter.batches.count == 2)
    #expect(matches.map(\.id) == ["target", "opposite"])
    #expect(matches.map { $0.rankSignals?.cosine } == [1.0, 0.0])
  }

  @Test func aQueryInTheLimitIsOneText() async throws {
    let embedder = LimitedEmbedder(limit: Self.limit)
    let searcher = MetadataSearcher(
      items: [StoredItem(id: "a", block: "alpha")], mode: .retrieval, embedder: embedder)
    await searcher.waitForEmbeddings()

    _ = try await searcher.matches(intent: "one two three", limit: 5)

    #expect(embedder.counter.batches == [["alpha"], ["one two three"]])
  }

  @Test func anEmbedderWithNoKnownLimitGetsTheWholeQueryAndIsReportedOneTime() async throws {
    let recorder = DiagnosticRecorder()
    let embedder = LimitedEmbedder(limit: nil)
    let searcher = MetadataSearcher(
      items: [StoredItem(id: "a", block: "alpha")], mode: .retrieval, embedder: embedder,
      onDiagnostic: { recorder.record($0) })
    await searcher.waitForEmbeddings()

    _ = try await searcher.matches(intent: Self.longText, limit: 5)
    _ = try await searcher.matches(intent: Self.longText, limit: 5)

    #expect(embedder.counter.batches == [["alpha"], [Self.longText], [Self.longText]])
    #expect(recorder.diagnostics.filter { $0 == .embeddingTokenLimitUnknown }.count == 1)
  }

  @Test("the part sizes follow the limit", arguments: [(3, 3), (6, 2), (9, 1), (nil, 1)])
  func partCount(limit: Int?, expected: Int) async {
    let index = await index(Self.longText, LimitedEmbedder(limit: limit))
    #expect(index.parts(forID: "long").count == expected)
  }

  @Test func anEmbedderThatCannotCountGetsTheWholeText() async {
    let embedder = LimitedEmbedder(limit: Self.limit, canCount: false)
    _ = await index(Self.longText, embedder)
    #expect(embedder.counter.batches == [[Self.longText]])
  }

  /// More items than one embed chunk and a later update: the report comes one
  /// time, for an embedder with no limit and for one that cannot count.
  @Test(arguments: [
    LimitedEmbedder(limit: nil), LimitedEmbedder(limit: limit, canCount: false),
  ])
  func anUnknownTokenLimitIsReportedOneTime(embedder: LimitedEmbedder) async {
    let recorder = DiagnosticRecorder()
    let searcher = MetadataSearcher(
      items: [StoredItem](), mode: .retrieval, embedder: embedder,
      onDiagnostic: { recorder.record($0) })
    let count = MetadataSearcher<StoredItem>.embedChunkSize + 1
    await searcher.update(items: (0..<count).map { StoredItem(id: "\($0)", block: "text \($0)") })
    await searcher.waitForEmbeddings()
    await searcher.update(upserting: [StoredItem(id: "late", block: "late text")])
    await searcher.waitForEmbeddings()

    #expect(recorder.diagnostics.filter { $0 == .embeddingTokenLimitUnknown }.count == 1)
  }

  /// An embedder that gives one token count, also for more texts.
  struct ShortCountEmbedder: PooledEmbedding {
    let counter = EmbedCallCounter()

    func embed(texts: [String]) async throws -> [[Float]] {
      counter.record(texts)
      return texts.map { _ in [1, 0] }
    }

    func tokenLimit() async throws -> Int? { limit }

    func tokenCounts(of texts: [String]) async throws -> [Int] { [1] }
  }

  @Test func aMissingTokenCountIsAFailedEmbedAndNotAnUnknownLimit() async {
    let recorder = DiagnosticRecorder()
    let embedder = ShortCountEmbedder()
    let index = await MetadataIndex.build(
      items: [StoredItem(id: "a", block: "one"), StoredItem(id: "b", block: "two")],
      embedder: embedder, onDiagnostic: { recorder.record($0) })

    #expect(!index.hasEmbeddings)
    #expect(embedder.counter.batches.isEmpty)
    #expect(!recorder.diagnostics.contains(.embeddingTokenLimitUnknown))
  }

  @Test func aKnownTokenLimitIsNotReported() async {
    let recorder = DiagnosticRecorder()
    _ = await MetadataIndex.build(
      items: [StoredItem(id: "long", block: Self.longText)],
      embedder: LimitedEmbedder(limit: Self.limit), onDiagnostic: { recorder.record($0) })

    #expect(recorder.diagnostics.isEmpty)
  }

  @Test func aChangeEmbedsOnlyTheChangedPart() async {
    let embedder = LimitedEmbedder(limit: Self.limit)
    let before = await index(Self.longText, embedder)
    let changed = Self.paragraphs[0] + "four needle six\n\n" + Self.paragraphs[2]
    let after = await MetadataIndex.build(
      items: [StoredItem(id: "long", block: changed)], embedder: embedder, previous: before)

    #expect(embedder.counter.batches == [Self.paragraphs, ["four needle six\n\n"]])
    #expect(
      after.parts(forID: "long").map(\.vector)
        == [LimitedEmbedder.other, LimitedEmbedder.needle, LimitedEmbedder.needle])
  }

  @Test func theStoredCatalogKeepsThePartsAndEmbedsNothingAtTheNextStart() async throws {
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent("LongTextEmbeddingTests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    let persistence = CatalogPersistence(folder: folder, embeddingModelID: "limited")
    let first = await MetadataSearcher<StoredItem>(
      persistence: persistence, mode: .retrieval, embedder: LimitedEmbedder(limit: Self.limit))
    await first.update(items: [StoredItem(id: "long", block: Self.longText)])
    await first.waitForSaves()

    let embedder = LimitedEmbedder(limit: Self.limit)
    let second = await MetadataSearcher<StoredItem>(
      persistence: persistence, mode: .retrieval, embedder: embedder)
    #expect(await second.index.parts(forID: "long") == (await first.index.parts(forID: "long")))
    #expect(await second.index.parts(forID: "long").count == Self.paragraphs.count)
    #expect(embedder.counter.batches.isEmpty)
  }

  /// An item that a stored catalog can hold.
  struct StoredItem: SearchableMetadata, Codable {
    let id: String
    let block: String

    func renderBlock() -> String { block }
  }
}
