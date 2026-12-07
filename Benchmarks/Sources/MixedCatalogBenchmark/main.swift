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

  func value(short: Double?, bm25: Double?, cosine: Double?, hasLong: Bool, longLists: Int)
    -> Double
  {
    let shortValue = short ?? 0
    let longSum = (bm25 ?? 0) + (cosine ?? 0)
    let longMean = longLists == 0 ? 0 : longSum / Double(longLists)
    return switch self {
    case .sum: shortValue + longSum
    case .itemMean: (shortValue + longSum) / Double(1 + (hasLong ? longLists : 0))
    case .kindSum: shortValue + longMean
    case .kindMean: (shortValue + longMean) / (hasLong ? 2 : 1)
    case .kindBest: max(shortValue, longMean)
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
  result.trigram = ranking(
    items.map { item in
      item.shortFields.map { Trigram.dice(query: query, target: $0) }.max().flatMap {
        $0 > 0 ? $0 : nil
      }
    })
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
let probes =
  BenchmarkIntents.all.flatMap { intent in
    intent.relevantIDs.sorted().map {
      Probe(kind: intent.kind.rawValue, text: intent.text, target: $0)
    }
  }
  + catalog.map { Probe(kind: "name", text: name(of: $0.id), target: $0.id) }
  + catalog.map { Probe(kind: "misspelled name", text: misspelled(name(of: $0.id)), target: $0.id) }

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
      ? kinds.map { "\($0), long" } : kinds.flatMap { ["\($0), short", "\($0), long"] }
    print("| rule | \(columns.joined(separator: " | ")) | all |")
    print("|---|\(String(repeating: "---|", count: columns.count + 1))")
    for rule in Rule.allCases {
      var ranks: [String: [Int?]] = [:]
      for hasLongText in rounds {
        let items = catalog.enumerated().map { position, item in
          MixedItem(
            id: item.id, shortFields: [item.id, name(of: item.id), item.domain.rawValue],
            longText: hasLongText(position) ? item.block : nil)
        }
        for probe in probes {
          let ranked = lists(
            probe.text, queryVector: usesCosine ? vectors[probe.text] : nil, items: items,
            vectors: vectors)
          let short = reciprocal(ranked.trigram, count: items.count)
          let bm25 = reciprocal(ranked.bm25, count: items.count)
          let cosine = reciprocal(ranked.cosine, count: items.count)
          let order = ranking(
            items.indices.map { position in
              let value = rule.value(
                short: short[position], bm25: bm25[position], cosine: cosine[position],
                hasLong: items[position].longText != nil, longLists: usesCosine ? 2 : 1)
              return value > 0 ? value : nil
            })
          let target = items.firstIndex { $0.id == probe.target }!
          let kind = items[target].longText == nil ? "short" : "long"
          let rank = order.firstIndex(of: target)
          ranks["\(probe.kind), \(kind)", default: []].append(rank)
          ranks["all", default: []].append(rank)
        }
      }
      let cells = (columns + ["all"]).map { column -> String in
        let values = ranks[column] ?? []
        let mean = values.map { $0.map { 1 / Double($0 + 1) } ?? 0 }.reduce(0, +)
        let found = values.count { ($0 ?? .max) < cutoff }
        return String(
          format: "%.2f / %.2f", mean / Double(values.count), Double(found) / Double(values.count))
      }
      print("| \(rule.rawValue) | \(cells.joined(separator: " | ")) |")
    }
  }
}
