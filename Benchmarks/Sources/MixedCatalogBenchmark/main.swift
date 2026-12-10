// The measurement of the fusion rule for a mixed catalog: items with a long
// text, and items with only short metadata (plan.md decision #18).
//
// The trigram signal reads only the short fields, and BM25 and the embedding
// read only the long text. Thus an item with no long text is in one ranked
// list, and the other items are in up to three. This program compares rules
// that fuse these lists with no weight, and it measures the rule of main.
//
// The catalog and the queries are those of `MixedCatalog` in `BenchmarkSupport`:
// the labeled catalog of the ranking benchmark. One half of the items loses its
// long text, and in a second round the other half, so each item is measured in
// the two kinds. The queries are the labeled intents, the name of each item, the
// name of each item with one letter absent, the rarest words of the long text of
// each item, and the two derived sets of `BenchmarkProbes`: the typo set and the
// common-word probes.
//
// The rule of main is `MainRuleCopy` of `BenchmarkSupport`. Before the tables, the
// program compares its order with the order of `MetadataSearcher` for each query
// and each round, and writes the result.
//
//     swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
//       [--host-embedder | --coreml-embedder <model ref>] [--rare-bm25] \
//       [--places "query=target;query=target"]
//
// With no embedder option, the embedder is the MLX model of the run of 2026-12-06.
// `--host-embedder` loads the embedder of the hosts, `BenchmarkEmbedder.hostModelRef`,
// from the local cache.

import BenchmarkSupport
import Foundation
import FoundationModelsExtras
import FoundationModelsMetadataRegistry

/// The ranked lists of one query. Each list has the score of each catalog
/// position, or `nil` when the list does not rank it.
struct RankedLists {
  var trigram: [Double?] = []
  /// The Dice coefficient of the best short field of each item.
  var dice: [Double] = []
  /// The count of the distinct words of the query that each item has, in a short
  /// field or in the long text.
  var wordCounts: [Int] = []
  /// The count of the distinct words of the query.
  var queryWordCount = 0
  var bm25: [Double?] = []
  var cosine: [Double?] = []
}

/// A rule that gives each item its fused value from the values of the places of
/// its lists. A value is `nil` when the item is not in the list. These are the
/// rules of the measurement of 2026-12-06; the rule of main is `MainRuleCopy`.
enum Rule: String, CaseIterable {
  /// The sum of the three lists: the rule before decision #18.
  case sum = "sum of the lists"
  /// The sum, divided by the count of lists that can hold the item.
  case itemMean = "mean of the possible lists"
  /// The mean of the two long lists is one value. The result is the sum of the
  /// short value and the long value.
  case kindSum = "sum of the kinds"
  /// As `kindSum`, divided by the count of kinds that the item has.
  case kindMean = "mean of the possible kinds"
  /// The better one of the short value and the long value.
  case kindBest = "best kind"
  /// As `kindBest`. At the same value, the item with more words of the query is
  /// first.
  case kindBestTie = "best kind, more words at a tie"
  /// The items with each word of the query are first, and then `kindBest`.
  case allWordsFirst = "each word first, then best kind"
  /// The items with each word of the query are first, and then `kindBestTie`.
  case allWordsFirstTie = "each word first, then best kind, more words at a tie"
  /// The items with each word of the query are first, and then `kindBest`. At the
  /// same value, the item with the better value of its other kind is first.
  case allWordsFirstOtherKind = "each word first, then best kind, the other kind at a tie"
  /// The items with more words of the query are first, and then `kindBest`.
  case moreWordsFirst = "more words first, then best kind"
  /// As `kindBest`, with the short value multiplied by the Dice coefficient.
  case kindBestDice = "best kind, short value by Dice"

