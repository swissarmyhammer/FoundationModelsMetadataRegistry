// The measurement of the query prefix and the document prefix of an embedder
// (card 01M96V89PQHKKF6CD47QYQDB2K).
//
// The registry calls only `PooledEmbedding.embed(texts:)`, for the items and for
// the query, so a model that wants a prefix gets none. This benchmark embeds the
// labeled catalog of `BenchmarkSupport` and its intents in each condition of
// `PrefixCondition`, and measures two rankings:
//
// - "cosine": the order of the cosine of the query vector and the item vectors
//   only;
// - "search": the full `.retrieval` search of the registry (BM25, cosine and
//   trigram). The prefixes come from `PrefixingEmbedder`, so the registry does
//   not change.
//
// For each kind of intent with a target, it gives the mean reciprocal rank and
// the part of the targets in the first 5. An off-topic intent has no target, so
// it is not in the result.
//
//     swift run -c release --package-path Benchmarks PrefixBenchmark \
//       --output <folder> [--embedder <model ref>] [--signals bm25,trigram,cosine]
//
// `--signals` gives the signals of the search, separated by commas. The default
// is each signal. A run with a part of the signals shows which signal gives a
// rank (card 01M9B0T8RX6H2K5AMBXN2FSHAF, the paraphrase rank).
//
// The default embedder is the embedder of the hosts,
// `EmbedderPrefixes.hostDefaultModelRef`. The run loads the model of
// `--embedder` (from the Hugging Face cache, or with a download). Each model ref
// must be in `EmbedderPrefixes.byModelRef`.

import BenchmarkSupport
import Foundation
import FoundationModelsExtras
import FoundationModelsMetadataRegistry

/// The count of first ranks in which a target counts as found.
let cutoff = BenchmarkConfiguration.limit

/// The value after `name` in the command line, or `nil`.
func argument(_ name: String) -> String? {
  let arguments = CommandLine.arguments
  guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else {
    return nil
  }
  return arguments[index + 1]
}

/// The cosine of two vectors, or 0 when a vector is zero or the sizes are not
/// equal.
func cosine(_ first: [Float], _ second: [Float]) -> Double {
  guard first.count == second.count else { return 0 }
  var dot: Double = 0
  var firstNorm: Double = 0
  var secondNorm: Double = 0
  for (a, b) in zip(first, second) {
    dot += Double(a) * Double(b)
    firstNorm += Double(a) * Double(a)
    secondNorm += Double(b) * Double(b)
  }
  guard firstNorm > 0, secondNorm > 0 else { return 0 }
  return dot / (firstNorm.squareRoot() * secondNorm.squareRoot())
}

/// The ids in the order of their cosine with `query`, the best first. Of two
/// equal cosines, the smaller id comes first.
///
/// - Parameters:
///   - query: the vector of the query.
///   - ids: the ids of the items.
///   - vectors: the vector of each item, in the order of `ids`.
/// - Returns: the ordered ids.
func cosineOrder(of query: [Float], ids: [String], vectors: [[Float]]) -> [String] {
  let scored: [(id: String, score: Double)] = zip(ids, vectors).map { id, vector in
    (id: id, score: cosine(query, vector))
  }
  let sorted = scored.sorted { first, second in
    first.score != second.score ? first.score > second.score : first.id < second.id
  }
  return sorted.map(\.id)
}

/// The result of one ranking for one kind of intent.
struct KindResult: Codable {
  let kind: String
  let intentCount: Int
  let meanReciprocalRank: Double
  let partOfTargetsInFirst5: Double
}

/// The result of one condition.
struct ConditionResult: Codable {
  let condition: String
  let queryPrefix: String
  let documentPrefix: String
  let cosine: [KindResult]
  let search: [KindResult]
  /// Whether the registry embedded each intent text with no change, so the
  /// prefix went before the text of the intent.
  let searchEmbeddedTheIntentTexts: Bool
  /// The count of texts that the registry embedded as documents before the
  /// first query. At least the count of the items, or the search ranked with
  /// no vector for some items.
  let searchEmbeddedDocuments: Int
  /// The count of item texts with the document prefix that are longer than the
  /// token limit, or `nil` when the model gives no limit or no count.
  let itemsOverTokenLimit: Int?
  /// The count of intent texts with the query prefix that are longer than the
  /// token limit, or `nil` when the model gives no limit or no count.
  let intentsOverTokenLimit: Int?
}

/// The results of each kind of intent, from the ranked ids of each intent.
func kindResults(_ ranked: [(intent: LabeledIntent, ids: [String])]) -> [KindResult] {
  LabeledIntent.Kind.allCases.compactMap { kind in
    let rows = ranked.filter { $0.intent.kind == kind && !$0.intent.relevantIDs.isEmpty }
    guard !rows.isEmpty else { return nil }
    let reciprocal = rows.map {
      RankingMetrics.reciprocalRank(ranked: $0.ids, relevant: $0.intent.relevantIDs)
    }
    let found = rows.map {
      RankingMetrics.recall(at: cutoff, ranked: $0.ids, relevant: $0.intent.relevantIDs)
    }
    return KindResult(
      kind: kind.rawValue, intentCount: rows.count,
      meanReciprocalRank: RankingMetrics.mean(reciprocal) ?? 0,
      partOfTargetsInFirst5: RankingMetrics.mean(found) ?? 0)
  }
}

