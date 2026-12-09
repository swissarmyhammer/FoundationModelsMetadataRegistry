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
// name of each item, the name of each item with one letter absent, and the two
// derived sets of `BenchmarkProbes`: the typo set and the common-word probes.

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

/// The words of an id: `gitCherryPick` gives `git cherry pick`
/// (`BenchmarkProbes.name(of:)`).
func name(of id: String) -> String {
  BenchmarkProbes.name(of: id)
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
/// The rare words of `words`: a word that fewer than one half of the long texts
/// have. The rule of `RetrievalScorer.isRare(_:in:)` of the registry.
func rareWords<Words: Sequence<String>>(_ words: Words, in longSets: [Set<String>]) -> [String] {
  words.filter { word in
    let frequency = longSets.count { $0.contains(word) }
    return frequency + frequency < longSets.count
  }
}

/// Whether BM25 reads only the rare words of a query (`--rare-bm25`), as the
/// registry does after card 01M9BC94NGJZNN7DSM8F8059R8: a word is rare when
/// fewer than one half of the long texts have it; a query with no rare word
/// gives each word.
let rareBM25 = CommandLine.arguments.contains("--rare-bm25")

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
        weightedTermFrequency: frequency, documentLength: words.count, queryTokens: bm25Tokens)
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
let rareWords: [[String]] = BenchmarkProbes.wordsByRarity(of: catalog.map(\.block))

/// The kinds of query that only an item with its long text can answer.
let longTextKinds = ["one word of the text", "two words of the text"]

/// The kinds of query of `BenchmarkProbes`: the typo set and the common-word probes.
let derivedKinds = ["typo", "common word"]

/// The columns over more than one kind of query. `longTextKinds` were made for the
/// defect of "best kind" that FoundationModelsRules found, so they are apart. The
/// derived kinds (`derivedKinds`) are apart too, so "all other queries" has the
/// same probes as before them.
let totals = ["all other queries", "all words of the text"] + derivedKinds

/// The column of `totals` that a kind of query counts in.
func total(of kind: String) -> String {
  if longTextKinds.contains(kind) { return totals[1] }
  return derivedKinds.contains(kind) ? kind : totals[0]
}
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
  + zip(derivedKinds, [BenchmarkProbes.typoIntents, BenchmarkProbes.commonWordIntents]).flatMap {
    kind, intents in
    intents.flatMap { intent in
      intent.relevantIDs.sorted().map { Probe(kind: kind, text: intent.text, target: $0) }
    }
  }

/// The embedder: the MLX model of the run of 2026-12-06, or the Core ML model
/// after `--coreml-embedder`, for example the embedder of the hosts from the
/// local cache.
let embedder: PooledEmbedder = {
  let arguments = CommandLine.arguments
  if let index = arguments.firstIndex(of: "--coreml-embedder"), index + 1 < arguments.count {
    return PooledEmbedder(
      ref: ModelRef(arguments[index + 1]), pool: ModelPool(loader: CoreMLModelLoader()))
  }
  return PooledEmbedder(ref: "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ")
}()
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
          // The derived kinds do not count here, so the count has the probes of before.
          if let last = hasEachWord.lastIndex(of: true), hasEachWord[..<last].contains(false),
            !derivedKinds.contains(probe.kind)
          {
            wrongOrders += 1
          }
          let kind = items[target].longText == nil ? "short" : "long"
          let rank = order.firstIndex(of: target)
          ranks["\(probe.kind), \(kind)", default: []].append(rank)
          ranks[total(of: probe.kind), default: []].append(rank)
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
  /// word is not found.
  case wordNotInside = "as before, and not a field inside the query word"
  /// As `wordNotInside`, but the query word with no last letter is found: a plural
  /// finds its word.
  case lastLetter = "as before, but the query word with no last letter is found"

  func passes(queryWords: [String], field: String) -> Bool {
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
          $0.contains(word) || isOneEdit(word, $0)
        }
      case .wordWithTrigram, .wordNotInside, .lastLetter:
        (words + zip(words, words.dropFirst()).map { $0 + $1 }).contains {
          if $0 == word { return true }
          guard !own.isDisjoint(with: Tokenizer.charTrigrams(text: $0)) else { return false }
          return $0.contains(word)
            || isOneEdit(word, $0)
              && (self == .wordWithTrigram || !word.contains($0)
                || self == .lastLetter && word.hasPrefix($0))
        }
      }
    }
  }
}