  /// What comes before the value in the order, and what comes after it.
  func tieKeys(wordCount: Int, of queryWordCount: Int, otherKind: Double)
    -> (before: Int, after: Double)
  {
    let hasEachWord = wordCount == queryWordCount ? 1 : 0
    return switch self {
    case .sum, .itemMean, .kindSum, .kindMean, .kindBest, .kindBestDice: (0, 0)
    case .kindBestTie: (0, Double(wordCount))
    case .allWordsFirst: (hasEachWord, 0)
    case .allWordsFirstTie: (hasEachWord, Double(wordCount))
    case .allWordsFirstOtherKind: (hasEachWord, otherKind)
    case .moreWordsFirst: (wordCount, 0)
    }
  }

  func value(
    short: Double?, dice: Double, bm25: Double?, cosine: Double?, hasLong: Bool, longLists: Int
  ) -> Double {
    let shortValue = short ?? 0
    let longSum = (bm25 ?? 0) + (cosine ?? 0)
    let longMean = longLists == 0 ? 0 : longSum / Double(longLists)
    return switch self {
    case .sum: shortValue + longSum
    case .itemMean: (shortValue + longSum) / Double(1 + (hasLong ? longLists : 0))
    case .kindSum: shortValue + longMean
    case .kindMean: (shortValue + longMean) / (hasLong ? 2 : 1)
    case .kindBest, .kindBestTie, .allWordsFirst, .allWordsFirstTie, .allWordsFirstOtherKind,
      .moreWordsFirst:
      max(shortValue, longMean)
    case .kindBestDice: max(shortValue * dice, longMean)
    }
  }
}

/// The positions with a score, the first place first: the order of
/// `MainRuleCopy.places(_:isFirst:)`.
func ranking(_ scores: [Double?], isFirst: [Bool]? = nil) -> [Int] {
  MainRuleCopy.places(scores, isFirst: isFirst).map(\.position)
}

/// The rare words of `words`: a word that fewer than one half of the long texts
/// have. The line of `RetrievalScorer.rareWordIDs(_:in:)` of the registry.
func rareWords<Words: Sequence<String>>(_ words: Words, in longSets: [Set<String>]) -> [String] {
  words.filter { word in
    let frequency = longSets.count { $0.contains(word) }
    return frequency + frequency < longSets.count
  }
}

/// Whether BM25 reads only the rare words of a query (`--rare-bm25`), the form of
/// card 01M9BC94NGJZNN7DSM8F8059R8 (`Results/2026-12-08-long-value`): a word is rare
/// when fewer than one half of the long texts have it; a query with no rare word
/// gives each word. Only the table of the rules of 2026-12-06 reads it. The rule of
/// main (`MainRuleCopy`) gives BM25 each word.
let rareBM25 = CommandLine.arguments.contains("--rare-bm25")

/// The ranked lists of a query over a catalog, for the rules of 2026-12-06.
func lists(_ query: String, queryVector: [Float]?, items: [MixedItem], vectors: [String: [Float]])
  -> RankedLists
{
  let queryTokens = Tokenizer.tokenize(text: query)
  let tokens = items.map { $0.longText.map(Tokenizer.tokenize(text:)) }
  let longTokens = tokens.compactMap(\.self)
  let longSets = longTokens.map(Set.init)
  // As the registry: only a word that some long text has is a BM25 term.
  let knownTokens = queryTokens.filter { word in longSets.contains { $0.contains(word) } }
  let rareTokens = rareWords(knownTokens, in: longSets)
  let bm25Tokens = rareBM25 && !rareTokens.isEmpty ? rareTokens : queryTokens
  let corpus = BM25Corpus(
    queryTokens: bm25Tokens, documents: longTokens.map { ($0.count, Set($0)) })
  var result = RankedLists()
  result.dice = items.map { item in
    item.shortFields.map { Trigram.dice(query: query, target: $0) }.max() ?? 0
  }
  result.trigram = result.dice.map { $0 > 0 ? $0 : nil }
  let queryWords = Set(queryTokens)
  result.queryWordCount = queryWords.count
  result.wordCounts = items.indices.map { position in
    let short = items[position].shortFields.flatMap(Tokenizer.tokenize(text:))
    return queryWords.intersection(short + (tokens[position] ?? [])).count
  }
  result.bm25 = items.indices.map { position in
    guard let words = tokens[position] else { return nil }
    let frequency = Dictionary(words.map { ($0, 1.0) }, uniquingKeysWith: +)
    let score = corpus.score(
      weightedTermFrequency: frequency, documentLength: words.count, queryTokens: bm25Tokens)
    return score > 0 ? score : nil
  }
  if let queryVector {
    result.cosine = items.map { item in
      item.longText.map { CosineScoring.cosineSimilarity(queryVector, vectors[$0]!) }
    }
  }
  return result
}

