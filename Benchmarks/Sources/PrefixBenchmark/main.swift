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
// the part of the targets in the first 5 (row B1: in the first "domain size"). The
// mean reciprocal rank has one value for each query: `1 / place` of its target
// with the best place (`RankingMetrics.reciprocalRank`). An off-topic intent has
// no target, so it is not in the result. The derived sets of `BenchmarkProbes`
// (the typo set, the common-word probes and the sets A, B and C) have rows of
// their own.
//
//     swift run -c release --package-path Benchmarks PrefixBenchmark \
//       --output <folder> [--embedder <model ref>] [--signals bm25,trigram,cosine]
//
// `--explain <file>` writes the facts of `MetadataSearcher.explainRetrieval(query:)`
// (`ExplanationTable`) for each query of the rows of `--explain-rows` whose first
// hit is not a target: each item before the best target, in each condition. The
// value of `--explain-rows` is a list of row names or starts of row names,
// separated by commas; the default is `A1,A2` (set A, card 01M9EANVKNS5TMAX3QH43PW642).
//
// `--signals` gives the signals of the search, separated by commas. The default
// is each signal. A run with a part of the signals shows which signal gives a
// rank (card 01M9B0T8RX6H2K5AMBXN2FSHAF, the paraphrase rank).
//
// The default embedder is the embedder of the hosts,
// `EmbedderPrefixes.hostDefaultModelRef`. The run loads the model of
// `--embedder` (from the Hugging Face cache, or with a download). Each model ref
// must be in `EmbedderPrefixes.byModelRef`.

@_spi(Measurement) import BenchmarkSupport
import Foundation
import FoundationModelsExtras
@_spi(Measurement) import FoundationModelsMetadataRegistry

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

/// The result of one ranking for one row of queries (`Query.row`).
struct KindResult: Codable {
  let kind: String
  /// The catalog of the queries (`CatalogVariant`).
  let catalog: String
  let intentCount: Int
  /// The mean over the queries of the reciprocal rank of the first target
  /// (`RankingMetrics.reciprocalRank`): one value for each query, from the target
  /// with the best place. `nil` for a cosine row of the catalog with no long text,
  /// which has no vector.
  let meanReciprocalRank: Double?
  /// The mean over the queries of the part of the targets in the first `recallAt`
  /// places (`RankingMetrics.recall`). `nil` as `meanReciprocalRank`.
  let recall: Double?
  /// The cut of `recall`: `cutoff`, or "domain size" for set B1.
  let recallAt: String

  /// Writes each key, and `null` for a value that is `nil`, so that a reader of the
  /// JSON sees that the row has no value (the markdown shows "-").
  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(kind, forKey: .kind)
    try container.encode(catalog, forKey: .catalog)
    try container.encode(intentCount, forKey: .intentCount)
    try container.encode(meanReciprocalRank, forKey: .meanReciprocalRank)
    try container.encode(recall, forKey: .recall)
    try container.encode(recallAt, forKey: .recallAt)
  }
}

/// A catalog of the run: the labeled catalog, or one of its variants.
enum CatalogVariant: String, CaseIterable, Codable {
  /// The labeled catalog (`BenchmarkCatalog`).
  case plain = "plain"
  /// Set B: each item also has the metadata value of its domain, under the key
  /// `BenchmarkProbes.domainKey`, a short text.
  case domain = "domain value"
  /// Set C: no item has a long text (`renderBody` gives `nil`), so only the
  /// trigram signal reads the catalog.
  case noLongText = "no long text"
}

/// One item of a catalog variant: a labeled item with the change of the variant.
struct VariantItem: SearchableMetadata {
  /// The labeled item.
  let item: BenchmarkItem

  /// The variant.
  let variant: CatalogVariant

  var id: String { item.id }

  func renderBlock() -> String {
    item.block
  }

  var searchMetadata: SearchMetadata {
    variant == .domain
      ? SearchMetadata([BenchmarkProbes.domainKey: .text(item.domain.rawValue)]) : SearchMetadata()
  }

