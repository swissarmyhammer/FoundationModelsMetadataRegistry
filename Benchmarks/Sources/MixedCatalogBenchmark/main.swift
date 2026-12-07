// The measurement of the fusion rule for a mixed catalog: items with a long
// text, and items with only short metadata (plan.md decision #18).
//
// The trigram signal reads only the short fields, and BM25 and the embedding
// read only the long text. Thus an item with no long text is in one ranked
// list, and the other items are in up to three. This program compares rules
// that fuse these lists with no weight.
//
// The catalog is the labeled catalog of the ranking benchmark. One half of
// the items loses its long text, and in a second round the other half, so each
// item is measured in the two kinds. The queries are the labeled intents, the
// name of each item, and the name of each item with one letter absent.

import BenchmarkSupport
import Foundation
import FoundationModelsExtras
import FoundationModelsMetadataRegistry

/// One item of a mixed catalog.
struct MixedItem {
  let id: String
  let shortFields: [String]
  let longText: String?
}

/// One query with the item that it must find.
struct Probe {
  let kind: String
  let text: String
  let target: String
}

/// The three ranked lists of one query. Each list has catalog positions.
struct RankedLists {
  var trigram: [Int] = []
  /// The Dice coefficient of the best short field of each item.
  var dice: [Double] = []
  /// The count of the distinct words of the query that each item has, in a short
  /// field or in the long text.
  var wordCounts: [Int] = []
  /// The count of the distinct words of the query.
  var queryWordCount = 0
  var bm25: [Int] = []
  var cosine: [Int] = []
}

/// A rule that gives each item its fused value from the reciprocal ranks of
/// its lists. A value is `nil` when the item is not in the list.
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

/// The words of an id: `gitCherryPick` gives `git cherry pick`.
func name(of id: String) -> String {
  Tokenizer.tokenize(text: id).joined(separator: " ")
}

/// The text with no character at its middle.
func misspelled(_ text: String) -> String {
  var characters = Array(text)
  characters.remove(at: characters.count / 2)
  return String(characters)
}

/// The positions with a score, the best one first, then in catalog order.
func ranking(_ scores: [Double?]) -> [Int] {
  scores.indices.filter { scores[$0] != nil }
    .sorted { (scores[$0]!, $1) > (scores[$1]!, $0) }
}

/// The ranked lists of a query over a catalog.
func lists(_ query: String, queryVector: [Float]?, items: [MixedItem], vectors: [String: [Float]])
  -> RankedLists
{
  let queryTokens = Tokenizer.tokenize(text: query)
  let tokens = items.map { $0.longText.map(Tokenizer.tokenize(text:)) }
  let long = items.indices.filter { tokens[$0] != nil }
  let corpus = BM25Corpus(
    queryTokens: queryTokens, documents: long.map { (tokens[$0]!.count, Set(tokens[$0]!)) })
  var result = RankedLists()
  result.dice = items.map { item in
    item.shortFields.map { Trigram.dice(query: query, target: $0) }.max() ?? 0
  }
  result.trigram = ranking(result.dice.map { $0 > 0 ? $0 : nil })
  let queryWords = Set(queryTokens)
  result.queryWordCount = queryWords.count
  result.wordCounts = items.indices.map { position in
    let short = items[position].shortFields.flatMap(Tokenizer.tokenize(text:))
    return queryWords.intersection(short + (tokens[position] ?? [])).count
  }
  result.bm25 = ranking(
    items.indices.map { position in
      guard let words = tokens[position] else { return nil }
      let frequency = Dictionary(words.map { ($0, 1.0) }, uniquingKeysWith: +)
      let score = corpus.score(
        weightedTermFrequency: frequency, documentLength: words.count, queryTokens: queryTokens)
      return score > 0 ? score : nil
    })
  if let queryVector {
    result.cosine = ranking(
      items.map { item in
        item.longText.map { CosineScoring.cosineSimilarity(queryVector, vectors[$0]!) }
      })
  }
  return result
}