/// The value of the place of each item in a list (`MainRuleCopy.placeValues(_:)`),
/// or `nil` when the list does not rank it; a list with no score gives `nil` to
/// each of `count` items.
func placeValues(_ scores: [Double?], count: Int) -> [Double?] {
  scores.isEmpty ? [Double?](repeating: nil, count: count) : MainRuleCopy.placeValues(scores)
}

let catalog = BenchmarkCatalog.items
let probes = MixedCatalog.probes
let longTextKinds = MixedCatalog.longTextKinds
let derivedKinds = MixedCatalog.derivedKinds

let totals = MixedCatalog.totals

/// The embedder, and its name for the report: the MLX model of the run of
/// 2026-12-06; the embedder of the hosts after `--host-embedder`; or the Core ML
/// model after `--coreml-embedder`, from the local cache.
let (embedder, embedderName): (PooledEmbedder, String) = {
  let arguments = CommandLine.arguments
  if arguments.contains("--host-embedder") {
    return (
      PooledEmbedder(
        ref: ModelRef(BenchmarkEmbedder.hostModelRef), pool: ModelPool(loader: CoreMLModelLoader())),
      BenchmarkEmbedder.hostModelRef
    )
  }
  if let index = arguments.firstIndex(of: "--coreml-embedder"), index + 1 < arguments.count {
    return (
      PooledEmbedder(
        ref: ModelRef(arguments[index + 1]), pool: ModelPool(loader: CoreMLModelLoader())),
      arguments[index + 1]
    )
  }
  let mlxRef = "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ"
  return (PooledEmbedder(ref: ModelRef(mlxRef)), mlxRef)
}()
let texts = Array(Set(catalog.map(\.block) + probes.map(\.text))).sorted()
let vectors = Dictionary(uniqueKeysWithValues: zip(texts, try await embedder.embed(texts: texts)))

let kinds = probes.map(\.kind).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
let cutoff = BenchmarkConfiguration.limit

/// One catalog of a search of the registry: a round of a layout, with no
/// embedder or with the embedder of the run.
struct SearchCondition {
  /// The layout of the catalog.
  let layout: MixedLayout

  /// The round of the layout, from 0.
  let round: Int

  /// The items of the round.
  let items: [MixedItem]

  /// The name of the embedder column: "no embedder" or "embedder".
  let embedderName: String

  /// The embedder of the search, or `nil` for BM25 and trigram only.
  let embedder: PooledEmbedder?

  /// Each round of each layout, first with no embedder and then with `embedder`.
  ///
  /// - Parameter embedder: the embedder of the run.
  /// - Returns: the conditions, in the order of the report.
  static func all(embedder: PooledEmbedder) -> [SearchCondition] {
    MixedCatalog.layouts.flatMap { layout in
      layout.rounds.enumerated().flatMap { round, hasLongText in
        let items = MixedCatalog.items(hasLongText: hasLongText)
        let embedders: [(name: String, embedder: PooledEmbedder?)] = [
          ("no embedder", nil), ("embedder", embedder),
        ]
        return embedders.map { name, searchEmbedder in
          SearchCondition(
            layout: layout, round: round, items: items, embedderName: name,
            embedder: searchEmbedder)
        }
      }
    }
  }
}

// MARK: - The places of `--places`