  func renderBody(from block: String) -> String? {
    variant == .noLongText ? nil : block
  }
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
  /// The count of query texts (the intents and the derived queries) with the
  /// query prefix that are longer than the token limit, or `nil` when the model
  /// gives no limit or no count.
  let intentsOverTokenLimit: Int?
  /// The largest difference of the cosine of a labeled intent and an item: the
  /// vector of the intent from the batch of the labeled intents (the cosine
  /// ranking, as before the derived sets) against its vector from one batch of
  /// all query texts. 0 when the batch does not change the vectors.
  let cosineDifferenceInOneBatch: Double
}

/// One query of the run: a labeled intent, the row of the table that it counts
/// in, and the catalog that it searches.
struct Query {
  /// The name of the row of the table.
  let row: String

  /// The intent: its text, its targets and its kind.
  let intent: LabeledIntent

  /// The catalog that the query searches.
  var catalog: CatalogVariant = .plain

  /// Whether the recall cut is the count of the targets (set B1), not `cutoff`.
  var recallAtTargetCount = false

  /// Whether the log has the place of each target: each query but a lexical
  /// intent of the plain catalog, as before the derived sets.
  var isLogged: Bool { row != LabeledIntent.Kind.lexical.rawValue || catalog != .plain }
}

/// The results of each row (`Query.row`), from the ranked ids of each query, in
/// the order of the sets and then of the kinds.
///
/// - Parameters:
///   - ranked: the ranked ids of each query.
///   - hasNoValue: whether a catalog gives no value in this ranking: the cosine
///     ranking of the catalog with no long text.
/// - Returns: the result of each row.
func kindResults(
  _ ranked: [(query: Query, ids: [String])], hasNoValue: (CatalogVariant) -> Bool = { _ in false }
) -> [KindResult] {
  let rows = ranked.map(\.query.row).reduce(into: [String]()) {
    if !$0.contains($1) { $0.append($1) }
  }
  return rows.compactMap { row in
    let rows = ranked.filter { $0.query.row == row && !$0.query.intent.relevantIDs.isEmpty }
    guard let first = rows.first else { return nil }
    let reciprocal = rows.map {
      RankingMetrics.reciprocalRank(ranked: $0.ids, relevant: $0.query.intent.relevantIDs)
    }
    let found = rows.map {
      let relevant = $0.query.intent.relevantIDs
      return RankingMetrics.recall(
        at: $0.query.recallAtTargetCount ? relevant.count : cutoff, ranked: $0.ids,
        relevant: relevant)
    }
    let isEmpty = hasNoValue(first.query.catalog)
    return KindResult(
      kind: row, catalog: first.query.catalog.rawValue, intentCount: rows.count,
      meanReciprocalRank: isEmpty ? nil : RankingMetrics.mean(reciprocal) ?? 0,
      recall: isEmpty ? nil : RankingMetrics.mean(found) ?? 0,
      recallAt: first.query.recallAtTargetCount ? "domain size" : String(cutoff))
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

/// The queries of set C, by source and then by the count of letters cut.
let sortedPartials = BenchmarkProbes.partialQueries.sorted {
  ($0.source, $0.lettersCut) < ($1.source, $1.lettersCut)
}

/// The row of a query of set C on the plain catalog.
func partialRow(_ query: BenchmarkProbes.PartialQuery) -> String {
  "C partial, \(query.source), cut \(query.lettersCut)"
}

/// The rows of set C on the plain catalog, in the order of the table.
let partialRows = sortedPartials.map(partialRow).reduce(into: [String]()) {
  if !$0.contains($1) { $0.append($1) }
}

/// The id words that set A skips, with the cause, for the report.
let skippedWordsText = [BenchmarkProbes.tooShortReason, BenchmarkProbes.endsInSReason].map {
  reason in
  let words = BenchmarkProbes.pluralSkippedWords.filter { $0.reason == reason }.map(\.word)
  return "\(words.map { "`\($0)`" }.joined(separator: ", ")) (\(reason))"
}.joined(separator: "; ")

/// One cell of the table: mean reciprocal rank / recall, or "-" for no value.
func cell(_ result: KindResult) -> String {
  guard let mean = result.meanReciprocalRank, let recall = result.recall else { return "-" }
  return String(format: "%.3f / %.2f", mean, recall)
}
let items = BenchmarkCatalog.items
let intents = BenchmarkIntents.all
/// The labeled intents, then the derived sets of `BenchmarkProbes`: the typo set,
/// the common-word probes, the inflected forms (A), a shared metadata value (B)
/// and a partial last word (C).
let queries: [Query] = {
  /// The queries of a set, one row for each kind.
  func byKind(_ set: String, _ intents: [LabeledIntent], catalog: CatalogVariant = .plain)
    -> [Query]
  {
    intents.map {
      Query(
        row: set.isEmpty ? $0.kind.rawValue : "\(set), \($0.kind.rawValue)", intent: $0,
        catalog: catalog)
    }
  }
  let partial = [CatalogVariant.plain, .noLongText].flatMap { catalog in
    sortedPartials.map {
      Query(
        row: "\(partialRow($0))\(catalog == .plain ? "" : ", no long text")", intent: $0.intent,
        catalog: catalog)
    }
  }
  return byKind("", intents)
    + byKind("typo", BenchmarkProbes.typoIntents)
    + byKind("common word", BenchmarkProbes.commonWordIntents)
    + BenchmarkProbes.pluralIntents.map { Query(row: "A1 plural of an id word", intent: $0) }
    + BenchmarkProbes.pluralLexicalIntents.map { Query(row: "A2 plural, lexical", intent: $0) }
    + BenchmarkProbes.domainIntents.map {
      Query(
        row: "B1 domain value alone", intent: $0, catalog: .domain, recallAtTargetCount: true)
    }
    + byKind("B2 domain catalog", intents.filter { !$0.relevantIDs.isEmpty }, catalog: .domain)
    + BenchmarkProbes.domainAndRareWordIntents.map {
      Query(row: "B3 domain value and rare word", intent: $0, catalog: .domain)
    }
    + partial
}()
let base = prefixes.embedder(ref: embedderRef)
log(
  "embedder: \(embedderRef), items: \(items.count), intents: \(intents.count), queries: \(queries.count), common words: \(BenchmarkProbes.commonWords)"
)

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

/// A key that a table of this run does not have: an error of the program.
struct MissingKeyError: Error, CustomStringConvertible {
  let description: String
}

extension Dictionary {
  /// The value of a key that the table must have.
  ///
  /// - Parameters:
  ///   - key: the key.
  ///   - table: the name of the table, for the error.
  /// - Returns: the value.
  /// - Throws: `MissingKeyError` when the table has no value for the key.
  func value(forKey key: Key, in table: String) throws -> Value {
    guard let value = self[key] else {
      throw MissingKeyError(description: "\(table) have no value for \(key)")
    }
    return value
  }
}

/// The file of the facts of the misses, or `nil` for no such file.
let explainOutput = argument("--explain")

/// The starts of the row names that `--explain` explains.
let explainRows = (argument("--explain-rows") ?? "A1,A2").split(separator: ",").map(String.init)

/// Whether `--explain` explains the queries of a row.
///
/// - Parameter row: the name of the row.
/// - Returns: `true` when a start of `explainRows` starts the name.
func isExplained(_ row: String) -> Bool {
  explainOutput != nil && explainRows.contains { row.hasPrefix($0) }
}

/// The text of `--explain`: the facts of each query of `explainRows` whose first
/// hit is not a target.
var explainText = ""

/// Whether the order of each explanation is the order of its search.
var explainedInSearchOrder = true

/// The count of the queries that `--explain` explains, and of their misses.
var explainCounts = (queries: 0, misses: 0)

var results: [ConditionResult] = []
for condition in PrefixCondition.conditions(for: prefixes) {
  let queryPrefix = condition.queryPrefix(of: prefixes)
  let documentPrefix = condition.documentPrefix(of: prefixes)

  // The cosine ranking: the vectors of the items and of the intents, with the
  // prefixes of the condition.
  // The labeled intents are one batch, in their order, as before the derived sets
  // (`Results/2026-12-09-paraphrase-candidates/main`). The derived queries are a
  // second batch.
  let itemTexts = items.map { documentPrefix + $0.renderBlock() }
  let queryTexts = Array(Set(queries.map(\.intent.text))).sorted()
  let intentTexts = queryTexts.map { queryPrefix + $0 }
  let itemVectors = try await base.embed(texts: itemTexts)
  let labeledTexts = intents.map(\.text)
  let derivedTexts = Array(Set(queryTexts).subtracting(labeledTexts)).sorted()
  let labeledVectors = try await base.embed(texts: labeledTexts.map { queryPrefix + $0 })
  let queryVectors = Dictionary(
    Array(zip(labeledTexts, labeledVectors))
      + Array(zip(derivedTexts, try await base.embed(texts: derivedTexts.map { queryPrefix + $0 }))),
    uniquingKeysWith: { first, _ in first })
  // The check of the batch: the vectors of the labeled intents from one batch of all
  // query texts.
  let oneBatch = Dictionary(
    uniqueKeysWithValues: zip(queryTexts, try await base.embed(texts: intentTexts)))
  let cosineDifference = try zip(labeledTexts, labeledVectors).flatMap { text, vector in
    let batchVector = try oneBatch.value(forKey: text, in: "the vectors of one batch")
    return itemVectors.map { abs(cosine(vector, $0) - cosine(batchVector, $0)) }
  }.max() ?? 0
  // The cosine order reads the blocks of the plain catalog. No variant changes a
  // block, and the variant with no long text has no vector: its cosine cell is "-".
  let cosineRanked: [(query: Query, ids: [String])] = try queries.map {
    (
      query: $0,
      ids: cosineOrder(
        of: try queryVectors.value(forKey: $0.intent.text, in: "the query vectors"),
        ids: items.map(\.id), vectors: itemVectors)
    )
  }

  // The full search of the registry, with the same prefixes, on each catalog.
  var searchRanked: [(query: Query, ids: [String])] = []
  var embeddedDocumentCount = 0
  var embeddedTheIntentTexts = true
  for catalog in CatalogVariant.allCases {
    let own = queries.filter { $0.catalog == catalog }
    let embedder = PrefixingEmbedder(
      base: base, documentPrefix: documentPrefix, queryPrefix: queryPrefix)
    // A searcher made with `items:` embeds its catalog only at its first search.
    // `update(items:)` starts the embed now, so that each item has its vector,
    // with the document prefix, before the first query.
    let searcher = MetadataSearcher<VariantItem>(
      items: [], mode: .retrieval, signals: searchSignals, embedder: embedder)
    await searcher.update(items: items.map { VariantItem(item: $0, variant: catalog) })
    await searcher.waitForEmbeddings()
    if catalog == .plain { embeddedDocumentCount = embedder.embeddedDocumentTexts.count }
    embedder.startQueries()
    for query in own {
      let page = try await searcher.search(
        query: SearchQuery(parsing: query.intent.text, timeZone: .gmt), limit: items.count,
        snippetLength: nil)
      searchRanked.append((query, page.hits.map(\.id)))
      guard isExplained(query.row) else { continue }
      explainCounts.queries += 1
      let ids = page.hits.map(\.id)
      let targets = query.intent.relevantIDs
      guard let best = ids.firstIndex(where: targets.contains), best > 0 else {
        if !ids.contains(where: targets.contains) {
          explainCounts.misses += 1
          explainText += "\n### \(condition.rawValue) | \(query.row) | `\(query.intent.text)`\n\nNo target is ranked.\n"
        }
        continue
      }
      explainCounts.misses += 1
      let explanation = await searcher.explainRetrieval(
        query: try SearchQuery(parsing: query.intent.text, timeZone: .gmt))
      let isSame = explanation.rows.map(\.id) == ids
      explainedInSearchOrder = explainedInSearchOrder && isSame
      explainText += """

        ### \(condition.rawValue) | \(query.row) | `\(query.intent.text)`

        Targets: \(targets.sorted().map { "`\($0)`" }.joined(separator: ", ")). Best target place: \
        \(best + 1). The order is the order of the search: \(isSame ? "yes" : "NO").
        \(ExplanationTable.facts(of: explanation))
        """
      explainText +=
        "\n" + ExplanationTable.table(explanation.rows.prefix(best + 1), isTarget: targets.contains)
    }
    // With no long text, no item has a vector, so the search may embed no query.
    if catalog != .noLongText {
      embeddedTheIntentTexts =
        embeddedTheIntentTexts
        && Set(embedder.embeddedQueryTexts) == Set(own.map(\.intent.text))
    }
  }
  // The order of `searchRanked` is by catalog; put it in the order of `queries`.
  let rankOf = Dictionary(
    searchRanked.map { ("\($0.query.catalog.rawValue)|\($0.query.row)|\($0.query.intent.text)", $0.ids) },
    uniquingKeysWith: { first, _ in first })
  searchRanked = try queries.map {
    ($0, try rankOf.value(forKey: "\($0.catalog.rawValue)|\($0.row)|\($0.intent.text)", in: "the search orders"))
  }
  // The search order of each labeled intent on the plain catalog, for set B2.
  let plainOrder = Dictionary(
    searchRanked.filter { $0.query.catalog == .plain }.map { ($0.query.intent.text, $0.ids) },
    uniquingKeysWith: { first, _ in first })
  // The place of each target in the two rankings, and the items before it in the
  // search, for a reader of the log: each paraphrase and multi-step target, and
  // each target of a derived query. A query of set B2 also has the place on the
  // plain catalog.
  for ((query, searchIDs), (_, cosineIDs)) in zip(searchRanked, cosineRanked)
  where query.isLogged {
    let intent = query.intent
    for target in intent.relevantIDs.sorted() {
      let place = searchIDs.firstIndex(of: target).map { String($0 + 1) } ?? "-"
      let cosinePlace =
        query.catalog == .noLongText
        ? "-" : cosineIDs.firstIndex(of: target).map { String($0 + 1) } ?? "-"
      let before = searchIDs.prefix { $0 != target }.prefix(cutoff).joined(separator: ", ")
      let catalog = query.catalog == .plain ? "" : " [\(query.catalog.rawValue)]"
      let plain =
        query.row.hasPrefix("B2")
        ? " | plain \(plainOrder[intent.text]?.firstIndex(of: target).map { String($0 + 1) } ?? "-")"
        : ""
      log("\(condition.rawValue)\(catalog) | \(intent.text) | \(target) | search \(place)\(plain) | cosine \(cosinePlace) | before: \(before)")
    }
  }

  let result = ConditionResult(
    condition: condition.rawValue, queryPrefix: queryPrefix, documentPrefix: documentPrefix,
    cosine: kindResults(cosineRanked) { $0 == .noLongText }, search: kindResults(searchRanked),
    searchEmbeddedTheIntentTexts: embeddedTheIntentTexts,
    searchEmbeddedDocuments: embeddedDocumentCount,
    itemsOverTokenLimit: try await countOverLimit(itemTexts),
    intentsOverTokenLimit: try await countOverLimit(intentTexts),
    cosineDifferenceInOneBatch: cosineDifference)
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
  Derived queries (`BenchmarkProbes`): \(BenchmarkProbes.typoIntents.count) in the typo set \
  (rows "typo, <kind>"), \(BenchmarkProbes.commonWordIntents.count) common-word probes \
  (rows "common word, <kind>"), with the common words \
  \(BenchmarkProbes.commonWords.map { "`\($0)`" }.joined(separator: ", ")); sets A, B and C \
  (rows "A...", "B...", "C..."). A row of the catalog "domain value" searches the items \
  with the metadata value of their domain; a row of the catalog "no long text" searches \
  the items with no long text (its cosine cell is "-").
  Load average (1 / 5 / 15 min): start \(loadText(loadAtStart)), end \(loadText(loadAtEnd)).

  Each cell is: mean reciprocal rank of the first target / part of the targets in the first \
  "Recall at" places (\(cutoff), or the count of the items of the domain for row B1).
  The mean reciprocal rank has one value for each query: `1 / place` of the target with the \
  best place (`RankingMetrics.reciprocalRank`), also for a query with more than one target. \
  (`MixedCatalogBenchmark` has another MRR: one value for each target of each query.)

  Set A skips these id words (\(BenchmarkProbes.pluralSkippedWords.count)): \
  \(skippedWordsText).

  """
for result in results {
  markdown += """

    ## \(result.condition)

    Query prefix: `\(result.queryPrefix.debugDescription)`. \
    Document prefix: `\(result.documentPrefix.debugDescription)`.
    The largest difference of the cosine of a labeled intent and an item, between the batch \
    of the labeled intents (used here) and one batch of all query texts: \
    \(String(format: "%.2e", result.cosineDifferenceInOneBatch)).
    The search embedded each query text with no change: \
    \(result.searchEmbeddedTheIntentTexts ? "yes" : "NO"). Texts that the search embedded \
    as documents before the first query: \(result.searchEmbeddedDocuments) \
    (items: \(items.count)). Texts longer than the token \
    limit: \(result.itemsOverTokenLimit.map(String.init) ?? "not known") items, \
    \(result.intentsOverTokenLimit.map(String.init) ?? "not known") queries.

    | Kind | Catalog | Queries | Recall at | Cosine | Search |
    |---|---|---:|---:|---:|---:|

    """
  for (cosineRow, searchRow) in zip(result.cosine, result.search) {
    markdown +=
      "| \(searchRow.kind) | \(searchRow.catalog) | \(searchRow.intentCount) | \(searchRow.recallAt) | \(cell(cosineRow)) | \(cell(searchRow)) |\n"
  }
}

markdown += """

  ## Set C: a cut word that is a whole id word of another item

  A cut can make a whole word of the id of an item that is not a target: "music mix track" \
  has "track", a word of `healthTrackSleep`. Such a query can put that item first, and the \
  rule is not wrong. The rows of set C keep these queries. This table counts them; each \
  row of set C has the same queries on the catalog "no long text".

  | Row | Queries | With a whole id word of another item | The queries (the other items) |
  |---|---:|---:|---|

  """
for row in partialRows {
  let own = BenchmarkProbes.partialQueries.filter { partialRow($0) == row }
  let marked = own.filter { !$0.otherItemsWithCutWord.isEmpty }
  let list = marked.map {
    "`\($0.intent.text)` (\($0.otherItemsWithCutWord.joined(separator: ", ")))"
  }
  markdown +=
    "| \(row) | \(own.count) | \(marked.count) | \(list.isEmpty ? "-" : list.joined(separator: "; ")) |\n"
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
if let explainOutput {
  let head = """
    # The misses of the rows \(explainRows.joined(separator: ", "))

    Date: \(ISO8601DateFormatter().string(from: startDate))
    Embedder: `\(embedderRef)`. Signals: \(searchSignals.map { "\($0)" }.sorted().joined(separator: ", ")).
    Queries explained (the sum over the conditions): \(explainCounts.queries); first hit not a target: \
    \(explainCounts.misses). Each explanation has the order of the search: \
    \(explainedInSearchOrder ? "yes" : "NO").

    Columns: place in the fused order; id; rare-word key (isFirst); fused value; evidence; value of \
    the short kind, of the long kind, of the meaning kind; each raw signal (its place in its own \
    list); the BM25 terms that the item has (the BM25 score of each term alone); the short text of \
    the trigram value. The rows end at the best target.

    """
  try (head + explainText).write(
    to: URL(fileURLWithPath: explainOutput), atomically: true, encoding: .utf8)
}
log("\n" + markdown)
