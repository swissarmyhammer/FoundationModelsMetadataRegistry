import Foundation
import FoundationModelsExtras
import FoundationModelsMetadataRegistry
import Synchronization
import Testing

/// The most minutes that `LongTextRealModelTests` can take. A first run
/// downloads the model. The `@Suite` trait of a type cannot read a member of that
/// type, so this is a file constant.
private let longTextTimeLimitMinutes = 10

/// A text that is longer than the token limit of a real embedding model is
/// searched to its end.
///
/// The model is the Core ML model that TestudoApp uses. Its embedder cuts a text
/// that is longer than the limit, with no error. So this test fails when the
/// registry does not make the parts. The first run downloads the model.
@Suite(
  "A long text against a real embedding model", .timeLimit(.minutes(longTextTimeLimitMinutes)))
struct LongTextRealModelTests {
  struct Output: SearchableMetadata {
    let id: String
    let text: String

    func renderBlock() -> String { text }
  }

  /// The real embedder, with a record of the texts that it embeds.
  struct RecordingEmbedder: PooledEmbedding {
    final class Record: Sendable {
      let texts = Mutex<[String]>([])
    }

    let base: PooledEmbedder
    let record = Record()

    func embed(texts: [String]) async throws -> [[Float]] {
      record.texts.withLock { $0 += texts }
      return try await base.embed(texts: texts)
    }

    func tokenLimit() async throws -> Int? { try await base.tokenLimit() }

    func tokenCounts(of texts: [String]) async throws -> [Int] {
      try await base.tokenCounts(of: texts)
    }
  }

  static let model: ModelRef = "erjigit17/embeddinggemma-300m-ane-coreml"

  /// The paragraphs that fill a text. None of them is about the weather.
  static let filler = [
    "The compiler reads each source file and writes one object file.",
    "The linker joins the object files and reports a symbol that is absent.",
    "A test target runs after the build and prints the name of each test.",
    "The package manager keeps the checkouts of the dependencies in one folder.",
  ]

  /// The sentence at the end of one text only.
  static let lastSentence = "Reports the forecast of rain and temperature for a city."

  /// A paraphrase of `lastSentence` that shares no word with it.
  static let query = "Will it be sunny tomorrow in Paris?"

  /// A text of `filler` that has more than two times the tokens of the limit.
  static func longFiller(limit: Int, embedder: RecordingEmbedder) async throws -> String {
    var text = filler.joined(separator: "\n\n")
    while try #require(await embedder.tokenCounts(of: [text]).first) <= 2 * limit {
      text += "\n\n" + text
    }
    return text
  }

  @Test("a paraphrase of the last sentence of a long text finds the text")
  func theLastPartOfALongTextIsFound() async throws {
    let embedder = RecordingEmbedder(
      base: PooledEmbedder(ref: Self.model, pool: ModelPool(loader: CoreMLModelLoader())))
    let limit = try #require(try await embedder.tokenLimit())
    let filler = try await Self.longFiller(limit: limit, embedder: embedder)
    let target = filler + "\n\n" + Self.lastSentence
    let items = [
      Output(id: "long-without", text: filler),
      Output(id: "files", text: "Lists the files and folders in a directory."),
      Output(id: "email", text: "Sends an electronic mail message to a contact."),
      Output(id: "music", text: "Plays a song from the audio library."),
      Output(id: "long-with", text: target),
    ]
    let searcher = MetadataSearcher(
      items: items, mode: .retrieval, signals: [.cosine], embedder: embedder)

    await searcher.waitForEmbeddings()
    let embedded = embedder.record.texts.withLock { $0 }
    let page = try await searcher.search(
      query: SearchQuery(parsing: Self.query, timeZone: .gmt), limit: items.count,
      snippetLength: nil)

    // The catalog goes to the embedder in catalog order, so the parts of the
    // last item are the last texts, and together all parts are all texts.
    #expect(embedded.joined() == items.map(\.text).joined())
    #expect(embedded.filter { $0.contains(Self.lastSentence) }.count == 1)
    #expect(embedded.last?.hasSuffix(Self.lastSentence) == true)

    let counts = try await embedder.tokenCounts(of: embedded)
    #expect(counts.count == embedded.count)
    #expect(counts.allSatisfy { $0 <= limit }, "the limit is \(limit), the counts are \(counts)")

    #expect(page.hits.map(\.id).first == "long-with", "the ranking was \(page.hits.map(\.id))")
    #expect(page.hits.count == items.count)
  }

  @Test("the last sentence of a query that is longer than the limit finds its item")
  func theLastPartOfALongQueryIsFound() async throws {
    let embedder = RecordingEmbedder(
      base: PooledEmbedder(ref: Self.model, pool: ModelPool(loader: CoreMLModelLoader())))
    let limit = try #require(try await embedder.tokenLimit())
    let items = [
      Output(id: "files", text: "Lists the files and folders in a directory."),
      Output(id: "email", text: "Sends an electronic mail message to a contact."),
      Output(id: "weather", text: Self.lastSentence),
    ]
    let searcher = MetadataSearcher(
      items: items, mode: .retrieval, signals: [.cosine], embedder: embedder)
    await searcher.waitForEmbeddings()
    let query = try await Self.longFiller(limit: limit, embedder: embedder) + "\n\n" + Self.query

    let hits = try await searcher.search(
      query: SearchQuery(parsing: query, timeZone: .gmt), limit: items.count, snippetLength: nil
    ).hits

    let parts = embedder.record.texts.withLock { Array($0.dropFirst(items.count)) }
    let counts = try await embedder.tokenCounts(of: parts)
    #expect(parts.count > 1)
    #expect(counts.count == parts.count && counts.allSatisfy { $0 <= limit })
    #expect(parts.last?.hasSuffix(Self.query) == true)
    #expect(hits.map(\.id).first == "weather", "the ranking was \(hits.map(\.id))")
  }
}