// `--places "query=target;query=target"` writes the place of each target in the
// order of `MetadataSearcher` (the rule that ships), for each round of each layout,
// and ends the run. It writes no other table.
if let index = CommandLine.arguments.firstIndex(of: "--places"),
  index + 1 < CommandLine.arguments.count
{
  let pairs = try MixedCatalogCheck.placePairs(CommandLine.arguments[index + 1])
  var lines = [
    "| catalog | round | embedder | query | target | the target has its long text | place (MetadataSearcher) |",
    "|---|---:|---|---|---|---|---:|",
  ]
  for condition in SearchCondition.all(embedder: embedder) {
    let orders = try await MixedCatalogCheck.registryOrders(
      items: condition.items, queries: pairs.map(\.query), embedder: condition.embedder)
    for pair in pairs {
      let place = orders[pair.query]?.firstIndex(of: pair.target).map { String($0 + 1) } ?? "-"
      let hasLongText = condition.items.first { $0.id == pair.target }?.longText != nil
      lines.append(
        "| \(condition.layout.name) | \(condition.round + 1) | \(condition.embedderName) | `\(pair.query)` | `\(pair.target)` | \(hasLongText ? "yes" : "no") | \(place) |"
      )
    }
  }
  print(lines.joined(separator: "\n"))
  exit(EXIT_SUCCESS)
}

// MARK: - The header and the check of the copy

print(
  """
  # Mixed catalog benchmark

  Embedder: `\(embedderName)`. Catalog: \(catalog.count) items (`BenchmarkCatalog`). \
  Queries: \(probes.count) probes (`MixedCatalog.probes`).

  One probe is one query with one target. An intent with two targets gives two probes. The \
  mean reciprocal rank (MRR) of a cell is the mean over its probes of `1 / place` of the \
  target of the probe (0 when the target is not ranked). The part in the first \(cutoff) is \
  the part of the probes whose target is in the first \(cutoff) places. (`PrefixBenchmark` \
  has another MRR: one value for each intent, from its first target.)

  The rule "main" is `MainRuleCopy` (`BenchmarkSupport`), the copy of the rule of main \
  (c4bcd92). Its order against the order of `MetadataSearcher` on the same catalog, for \
  each distinct query text and each round:

  """)
var checkLines: [String] = []
let probeTexts = probes.map(\.text)
for condition in SearchCondition.all(embedder: embedder) {
  let differences = try await MixedCatalogCheck.differences(
    items: condition.items, queries: probeTexts, embedder: condition.embedder, vectors: vectors)
  let count = Set(probeTexts).count
  checkLines.append(
    "- \(condition.layout.name), round \(condition.round + 1), \(condition.embedderName): the same order for \(count - differences.count) of \(count) queries."
  )
  for difference in differences {
    checkLines.append(
      "  - `\(difference.query)`: copy \(difference.copy.prefix(cutoff).joined(separator: ", ")); registry \(difference.registry.prefix(cutoff).joined(separator: ", "))"
    )
  }
}
print(checkLines.joined(separator: "\n"))

// MARK: - The rules of 2026-12-06