/// The value of a short field in the trigram list: 0 when the field is not found.
/// A found field with no trigram, of fewer than three letters, has the Dice
/// coefficient of the words in place of the trigrams.
func shortScore(_ found: Found, _ query: String, _ field: String) -> Double {
  let queryWords = Tokenizer.tokenize(text: query)
  guard found.passes(queryWords: queryWords, field: field) else { return 0 }
  let dice = Trigram.dice(query: query, target: field)
  guard dice == 0, found != .oneTrigram else { return dice }
  let (a, b) = (Set(queryWords), Set(Tokenizer.tokenize(text: field)))
  return 2 * Double(a.intersection(b).count) / Double(a.count + b.count)
}

/// Whether one edit of Damerau (an absent, added or wrong letter, or two swapped
/// letters) makes one word from the other.
func isOneEdit(_ first: String, _ second: String) -> Bool {
  let (a, b) = (Array(first), Array(second))
  guard abs(a.count - b.count) <= 1 else { return false }
  let start = zip(a, b).prefix { $0 == $1 }.count
  let (x, y) = (a[start...], b[start...])
  if x.count != y.count {
    return x.count > y.count ? x.dropFirst().elementsEqual(y) : y.dropFirst().elementsEqual(x)
  }
  if x.dropFirst().elementsEqual(y.dropFirst()) { return true }
  return x.count >= 2 && x.prefix(2).reversed().elementsEqual(y.prefix(2))
    && x.dropFirst(2).elementsEqual(y.dropFirst(2))
}