let embedderRef = argument("--embedder") ?? EmbedderPrefixes.hostDefaultModelRef
guard let output = argument("--output") else {
  log("usage: PrefixBenchmark --output <folder> [--embedder <model ref>]")
  exit(EXIT_FAILURE)
}
guard let prefixes = EmbedderPrefixes.byModelRef[embedderRef] else {
  log("error: no prefixes for \(embedderRef). Known: \(EmbedderPrefixes.byModelRef.keys.sorted())")
  exit(EXIT_FAILURE)
}

let loadAtStart = loadAverage()
let startDate = Date()
let items = BenchmarkCatalog.items
let intents = BenchmarkIntents.all
let base = prefixes.embedder(ref: embedderRef)
log("embedder: \(embedderRef), items: \(items.count), intents: \(intents.count)")

// The tokens of the prefixes, and the texts that the model cuts. The counts
// include the special tokens, so the count of the empty text is subtracted.
let tokenLimit = try await base.tokenLimit()
/// The tokens of `prefix` alone: its count less the count of the empty text,
/// or `nil` when the model gives no count.
func prefixTokenCount(_ prefix: String?) async throws -> Int? {
  guard let prefix else { return nil }
  let texts = ["", prefix]
  let counts = try await base.tokenCounts(of: texts)
  guard counts.count == texts.count, let empty = counts.first, let full = counts.last else {
    return nil
  }
  return full - empty
}
let prefixTokens: (query: Int?, document: Int?) = (
  try await prefixTokenCount(prefixes.query), try await prefixTokenCount(prefixes.document)
)

/// The count of texts longer than the token limit of the model, or `nil` when
/// the model gives no limit or no count.
func countOverLimit(_ texts: [String]) async throws -> Int? {
  guard let tokenLimit else { return nil }
  let counts = try await base.tokenCounts(of: texts)
  return counts.count == texts.count ? counts.filter { $0 > tokenLimit }.count : nil
}

/// The signals of the search: the value of `--signals`, or each signal.
let searchSignals: Set<SearchSignal> = try {
  guard let text = argument("--signals") else { return SearchSignal.all }
  return Set(
    try text.split(separator: ",").map { name in
      guard let signal = SearchSignal.allCases.first(where: { "\($0)" == name }) else {
        throw BenchmarkArgumentError(text: "unknown signal '\(name)'")
      }
      return signal
    })
}()

/// A wrong command line argument.
struct BenchmarkArgumentError: Error, CustomStringConvertible {
  /// What is wrong.
  let text: String

  var description: String { text }
}

var results: [ConditionResult] = []
for condition in PrefixCondition.conditions(for: prefixes) {
  let queryPrefix = condition.queryPrefix(of: prefixes)
  let documentPrefix = condition.documentPrefix(of: prefixes)

  // The cosine ranking: the vectors of the items and of the intents, with the
  // prefixes of the condition.
  let itemTexts = items.map { documentPrefix + $0.renderBlock() }
  let intentTexts = intents.map { queryPrefix + $0.text }
  let itemVectors = try await base.embed(texts: itemTexts)
  let intentVectors = try await base.embed(texts: intentTexts)
  let cosineRanked: [(intent: LabeledIntent, ids: [String])] = zip(intents, intentVectors).map {
    (intent: $0, ids: cosineOrder(of: $1, ids: items.map(\.id), vectors: itemVectors))
  }

  // The full search of the registry, with the same prefixes.
  let embedder = PrefixingEmbedder(
    base: base, documentPrefix: documentPrefix, queryPrefix: queryPrefix)
  // A searcher made with `items:` embeds its catalog only at its first search.
  // `update(items:)` starts the embed now, so that each item has its vector,
  // with the document prefix, before the first query.
  let searcher = MetadataSearcher<BenchmarkItem>(
    items: [], mode: .retrieval, signals: searchSignals, embedder: embedder)
  await searcher.update(items: items)
  await searcher.waitForEmbeddings()
  let embeddedDocumentCount = embedder.embeddedDocumentTexts.count
  embedder.startQueries()
  var searchRanked: [(intent: LabeledIntent, ids: [String])] = []
  for intent in intents {
    let page = try await searcher.search(
      query: SearchQuery(parsing: intent.text, timeZone: .gmt), limit: items.count,
      snippetLength: nil)
    searchRanked.append((intent, page.hits.map(\.id)))
  }
  let embeddedTheIntentTexts = Set(embedder.embeddedQueryTexts) == Set(intents.map(\.text))
  // The place of each paraphrase and multi-step target in the two rankings, and the
  // items before it in the search, for a reader of the log.
  for ((intent, searchIDs), (_, cosineIDs)) in zip(searchRanked, cosineRanked)
  where intent.kind == .paraphrase || intent.kind == .multiStep {
    for target in intent.relevantIDs.sorted() {
      let place = searchIDs.firstIndex(of: target).map { String($0 + 1) } ?? "-"
      let cosinePlace = cosineIDs.firstIndex(of: target).map { String($0 + 1) } ?? "-"
      let before = searchIDs.prefix { $0 != target }.prefix(cutoff).joined(separator: ", ")
      log("\(condition.rawValue) | \(intent.text) | \(target) | search \(place) | cosine \(cosinePlace) | before: \(before)")
    }
  }

  let result = ConditionResult(
    condition: condition.rawValue, queryPrefix: queryPrefix, documentPrefix: documentPrefix,
    cosine: kindResults(cosineRanked), search: kindResults(searchRanked),
    searchEmbeddedTheIntentTexts: embeddedTheIntentTexts,
    searchEmbeddedDocuments: embeddedDocumentCount,
    itemsOverTokenLimit: try await countOverLimit(itemTexts),
    intentsOverTokenLimit: try await countOverLimit(intentTexts))
  results.append(result)
  log("\(condition.rawValue): done")
}
let loadAtEnd = loadAverage()