for layout in MixedCatalog.layouts {
  let rounds = layout.rounds
  for usesCosine in [false, true] {
    print(
      "\n### \(layout.name): \(usesCosine ? "BM25, embedding and trigram" : "BM25 and trigram, no embedder")\n"
    )
    print("Each cell is: mean reciprocal rank / part of the targets in the first \(cutoff).\n")
    let columns =
      rounds.count == 1
      ? kinds.map { "\($0), long" }
      : kinds.flatMap {
        longTextKinds.contains($0) ? ["\($0), long"] : ["\($0), short", "\($0), long"]
      }
    print(
      "| rule | \(columns.joined(separator: " | ")) | \(totals.joined(separator: " | ")) | wrong orders |"
    )
    print("|---|\(String(repeating: "---|", count: columns.count + totals.count + 1))")
    for rule in Rule.allCases {
      var ranks: [String: [Int?]] = [:]
      // The queries with an item that has each word behind an item that does not.
      var wrongOrders = 0
      for hasLongText in rounds {
        let items = MixedCatalog.items(hasLongText: hasLongText)
        for probe in probes {
          let target = items.firstIndex { $0.id == probe.target }!
          if items[target].longText == nil, longTextKinds.contains(probe.kind) { continue }
          let ranked = lists(
            probe.text, queryVector: usesCosine ? vectors[probe.text] : nil, items: items,
            vectors: vectors)
          let short = placeValues(ranked.trigram, count: items.count)
          let bm25 = placeValues(ranked.bm25, count: items.count)
          let cosine = placeValues(ranked.cosine, count: items.count)
          let values = items.indices.map { position in
            rule.value(
              short: short[position], dice: ranked.dice[position], bm25: bm25[position],
              cosine: cosine[position], hasLong: items[position].longText != nil,
              longLists: usesCosine ? 2 : 1)
          }
          let keys = items.indices.map { position in
            rule.tieKeys(
              wordCount: ranked.wordCounts[position], of: ranked.queryWordCount,
              otherKind: min(
                short[position] ?? 0,
                ((bm25[position] ?? 0) + (cosine[position] ?? 0)) / (usesCosine ? 2 : 1)))
          }
          let order = items.indices.filter { values[$0] > 0 }.sorted {
            (keys[$0].before, values[$0], keys[$0].after, $1)
              > (keys[$1].before, values[$1], keys[$1].after, $0)
          }
          let hasEachWord = order.map { ranked.wordCounts[$0] == ranked.queryWordCount }
          // The derived kinds do not count here, so the count has the probes of before.
          if let last = hasEachWord.lastIndex(of: true), hasEachWord[..<last].contains(false),
            !derivedKinds.contains(probe.kind)
          {
            wrongOrders += 1
          }
          let kind = items[target].longText == nil ? "short" : "long"
          let rank = order.firstIndex(of: target)
          ranks["\(probe.kind), \(kind)", default: []].append(rank)
          ranks[MixedCatalog.total(of: probe.kind), default: []].append(rank)
        }
      }
      let cells = (columns + totals).map { column -> String in
        let values = ranks[column] ?? []
        let mean = values.map { $0.map { 1 / Double($0 + 1) } ?? 0 }.reduce(0, +)
        let found = values.count { ($0 ?? .max) < cutoff }
        return String(
          format: "%.2f / %.2f", mean / Double(values.count), Double(found) / Double(values.count))
      }
      print("| \(rule.rawValue) | \(cells.joined(separator: " | ")) | \(wrongOrders) |")
    }
  }
}

// MARK: - When a short field is found

/// The test that a short field must pass to be in the trigram list.
enum Found: String, CaseIterable {
  /// One shared trigram: the rule before this measurement.
  case oneTrigram = "one shared trigram"
  /// The field has one half or more of the trigrams of a query word.
  case half = "half of the trigrams of a query word"
  /// The field has each trigram of a query word.
  case eachTrigram = "each trigram of a query word"
  /// The field has a query word, also inside a word, or one of its words is one
  /// edit from it (a letter or a space that is absent, added, wrong or swapped).
  case word = "the query word, or one edit"
  /// As `word`. The query word and the word of the field share a trigram, or they
  /// are equal.
  case wordWithTrigram = "the query word, or one edit, with a shared trigram"
  /// As `wordWithTrigram`, and a word of the field that is inside a longer query
  /// word is not found: the rule of main (`ShortTextMatch`, `MainRuleCopy.isFound`).
  case wordNotInside = "as before, and not a field inside the query word (main)"