/// The reciprocal rank that RRF gives each item of a list.
func reciprocal(_ list: [Int], count: Int) -> [Double?] {
  var values = [Double?](repeating: nil, count: count)
  for (rank, position) in list.enumerated() { values[position] = 1 / (RRF.k + Double(rank)) }
  return values
}

let catalog = BenchmarkCatalog.items

/// The words of the long text of each item that the fewest long texts have, in
/// the order of the text when the counts are equal.
let rareWords: [[String]] = {
  let words = catalog.map { item in
    Tokenizer.tokenize(text: item.block).reduce(into: [String]()) {
      if !$0.contains($1) { $0.append($1) }
    }
  }
  let frequency = Dictionary(words.joined().map { ($0, 1) }, uniquingKeysWith: +)
  return words.map { words in
    words.enumerated().sorted {
      (frequency[$0.element, default: 0], $0.offset) < (
        frequency[$1.element, default: 0], $1.offset
      )
    }.map(\.element)
  }
}()

/// The kinds of query that only an item with its long text can answer.
let longTextKinds = ["one word of the text", "two words of the text"]

/// The columns over more than one kind of query. `longTextKinds` were made for the
/// defect of "best kind" that FoundationModelsRules found, so they are apart.
let totals = ["all other queries", "all words of the text"]
let probes =
  BenchmarkIntents.all.flatMap { intent in
    intent.relevantIDs.sorted().map {
      Probe(kind: intent.kind.rawValue, text: intent.text, target: $0)
    }
  }
  + catalog.map { Probe(kind: "name", text: name(of: $0.id), target: $0.id) }
  + catalog.map { Probe(kind: "misspelled name", text: misspelled(name(of: $0.id)), target: $0.id) }
  + longTextKinds.enumerated().flatMap { index, kind in
    zip(catalog, rareWords).map { item, words in
      Probe(kind: kind, text: words.prefix(index + 1).joined(separator: " "), target: item.id)
    }
  }

let embedder = PooledEmbedder(ref: "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ")
let texts = Array(Set(catalog.map(\.block) + probes.map(\.text))).sorted()
let vectors = Dictionary(uniqueKeysWithValues: zip(texts, try await embedder.embed(texts: texts)))

let kinds = probes.map(\.kind).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
let cutoff = BenchmarkConfiguration.limit

/// A catalog of the measurement: for each round, whether the item at a position
/// has its long text.
let catalogs: [(name: String, rounds: [(Int) -> Bool])] = [
  ("one half of the items has a long text", [{ $0 % 2 != 0 }, { $0 % 2 != 1 }]),
  ("each item has a long text", [{ _ in true }]),
]

for (catalogName, rounds) in catalogs {
  for usesCosine in [false, true] {
    print(
      "\n### \(catalogName): \(usesCosine ? "BM25, embedding and trigram" : "BM25 and trigram, no embedder")\n"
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
        let items = catalog.enumerated().map { position, item in
          MixedItem(
            id: item.id, shortFields: [item.id, name(of: item.id), item.domain.rawValue],
            longText: hasLongText(position) ? item.block : nil)
        }
        for probe in probes {
          let target = items.firstIndex { $0.id == probe.target }!
          if items[target].longText == nil, longTextKinds.contains(probe.kind) { continue }
          let ranked = lists(
            probe.text, queryVector: usesCosine ? vectors[probe.text] : nil, items: items,
            vectors: vectors)
          let short = reciprocal(ranked.trigram, count: items.count)
          let bm25 = reciprocal(ranked.bm25, count: items.count)
          let cosine = reciprocal(ranked.cosine, count: items.count)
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
          if let last = hasEachWord.lastIndex(of: true), hasEachWord[..<last].contains(false) {
            wrongOrders += 1
          }
          let kind = items[target].longText == nil ? "short" : "long"
          let rank = order.firstIndex(of: target)
          ranks["\(probe.kind), \(kind)", default: []].append(rank)
          let total = longTextKinds.contains(probe.kind) ? totals[1] : totals[0]
          ranks[total, default: []].append(rank)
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