print("\n### When a short field is found: trigram alone, over the short fields\n")
print("Each cell is: mean reciprocal rank / part of the targets that are found / items found.\n")
// A license on each item, as a catalog of skills has it.
let licensed = catalog.map {
  MixedItem(
    id: $0.id, shortFields: [$0.id, name(of: $0.id), $0.domain.rawValue, "MIT"], longText: nil)
}
print("| rule | \(kinds.joined(separator: " | ")) |")
print("|---|\(String(repeating: "---|", count: kinds.count))")
for found in Found.allCases {
  let cells = kinds.map { kind -> String in
    let own = probes.filter { $0.kind == kind }
    var (mean, hits, count) = (0.0, 0, 0)
    for probe in own {
      let queryWords = Tokenizer.tokenize(text: probe.text)
      let order = ranking(
        licensed.map { item in
          let best =
            item.shortFields.filter { found.passes(queryWords: queryWords, field: $0) }
            .map { Trigram.dice(query: probe.text, target: $0) }.max() ?? 0
          return best > 0 ? best : nil
        })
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

// MARK: - The order key, with the trigram rule

/// What puts some items first, before the rule "best kind".
enum OrderKey: String {
  /// Nothing: only "best kind".
  case none = "N"
  /// The items with each word of the query.
  case each = "A"
  /// The items with each rare word of the query. A word is rare when fewer than
  /// one half of the long texts have it: then its weight of Robertson and Sparck
  /// Jones, `log((N - n + 0.5) / (n + 0.5))`, the IDF of the first BM25, is above
  /// zero. A query with no rare word puts no item first.
  case rare = "I"
}

/// The long value of an item, from its BM25 value and its cosine value.
enum LongValue {
  /// The mean over the long lists in use: the rule of 2026-12-06. A list that
  /// does not rank the item gives 0.
  case mean
  /// The better one of the two values.
  case better
  /// The mean over only the lists that rank the item.
  case rankedMean
  /// The better one of `rankedMean` and the cosine value: a weak BM25 place
  /// does not lower an item below its cosine value (the rule of card
  /// 01M9BEG0X2B4M0XHEMN8ADAWV4).
  case rankedMeanOrCosine

  /// The long value.
  func value(bm25: Double?, cosine: Double?, longLists: Int) -> Double {
    let ranked = [bm25, cosine].compactMap(\.self)
    switch self {
    case .mean:
      return longLists == 0 ? 0 : ranked.reduce(0, +) / Double(longLists)
    case .better:
      return ranked.max() ?? 0
    case .rankedMean:
      return ranked.isEmpty ? 0 : ranked.reduce(0, +) / Double(ranked.count)
    case .rankedMeanOrCosine:
      let mean = LongValue.rankedMean.value(bm25: bm25, cosine: cosine, longLists: longLists)
      return max(mean, cosine ?? 0)
    }
  }
}

/// The short value of an item (the candidates of card 01M9BEG0X2B4M0XHEMN8ADAWV4,
/// `Results/2026-12-09-paraphrase-candidates`).
enum ShortValue {
  /// The value of the place in the trigram list.
  case place
  /// Candidate 1a: the value of the place times the Dice value.
  case placeTimesDice
  /// Candidate 1a, the other form: the Dice value alone.
  case dice
  /// Candidate 1b: the mean over the trigram list and the cosine list, over the
  /// lists that rank the item.
  case meanWithCosine
  /// Candidate 1c: the value of the place for a find with a whole word of the
  /// query as a word of a short field; for each other find, the value of 1b.
  case wholeWordOrMeanWithCosine
  /// Candidate 1c-dice: the value of the place for a find with a whole word of
  /// the query as a word of a short field; for each other find, the Dice value.
  case wholeWordOrDice
  /// Candidate 1d: the value of the place for a find with a RARE whole word of the
  /// query, or for a find of a query word that no item of the catalog has (a typo);
  /// for each other find, the Dice value.
  case rareWholeWordOrTypoOrDice
}

/// What decides at the same value.
enum TieKey {
  /// Nothing: the catalog order.
  case none
  /// The evidence of the registry: the sum of the values of each kind. The
  /// cosine list is in the long kind and in the meaning kind, so it counts two
  /// times (three times with `ShortValue.meanWithCosine`).
  case evidence
  /// Candidate 2a: the sum of the values of each list, each list one time.
  case evidenceOnce
  /// Candidate 2b: the cosine value.
  case cosine
}

/// One form of the ranking: a trigram rule, an order key and a long value.
struct Variant {
  let name: String
  let found: Found
  let key: OrderKey
  var long: LongValue = .mean
  var short: ShortValue = .place
  var tie: TieKey = .none
}

let variants = [
  Variant(name: "main now: one trigram, A", found: .oneTrigram, key: .each),
  Variant(name: "S2, N", found: .lastLetter, key: .none),
  Variant(name: "S2, A", found: .lastLetter, key: .each),
  Variant(name: "S2, I", found: .lastLetter, key: .rare),
  Variant(name: "S2, I, long: the better value", found: .lastLetter, key: .rare, long: .better),
  Variant(
    name: "S2, I, long: the mean of the lists that rank it", found: .lastLetter, key: .rare,
    long: .rankedMean),
  Variant(
    name: "S2, I, long: the mean of the lists that rank it, or cosine", found: .lastLetter,
    key: .rare, long: .rankedMeanOrCosine),
  Variant(
    name: "main: as before, and the evidence at a tie", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, tie: .evidence),
  Variant(
    name: "1a: main, short value: place times Dice", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, short: .placeTimesDice, tie: .evidence),
  Variant(
    name: "1a-dice: main, short value: Dice", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, short: .dice, tie: .evidence),
  Variant(
    name: "1b: main, short value: mean of trigram and cosine", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, short: .meanWithCosine, tie: .evidence),
  Variant(
    name: "2a: main, each list one time in the evidence", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, tie: .evidenceOnce),
  Variant(
    name: "2b: main, the cosine value at a tie", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, tie: .cosine),
  Variant(
    name: "1b+2a: 1b, and each list one time in the evidence", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, short: .meanWithCosine, tie: .evidenceOnce),
  Variant(
    name: "1c: main, short value: place for a whole word, else 1b", found: .lastLetter,
    key: .rare, long: .rankedMeanOrCosine, short: .wholeWordOrMeanWithCosine, tie: .evidence),
  Variant(
    name: "1c+2a: 1c, and each list one time in the evidence", found: .lastLetter, key: .rare,
    long: .rankedMeanOrCosine, short: .wholeWordOrMeanWithCosine, tie: .evidenceOnce),
  Variant(
    name: "1c-dice: main, short value: place for a whole word, else Dice", found: .lastLetter,
    key: .rare, long: .rankedMeanOrCosine, short: .wholeWordOrDice, tie: .evidence),
  Variant(
    name: "1d: main, short value: place for a rare whole word or a typo, else Dice",
    found: .lastLetter, key: .rare, long: .rankedMeanOrCosine, short: .rareWholeWordOrTypoOrDice,
    tie: .evidence),
]

/// The order of a catalog for a query, and whether each item has each word.
func order(
  _ query: String, items: [MixedItem], variant: Variant, queryVector: [Float]?,
  vectors: [String: [Float]]
) -> (order: [Int], hasEachWord: [Bool]) {
  var ranked = lists(query, queryVector: queryVector, items: items, vectors: vectors)
  ranked.dice = items.map { item in
    item.shortFields.map { shortScore(variant.found, query, $0) }.max() ?? 0
  }
  ranked.trigram = ranking(ranked.dice.map { $0 > 0 ? $0 : nil })
  let count = items.count
  let short = reciprocal(ranked.trigram, count: count)
  let bm25 = reciprocal(ranked.bm25, count: count)
  let cosine = reciprocal(ranked.cosine, count: count)
  let longLists = queryVector == nil ? 1 : 2
  let queryWords = Set(Tokenizer.tokenize(text: query))
  // Candidates 1c and 1c-dice: whether a word of the query is a word of a short field.
  let hasWholeWord = items.map { item in
    item.shortFields.contains { !queryWords.isDisjoint(with: Tokenizer.tokenize(text: $0)) }
  }
  // Candidate 1d: a rare word of the query is a word of a short field, or a word of
  // the query that no item has (in a short field or in the long text) finds a field.
  let catalogWords = Set(
    items.flatMap { item in
      item.shortFields.flatMap(Tokenizer.tokenize(text:))
        + (item.longText.map(Tokenizer.tokenize(text:)) ?? [])
    })
  let longSetsOfItems = items.compactMap { $0.longText.map { Set(Tokenizer.tokenize(text: $0)) } }
  let rareQueryWords = Set(rareWords(queryWords, in: longSetsOfItems))
  let unknownWords = queryWords.subtracting(catalogWords)
  let keepsPlace = items.map { item in
    item.shortFields.contains { field in
      !rareQueryWords.isDisjoint(with: Tokenizer.tokenize(text: field))
        || unknownWords.contains { variant.found.passes(queryWords: [$0], field: field) }
    }
  }
  // The values of this program are the values of the registry over `RRF.k`.
  let shortList = items.indices.map { position -> Double? in
    short[position].map { value in
      switch variant.short {
      case .place, .meanWithCosine, .wholeWordOrMeanWithCosine: value
      case .placeTimesDice: value * ranked.dice[position]
      case .dice: ranked.dice[position] / RRF.k
      case .wholeWordOrDice: hasWholeWord[position] ? value : ranked.dice[position] / RRF.k
      case .rareWholeWordOrTypoOrDice:
        keepsPlace[position] ? value : ranked.dice[position] / RRF.k
      }
    }
  }
  // The lists of the short kind of each item.
  let shortKind = items.indices.map { position -> [Double?] in
    let withCosine =
      switch variant.short {
      case .meanWithCosine: true
      case .wholeWordOrMeanWithCosine: shortList[position] != nil && !hasWholeWord[position]
      default: false
      }
    return withCosine ? [shortList[position], cosine[position]] : [shortList[position]]
  }
  let shortSum = shortKind.map { $0.compactMap(\.self).reduce(0, +) }
  let shortValue = items.indices.map { position -> Double in
    let lists = shortKind[position].count { $0 != nil }
    return lists == 0 ? 0 : shortSum[position] / Double(lists)
  }
  let values = items.indices.map { position in
    max(
      shortValue[position],
      variant.long.value(bm25: bm25[position], cosine: cosine[position], longLists: longLists))
  }
  let ties = items.indices.map { position -> Double in
    let (b, c) = (bm25[position] ?? 0, cosine[position] ?? 0)
    return switch variant.tie {
    case .none: 0
    case .evidence: shortSum[position] + b + c + (variant.long == .rankedMeanOrCosine ? c : 0)
    case .evidenceOnce: (shortList[position] ?? 0) + b + c
    case .cosine: c
    }
  }
  let itemWords = items.map { item in
    Set(item.shortFields.flatMap(Tokenizer.tokenize(text:)))
      .union(item.longText.map(Tokenizer.tokenize(text:)) ?? [])
  }
  let longTexts = items.compactMap { $0.longText.map { Set(Tokenizer.tokenize(text: $0)) } }
  let rare = Set(rareWords(queryWords, in: longTexts))
  let hasEachWord = itemWords.map { queryWords.isSubset(of: $0) }
  let isFirst = items.indices.map { position -> Int in
    switch variant.key {
    case .none: 0
    case .each: hasEachWord[position] ? 1 : 0
    case .rare: !rare.isEmpty && rare.isSubset(of: itemWords[position]) ? 1 : 0
    }
  }
  let order = items.indices.filter { values[$0] > 0 }.sorted {
    (isFirst[$0], values[$0], ties[$0], $1) > (isFirst[$1], values[$1], ties[$1], $0)
  }
  return (order, hasEachWord)
}

/// Whether an item with each word is behind an item without.
func isWrong(_ result: (order: [Int], hasEachWord: [Bool])) -> Bool {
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

print("\n### The order key, with the trigram rule: the labeled catalog\n")
print(
  "Each cell is: mean reciprocal rank / part of the targets in the first \(cutoff); then the wrong orders.\n"
)
print("| catalog | embedder | form | \(totals.joined(separator: " | ")) | wrong orders |")
print("|---|---|---|\(String(repeating: "---|", count: totals.count))---:|")
for (catalogName, rounds) in catalogs {
  for usesCosine in [false, true] {
    for variant in variants {
      var ranks: [String: [Int?]] = [:]
      var wrong = 0
      for hasLongText in rounds {
        let items = catalog.enumerated().map { position, item in
          MixedItem(
            id: item.id, shortFields: [item.id, name(of: item.id), item.domain.rawValue],
            longText: hasLongText(position) ? item.block : nil)
        }
        for probe in probes {
          let target = items.firstIndex { $0.id == probe.target }!
          if items[target].longText == nil, longTextKinds.contains(probe.kind) { continue }
          let result = order(
            probe.text, items: items, variant: variant,
            queryVector: usesCosine ? allVectors[probe.text] : nil, vectors: allVectors)
          // The derived kinds do not count here, so the count has the probes of before.
          if isWrong(result), !derivedKinds.contains(probe.kind) { wrong += 1 }
          ranks[total(of: probe.kind), default: []].append(result.order.firstIndex(of: target))
        }
      }
      let cells = totals.map { column -> String in
        let values = ranks[column] ?? []
        let mean = values.map { $0.map { 1 / Double($0 + 1) } ?? 0 }.reduce(0, +)
        let found = values.count { ($0 ?? .max) < cutoff }
        return String(
          format: "%.2f / %.2f", mean / Double(values.count), Double(found) / Double(values.count))
      }
      print(
        "| \(catalogName) | \(usesCosine ? "yes" : "no") | \(variant.name) | \(cells.joined(separator: " | ")) | \(wrong) |"
      )
    }
  }
}

print("\n### The order key, with the trigram rule: the cases\n")
print(
  "Each cell is: the place of the right item (1 is first, - is not found); the first item when it is not first; the count of items found.\n"
)
let caseHeader = [false, true].flatMap { cosine in
  variants.map { "\($0.name)\(cosine ? ", embedder" : "")" }
}
print("| case | query | right item | \(caseHeader.joined(separator: " | ")) |")
print("|---|---|---|\(String(repeating: "---|", count: caseHeader.count))")
var caseTotals = [Double](repeating: 0, count: caseHeader.count)
var caseWrong = [Int](repeating: 0, count: caseHeader.count)
for item in cases2 {
  var cells: [String] = []
  for (column, (cosine, variant)) in [false, true].flatMap({ c in variants.map { (c, $0) } })
    .enumerated()
  {
    let result = order(
      item.query, items: item.items, variant: variant,
      queryVector: cosine ? allVectors[item.query] : nil, vectors: allVectors)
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