  func passes(queryWords: [String], field: String) -> Bool {
    if self == .wordNotInside {
      return MainRuleCopy.isFound(queryWords: queryWords, tokens: Tokenizer.tokenize(text: field))
    }
    let words = Tokenizer.tokenize(text: field)
    let trigrams = Set(Tokenizer.charTrigrams(text: words.joined(separator: " ")))
    return queryWords.contains { word in
      let own = Set(Tokenizer.charTrigrams(text: word))
      let shared = own.intersection(trigrams).count
      return switch self {
      case .oneTrigram: true
      case .half: shared > 0 && shared + shared >= own.count
      case .eachTrigram: shared > 0 && shared == own.count
      case .word:
        (words + zip(words, words.dropFirst()).map { $0 + $1 }).contains {
          $0.contains(word) || MainRuleCopy.isOneEdit(word, $0)
        }
      case .wordWithTrigram, .wordNotInside:
        (words + zip(words, words.dropFirst()).map { $0 + $1 }).contains {
          if $0 == word { return true }
          guard !own.isDisjoint(with: Tokenizer.charTrigrams(text: $0)) else { return false }
          return $0.contains(word) || MainRuleCopy.isOneEdit(word, $0)
        }
      }
    }
  }
}

/// The value of a short field in the trigram list: 0 when the field is not found.
/// A found field with no trigram, of fewer than three letters, has the Dice
/// coefficient of the words in place of the trigrams.
func shortScore(_ found: Found, _ query: String, _ field: String) -> Double {
  if found == .wordNotInside { return MainRuleCopy.shortValue(query: query, text: field) }
  let queryWords = Tokenizer.tokenize(text: query)
  guard found.passes(queryWords: queryWords, field: field) else { return 0 }
  let dice = Trigram.dice(query: query, target: field)
  guard dice == 0, found != .oneTrigram else { return dice }
  let (a, b) = (Set(queryWords), Set(Tokenizer.tokenize(text: field)))
  return 2 * Double(a.intersection(b).count) / Double(a.count + b.count)
}

/// The score of an item in the table "trigram alone": the Dice value of its best
/// found short field, or `nil`; and whether the item is before each item without it.
/// For the rule of main, a field that a word finds is better than a field that only
/// the stem finds, and an item whose best field only the stem finds is after the
/// others (`MainRuleCopy.Find`). For each other rule, each item is first.
func trigramAloneScore(_ found: Found, query: String, queryWords: [String], fields: [String])
  -> (score: Double?, isFirst: Bool)
{
  let finds = fields.compactMap { field -> (find: MainRuleCopy.Find, dice: Double)? in
    guard found.passes(queryWords: queryWords, field: field) else { return nil }
    let find =
      found == .wordNotInside
      ? MainRuleCopy.find(queryWords: queryWords, tokens: Tokenizer.tokenize(text: field)) : .word
    return (find, Trigram.dice(query: query, target: field))
  }
  let best = finds.max { $0 < $1 }
  let dice = best?.dice ?? 0
  return (dice > 0 ? dice : nil, best?.find != .stem)
}

print("\n### When a short field is found: trigram alone, over the short fields\n")
print("Each cell is: mean reciprocal rank / part of the targets that are found / items found.\n")
// A license on each item, as a catalog of skills has it.
let licensed = catalog.map {
  MixedItem(
    id: $0.id, shortFields: [$0.id, BenchmarkProbes.name(of: $0.id), $0.domain.rawValue, "MIT"],
    longText: nil)
}
print("| rule | \(kinds.joined(separator: " | ")) |")
print("|---|\(String(repeating: "---|", count: kinds.count))")
for found in Found.allCases {
  let cells = kinds.map { kind -> String in
    let own = probes.filter { $0.kind == kind }
    var (mean, hits, count) = (0.0, 0, 0)
    for probe in own {
      let queryWords = Tokenizer.tokenize(text: probe.text)
      let scores = licensed.map { item in
        trigramAloneScore(
          found, query: probe.text, queryWords: queryWords, fields: item.shortFields)
      }
      let order = ranking(scores.map(\.score), isFirst: scores.map(\.isFirst))
      count += order.count
      guard let rank = order.firstIndex(where: { licensed[$0].id == probe.target }) else {
        continue
      }
      hits += 1
      mean += 1 / Double(rank + 1)
    }
    let total = Double(own.count)
    return String(
      format: "%.2f / %.2f / %.1f", mean / total, Double(hits) / total, Double(count) / total)
  }
  print("| \(found.rawValue) | \(cells.joined(separator: " | ")) |")
}