// MARK: - Report

/// A load average as text.
func loadText(_ loads: [Double]) -> String {
  loads.map { String(format: "%.1f", $0) }.joined(separator: " / ")
}

var markdown = """
  # Prefix benchmark

  Date: \(ISO8601DateFormatter().string(from: startDate))
  Embedder: `\(embedderRef)` (\(prefixes.runtime.rawValue))
  Signals of the search: \(searchSignals.map { "\($0)" }.sorted().joined(separator: ", "))
  Prefixes from: \(prefixes.source)
  Token limit of the model: \(tokenLimit.map(String.init) ?? "not known"). Tokens of the \
  query prefix: \(prefixTokens.query.map(String.init) ?? "not known"); of the document \
  prefix: \(prefixTokens.document.map(String.init) ?? "none").
  Catalog: \(items.count) items, \(intents.count) intents (`BenchmarkSupport`). An off-topic \
  intent has no target, so it is not in the tables.
  Load average (1 / 5 / 15 min): start \(loadText(loadAtStart)), end \(loadText(loadAtEnd)).

  Each cell is: mean reciprocal rank / part of the targets in the first \(cutoff).

  """
for result in results {
  markdown += """

    ## \(result.condition)

    Query prefix: `\(result.queryPrefix.debugDescription)`. \
    Document prefix: `\(result.documentPrefix.debugDescription)`.
    The search embedded each intent text with no change: \
    \(result.searchEmbeddedTheIntentTexts ? "yes" : "NO"). Texts that the search embedded \
    as documents before the first query: \(result.searchEmbeddedDocuments) \
    (items: \(items.count)). Texts longer than the token \
    limit: \(result.itemsOverTokenLimit.map(String.init) ?? "not known") items, \
    \(result.intentsOverTokenLimit.map(String.init) ?? "not known") intents.

    | Kind | Intents | Cosine | Search |
    |---|---:|---:|---:|

    """
  for (cosineRow, searchRow) in zip(result.cosine, result.search) {
    markdown += String(
      format: "| %@ | %d | %.3f / %.2f | %.3f / %.2f |\n", cosineRow.kind, cosineRow.intentCount,
      cosineRow.meanReciprocalRank, cosineRow.partOfTargetsInFirst5, searchRow.meanReciprocalRank,
      searchRow.partOfTargetsInFirst5)
  }
}

/// The JSON of the report.
struct Report: Codable {
  let date: String
  let embedder: String
  let runtime: String
  let prefixSource: String
  let tokenLimit: Int?
  let queryPrefixTokens: Int?
  let documentPrefixTokens: Int?
  let itemCount: Int
  let intentCount: Int
  let loadAverageAtStart: [Double]
  let loadAverageAtEnd: [Double]
  let conditions: [ConditionResult]
}

let folder = URL(fileURLWithPath: output)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
try markdown.write(
  to: folder.appendingPathComponent("prefix-report.md"), atomically: true, encoding: .utf8)
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try encoder.encode(
  Report(
    date: ISO8601DateFormatter().string(from: startDate), embedder: embedderRef,
    runtime: prefixes.runtime.rawValue, prefixSource: prefixes.source, tokenLimit: tokenLimit,
    queryPrefixTokens: prefixTokens.query, documentPrefixTokens: prefixTokens.document, itemCount: items.count, intentCount: intents.count,
    loadAverageAtStart: loadAtStart, loadAverageAtEnd: loadAtEnd, conditions: results)
).write(to: folder.appendingPathComponent("prefix-report.json"))
log("\n" + markdown)