print("\n### Single cases: whether the field is found\n")
let cases = [
  ("commit", "MIT"), ("emit", "MIT"), ("commits", "commit"), ("comm", "commit"),
  ("comit", "commit"), ("comimt", "commit"), ("chain", "keychain"), ("main", "keychain"),
  ("deploying", "deploy"), ("getuser", "get_user"), ("gitHub", "git"), ("go", "go"),
  ("golang", "go"), ("usr", "user"),
]
print("| query | field | \(Found.allCases.map(\.rawValue).joined(separator: " | ")) |")
print("|---|---|\(String(repeating: "---|", count: Found.allCases.count))")
for (query, field) in cases {
  let cells = Found.allCases.map { found -> String in
    return shortScore(found, query, field) > 0 ? "yes" : "no"
  }
  print("| `\(query)` | `\(field)` | \(cells.joined(separator: " | ")) |")
}

// MARK: - The rule of main

/// Whether an item with each word is behind an item without.
func isWrong(_ result: MainRuleCopy.Result) -> Bool {
  let flags = result.order.map { result.hasEachWord[$0] }
  guard let last = flags.lastIndex(of: true) else { return false }
  return flags[..<last].contains(false)
}

/// The tools of Multitool as items, and their queries. The first seven are the
/// queries of `EnvironmentSearchTests` and `GitSearchTests`; the rest are written
/// here, with common words and the right tool by its short name.
let tools = MultitoolCatalog.tools.map {
  MixedItem(id: $0.id, shortFields: [$0.id, $0.name] + $0.aliases, longText: $0.body)
}
let toolProbes: [(query: String, target: String)] = [
  ("environment variable", "environment.variables"), ("operating system", "environment.os"),
  ("current date", "environment.now"), ("what time is it", "environment.now"),
  ("diff", "git.diff"), ("blame", "git.blame"), ("branch", "git.branches"),
  ("what is the date today", "environment.now"),
  ("which operating system is this", "environment.os"),
  ("show the current branch", "git.branches"), ("who changed this line", "git.blame"),
  ("list the files in a folder", "files.list"), ("delete a file", "files.delete"),
  ("search for text in files", "files.grep"), ("write text to a file", "files.write"),
]

/// The case of FoundationModelsRules and the case of FoundationModelsSkills.
let rulesItems = [
  MixedItem(
    id: "builtin:keychain-access", shortFields: ["builtin:keychain-access"],
    longText: "Never read a password of the user."),
  MixedItem(
    id: "user:no-push", shortFields: ["user:no-push"], longText: "Never push to the main branch."),
]
let skillItems = [
  MixedItem(id: "lint", shortFields: ["lint", "MIT"], longText: "Check the style. Run it."),
  MixedItem(id: "commit", shortFields: ["commit", "MIT"], longText: "Write a commit message."),
]
let cases2: [(name: String, items: [MixedItem], query: String, target: String)] =
  [
    ("Rules", rulesItems, "main branch", "user:no-push"),
    ("Rules", rulesItems, "main", "user:no-push"),
    ("Skills", skillItems, "commit", "commit"),
  ]
  + toolProbes.map { ("Multitool", tools, $0.query, $0.target) }

let extraTexts =
  tools.compactMap(\.longText) + rulesItems.compactMap(\.longText)
  + skillItems.compactMap(\.longText) + cases2.map(\.query)
let allVectors = vectors.merging(
  zip(extraTexts, try await embedder.embed(texts: extraTexts)).map { ($0, $1) },
  uniquingKeysWith: { first, _ in first })

/// The name of the rule of main in the tables.
let mainName = "main"

print("\n### The rule of main: the labeled catalog\n")
print(
  "Each cell is: mean reciprocal rank / part of the targets in the first \(cutoff); then the wrong orders.\n"
)
// The last column of values is the gate of card 43pw642: the probes of two words of
// the text whose target has no long text. Beside it is the count of the wrong orders
// of these probes. A layout with no such probe has `-` in the two columns. The last
// count, "wrong orders", has the probes of before the gate.
let mainRuleColumns = totals + [MixedCatalog.noLongTextColumn]
let gateWrongName = "wrong orders, two words of the text, the target has no long text"
print(
  "| catalog | embedder | form | \(mainRuleColumns.joined(separator: " | ")) | \(gateWrongName) | wrong orders |"
)
print("|---|---|---|\(String(repeating: "---|", count: mainRuleColumns.count))---:|---:|")
for layout in MixedCatalog.layouts {
  for usesCosine in [false, true] {
    var ranks: [String: [Int?]] = [:]
    var wrong = 0
    var gateWrong = 0
    for hasLongText in layout.rounds {
      let items = MixedCatalog.items(hasLongText: hasLongText)
      for probe in probes {
        let target = items.firstIndex { $0.id == probe.target }!
        guard
          let column = MixedCatalog.mainRuleColumn(
            of: probe.kind, targetHasLongText: items[target].longText != nil)
        else { continue }
        let result = MainRuleCopy.order(
          probe.text, items: items, queryVector: usesCosine ? allVectors[probe.text] : nil,
          vectors: allVectors)
        // The derived kinds do not count here, so the count has the probes of
        // before. The gate probes have a count of their own.
        if column == MixedCatalog.noLongTextColumn {
          if isWrong(result) { gateWrong += 1 }
        } else if isWrong(result), !derivedKinds.contains(probe.kind) {
          wrong += 1
        }
        ranks[column, default: []].append(result.order.firstIndex(of: target))
      }
    }
    let cells = mainRuleColumns.map { column -> String in
      let values = ranks[column] ?? []
      guard !values.isEmpty else { return "-" }
      let mean = values.map { $0.map { 1 / Double($0 + 1) } ?? 0 }.reduce(0, +)
      let found = values.count { ($0 ?? .max) < cutoff }
      return String(
        format: "%.2f / %.2f", mean / Double(values.count), Double(found) / Double(values.count))
    }
    let gateCount = ranks[MixedCatalog.noLongTextColumn] == nil ? "-" : String(gateWrong)
    print(
      "| \(layout.name) | \(usesCosine ? "yes" : "no") | \(mainName) | \(cells.joined(separator: " | ")) | \(gateCount) | \(wrong) |"
    )
  }
}

print("\n### The rule of main: the cases\n")
print(
  "Each cell is: the place of the right item (1 is first, - is not found); the first item when it is not first; the count of items found.\n"
)
let caseHeader = [false, true].map { cosine in "\(mainName)\(cosine ? ", embedder" : "")" }
print("| case | query | right item | \(caseHeader.joined(separator: " | ")) |")
print("|---|---|---|\(String(repeating: "---|", count: caseHeader.count))")
var caseTotals = [Double](repeating: 0, count: caseHeader.count)
var caseWrong = [Int](repeating: 0, count: caseHeader.count)
for item in cases2 {
  var cells: [String] = []
  for (column, cosine) in [false, true].enumerated() {
    let result = MainRuleCopy.order(
      item.query, items: item.items, queryVector: cosine ? allVectors[item.query] : nil,
      vectors: allVectors)
    if isWrong(result) { caseWrong[column] += 1 }
    let rank = result.order.firstIndex { item.items[$0].id == item.target }
    caseTotals[column] += rank.map { 1 / Double($0 + 1) } ?? 0
    let first = result.order.first.map { item.items[$0].id } ?? "none"
    cells.append(
      "\(rank.map { String($0 + 1) } ?? "-")\(rank == 0 ? "" : " (\(first))") / \(result.order.count)"
    )
  }
  print("| \(item.name) | `\(item.query)` | \(item.target) | \(cells.joined(separator: " | ")) |")
}
print(
  "| all | mean reciprocal rank | | \(caseTotals.map { String(format: "%.2f", $0 / Double(cases2.count)) }.joined(separator: " | ")) |"
)
print("| all | wrong orders | | \(caseWrong.map(String.init).joined(separator: " | ")) |")
