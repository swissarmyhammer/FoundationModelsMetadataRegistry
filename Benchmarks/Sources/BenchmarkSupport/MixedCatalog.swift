import Foundation
import FoundationModelsExtras
@_spi(Measurement) import FoundationModelsMetadataRegistry

/// One item of a mixed catalog: items with a long text, and items with only short
/// metadata (plan.md decision #18).
public struct MixedItem: Sendable, Equatable {
  /// The id of the item.
  public let id: String

  /// The short texts of the item. The first one is the id.
  public let shortFields: [String]

  /// The long text, or `nil` for an item with only short metadata.
  public let longText: String?

  /// Makes one item.
  ///
  /// - Parameters:
  ///   - id: the id.
  ///   - shortFields: the short texts. The first one is the id.
  ///   - longText: the long text, or `nil`.
  public init(id: String, shortFields: [String], longText: String?) {
    self.id = id
    self.shortFields = shortFields
    self.longText = longText
  }
}

/// One query of `MixedCatalogBenchmark`, with the one item that it must find.
///
/// A labeled intent with two targets gives two probes, one for each target. The
/// mean reciprocal rank of the program is thus over the probes: the mean of
/// `1 / place` of the target of each probe (0 when the target is not ranked).
public struct MixedProbe: Sendable, Equatable {
  /// The kind of the query: the kind of its intent, or the name of its set.
  public let kind: String

  /// The text of the query.
  public let text: String

  /// The id of the item that the query must find.
  public let target: String
}

/// A form of the mixed catalog: for each round, whether the item at a catalog
/// position has its long text.
public struct MixedLayout: Sendable {
  /// The name of the form, for the report.
  public let name: String

  /// For each round, whether the item at a position has its long text.
  public let rounds: [@Sendable (Int) -> Bool]
}

/// The catalog and the queries of `MixedCatalogBenchmark`.
///
/// The catalog is the labeled catalog of `BenchmarkCatalog`. The short texts of an
/// item are its id, the words of its id (`BenchmarkProbes.name(of:)`) and its
/// domain. The long text is its block.
public enum MixedCatalog {
  /// The kind of query of the two rarest words of the long text of an item.
  public static let twoWordsKind = "two words of the text"

  /// The kinds of query that only an item with its long text can answer.
  public static let longTextKinds = ["one word of the text", twoWordsKind]

  /// The kinds of query of `BenchmarkProbes`: the typo set and the common-word probes.
  public static let derivedKinds = ["typo", "common word"]

  /// The columns over more than one kind of query. `longTextKinds` were made for the
  /// defect of "best kind" that FoundationModelsRules found, so they are apart. The
  /// derived kinds (`derivedKinds`) are apart too, so "all other queries" has the
  /// same probes as before them.
  public static let totals = ["all other queries", "all words of the text"] + derivedKinds

  /// The gate column of the tables of the rule of main: the probes of `twoWordsKind`
  /// whose target has no long text. The other words of the query can find other
  /// items, and the target has only its short texts against them (card 43pw642:
  /// "list files" and `fsListDirectory`).
  public static let noLongTextColumn = "two words of the text, the target has no long text"

  /// The column of `totals` that a kind of query counts in.
  ///
  /// - Parameter kind: the kind of the query.
  /// - Returns: the column.
  public static func total(of kind: String) -> String {
    if longTextKinds.contains(kind) { return totals[1] }
    return derivedKinds.contains(kind) ? kind : totals[0]
  }

  /// The column of the tables of the rule of main that a probe counts in.
  ///
  /// - Parameters:
  ///   - kind: the kind of the probe.
  ///   - targetHasLongText: whether the target of the probe has its long text.
  /// - Returns: the column, or `nil` when no column counts the probe: a probe of one
  ///   word of the text whose target has no long text.
  public static func mainRuleColumn(of kind: String, targetHasLongText: Bool) -> String? {
    guard !targetHasLongText, longTextKinds.contains(kind) else { return total(of: kind) }
    return kind == twoWordsKind ? noLongTextColumn : nil
  }

  /// The forms of the catalog. In the first form, one half of the items loses its
  /// long text, and in a second round the other half, so each item is measured in
  /// the two kinds.
  public static let layouts: [MixedLayout] = [
    MixedLayout(
      name: "one half of the items has a long text", rounds: [{ $0 % 2 != 0 }, { $0 % 2 != 1 }]),
    MixedLayout(name: "each item has a long text", rounds: [{ _ in true }]),
  ]

  /// The items of the catalog in one round.
  ///
  /// - Parameter hasLongText: whether the item at a catalog position has its long text.
  /// - Returns: the items, in the order of `BenchmarkCatalog.items`.
  public static func items(hasLongText: (Int) -> Bool) -> [MixedItem] {
    BenchmarkCatalog.items.enumerated().map { position, item in
      MixedItem(
        id: item.id,
        shortFields: [item.id, BenchmarkProbes.name(of: item.id), item.domain.rawValue],
        longText: hasLongText(position) ? item.block : nil)
    }
  }

  /// The text with no character at its middle (the index `count / 2`, from 0).
  ///
  /// - Parameter text: the text.
  /// - Returns: the text with one character less, or `text` when it is empty.
  public static func misspelled(_ text: String) -> String {
    guard !text.isEmpty else { return text }
    var characters = Array(text)
    characters.remove(at: characters.count / 2)
    return String(characters)
  }

  /// The queries: each labeled intent (one probe for each target), the name of
  /// each item, the name of each item with one letter absent, the rarest words of
  /// the long text of each item (`longTextKinds`), and the typo set and the
  /// common-word probes of `BenchmarkProbes` (`derivedKinds`).
  public static let probes: [MixedProbe] = {
    let catalog = BenchmarkCatalog.items
    let rareWords = BenchmarkProbes.wordsByRarity(of: catalog.map(\.block))
    let labeled = BenchmarkIntents.all.flatMap { intent in
      intent.relevantIDs.sorted().map {
        MixedProbe(kind: intent.kind.rawValue, text: intent.text, target: $0)
      }
    }
    let names = catalog.map {
      MixedProbe(kind: "name", text: BenchmarkProbes.name(of: $0.id), target: $0.id)
    }
    let misspelledNames = catalog.map {
      MixedProbe(
        kind: "misspelled name", text: misspelled(BenchmarkProbes.name(of: $0.id)), target: $0.id)
    }
    let textWords = longTextKinds.enumerated().flatMap { index, kind in
      zip(catalog, rareWords).map { item, words in
        MixedProbe(kind: kind, text: words.prefix(index + 1).joined(separator: " "), target: item.id)
      }
    }
    let derived = zip(derivedKinds, [BenchmarkProbes.typoIntents, BenchmarkProbes.commonWordIntents])
      .flatMap { kind, intents in
        intents.flatMap { intent in
          intent.relevantIDs.sorted().map { MixedProbe(kind: kind, text: intent.text, target: $0) }
        }
      }
    return labeled + names + misspelledNames + textWords + derived
  }()
}

/// A copy of the `.retrieval` rule of the registry on main (c4bcd92) over a
/// `MixedItem` catalog: `RetrievalScorer` and `ShortTextMatch`.
///
/// `MixedCatalogBenchmark` runs the rule many times over catalogs that it makes,
/// so it uses this copy, not a `MetadataSearcher` for each catalog. The copy has:
///
/// - the find rule and the value of a short text of `ShortTextMatch`, with the
///   S-stem of a query word (`SStem.stem`) when it shares a trigram with the word;
/// - in the trigram list, an item that a word finds before an item that only the
///   stem finds (`ShortTextMatch.Find`);
/// - BM25 over the long texts, with the terms of the query in the order of their
///   first occurrence (`RetrievalScorer.queryTerms` and `bm25Score`);
/// - the cosine of `CosineScoring.cosineSimilarity` for each item with a long text;
/// - one shared place for equal scores (`RetrievalScorer.ranking`), and the value
///   `RRF.k / (RRF.k + place)` of a place (`RetrievalScorer.kindValue`);
/// - the rule "best kind" with the kinds short (trigram), long (BM25 and cosine)
///   and meaning (cosine), and the evidence at the same value
///   (`RetrievalScorer.fuse`);
/// - the items with each rare word of the query first (`RetrievalScorer.rareWordIDs`).
///
/// `MixedCatalogCheck` and `MainRuleCopyTests` compare its order with the order of
/// `MetadataSearcher`. The copy reads the query text as it is: the registry reads
/// the ranking text of `SearchQuery(parsing:)`.
public enum MainRuleCopy {
  /// The order of a catalog for a query, and whether each item has each word of
  /// the query.
  public struct Result: Sendable, Equatable {
    /// The ranked catalog positions, the first place first.
    public let order: [Int]

    /// Whether the item at each catalog position has each word of the query, in
    /// a short text or in the long text.
    public let hasEachWord: [Bool]
  }

  /// One place of a ranked list: the catalog position, and its rank from 0.
  public struct Place: Sendable, Equatable {
    /// The catalog position.
    public let position: Int

    /// The rank from 0. Equal scores have the rank of the first of them.
    public let rank: Int
  }

  /// The positions with a score: by `isFirst`, then descending score, then
  /// ascending position. Equal keys share the rank of the first of them
  /// (`RetrievalScorer.ranking`).
  ///
  /// - Parameters:
  ///   - scores: the score of each position, or `nil` for no score.
  ///   - isFirst: whether each position is before each position for which this is
  ///     `false`, or `nil` when each position is first.
  /// - Returns: the places.
  public static func places(_ scores: [Double?], isFirst: [Bool]? = nil) -> [Place] {
    let first = isFirst ?? scores.map { _ in true }
    let scored = scores.indices.compactMap { position in
      scores[position].map { (isFirst: first[position], score: $0, position: position) }
    }
    .sorted {
      if $0.isFirst != $1.isFirst { return $0.isFirst }
      return $0.score != $1.score ? $0.score > $1.score : $0.position < $1.position
    }
    var places: [Place] = []
    for (index, entry) in scored.enumerated() {
      let previous = index > 0 ? scored[index - 1] : nil
      let isTie = previous.map { $0.isFirst == entry.isFirst && $0.score == entry.score } ?? false
      places.append(Place(position: entry.position, rank: isTie ? places[index - 1].rank : index))
    }
    return places
  }

  /// The value of each position in a ranked list: `RRF.k / (RRF.k + rank)`, so the
  /// first place gives 1 (`RetrievalScorer.kindValue`), or `nil` when the list does
  /// not rank the position.
  ///
  /// - Parameters:
  ///   - scores: the score of each position, or `nil` for no score.
  ///   - isFirst: the key of `places(_:isFirst:)`, or `nil` when each position is first.
  /// - Returns: the value of each position.
  public static func placeValues(_ scores: [Double?], isFirst: [Bool]? = nil) -> [Double?] {
    var values = [Double?](repeating: nil, count: scores.count)
    for place in places(scores, isFirst: isFirst) {
      values[place.position] = placeValue(rank: place.rank)
    }
    return values
  }

  /// The value of a rank from 0: `RRF.k / (RRF.k + rank)`.
  ///
  /// - Parameter rank: the rank from 0.
  /// - Returns: the value, 1 for the first place.
  public static func placeValue(rank: Int) -> Double {
    RRF.k / (RRF.k + Double(rank))
  }

  /// Whether one edit of Damerau makes one word from the other: one letter that is
  /// absent, added or wrong, or two neighbor letters that change places
  /// (`ShortTextMatch.isOneEdit`).
  ///
  /// - Parameters:
  ///   - first: the first word.
  ///   - second: the second word.
  /// - Returns: whether the words are one edit apart.
  public static func isOneEdit(_ first: String, _ second: String) -> Bool {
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

  /// How the words of the query find a short text (`ShortTextMatch.Find`). A later
  /// case is a better find.
  public enum Find: Comparable, Sendable {
    /// No word of the query finds the text.
    case none

    /// Only the S-stem of a query word finds the text.
    case stem

    /// A word of the text, or two words of the text with no space, is the query
    /// word; or it shares a trigram with it and contains it, or is one edit from it
    /// and is not inside it.
    case word
  }

  /// How the words of the query find a short text (`ShortTextMatch`): by a rule of
  /// `Find.word`; else by the S-stem (`SStem.stem`) of a query word, when the stem
  /// shares a trigram with the word.
  ///
  /// - Parameters:
  ///   - queryWords: the distinct words of the query.
  ///   - tokens: the words of the short text.
  /// - Returns: the find.
  public static func find(queryWords: [String], tokens: [String]) -> Find {
    let candidates = tokens + zip(tokens, tokens.dropFirst()).map { $0 + $1 }
    let findsByWord = queryWords.contains { word in
      let trigrams = Set(Tokenizer.charTrigrams(text: word))
      return candidates.contains { candidate in
        if candidate == word { return true }
        guard !trigrams.isDisjoint(with: Tokenizer.charTrigrams(text: candidate)) else {
          return false
        }
        return candidate.contains(word) || !word.contains(candidate) && isOneEdit(word, candidate)
      }
    }
    if findsByWord { return .word }
    let findsByStem = queryWords.contains { word in
      let stem = SStem.stem(word)
      let sharesTrigram = !Set(Tokenizer.charTrigrams(text: word))
        .isDisjoint(with: Tokenizer.charTrigrams(text: stem))
      return sharesTrigram && candidates.contains(stem)
    }
    return findsByStem ? .stem : .none
  }

  /// Whether a short text is found by a word of the query (`find(queryWords:tokens:)`
  /// is not `.none`).
  ///
  /// - Parameters:
  ///   - queryWords: the distinct words of the query.
  ///   - tokens: the words of the short text.
  /// - Returns: whether the text is found.
  public static func isFound(queryWords: [String], tokens: [String]) -> Bool {
    find(queryWords: queryWords, tokens: tokens) != .none
  }

  /// The find and the value of a short text in the trigram list
  /// (`ShortTextMatch.value(of:)`): `.none` and 0 when it is not found; else the
  /// Dice coefficient of the trigrams of the query and of the text; for a text with
  /// no shared trigram, the Dice coefficient of the words, where each word of the
  /// text counts one time.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - text: the short text.
  /// - Returns: the find, and the value from 0 to 1.
  public static func shortFind(query: String, text: String) -> (find: Find, value: Double) {
    let queryWords = distinctWords(of: query)
    let tokens = Tokenizer.tokenize(text: text)
    let find = find(queryWords: queryWords, tokens: tokens)
    guard find != .none else { return (.none, 0) }
    let dice = Trigram.dice(query: query, target: text)
    guard dice == 0 else { return (find, dice) }
    let (words, target) = (Set(queryWords), Set(tokens))
    return (
      find, 2 * Double(words.intersection(target).count) / Double(words.count + target.count)
    )
  }

  /// The value of a short text in the trigram list (`ShortTextMatch.score(of:)`):
  /// the value of `shortFind(query:text:)`.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - text: the short text.
  /// - Returns: the value, from 0 to 1.
  public static func shortValue(query: String, text: String) -> Double {
    shortFind(query: query, text: text).value
  }

  /// The distinct words of a text, in the order of their first occurrence.
  ///
  /// - Parameter text: the text.
  /// - Returns: the words.
  static func distinctWords(of text: String) -> [String] {
    var seen: Set<String> = []
    return Tokenizer.tokenize(text: text).filter { seen.insert($0).inserted }
  }

  /// The BM25 score of each item (`RetrievalScorer.bm25Score`), or `nil` for an
  /// item that BM25 does not rank (no long text, or a score of 0).
  ///
  /// - Parameters:
  ///   - queryWords: the distinct words of the query, in the order of the query.
  ///   - longTokens: the tokens of the long text of each item, or `nil`.
  /// - Returns: the score of each item.
  static func bm25Scores(queryWords: [String], longTokens: [[String]?]) -> [Double?] {
    let documents = longTokens.compactMap(\.self).filter { !$0.isEmpty }.map(Set.init)
    let documentCount = Double(documents.count)
    let totalLength = longTokens.reduce(0) { $0 + ($1?.count ?? 0) }
    let averageLength = Double(totalLength) / Double(max(1, documents.count))
    let terms: [(word: String, idf: Double)] = queryWords.compactMap { word in
      let df = Double(documents.count { $0.contains(word) })
      guard df > 0 else { return nil }
      return (word, log(1.0 + (documentCount - df + 0.5) / (df + 0.5)))
    }
    return longTokens.map { tokens in
      guard let tokens, !terms.isEmpty, averageLength > 0 else { return nil }
      let counts = Dictionary(tokens.map { ($0, 1) }, uniquingKeysWith: +)
      let lengthNorm =
        BM25.k1 * (1.0 - BM25.b + BM25.b * Double(tokens.count) / averageLength)
      var total = 0.0
      for term in terms {
        guard let count = counts[term.word] else { continue }
        let frequency = Double(count)
        total = total + term.idf * frequency * (BM25.k1 + 1.0) / (frequency + lengthNorm)
      }
      return total > 0 ? total : nil
    }
  }

  /// The rare words of a query (`RetrievalScorer.rareWordIDs`): the words that fewer
  /// than one half of the long texts have. `nil` when no item is first: the query
  /// has no rare word, or no item has one of its words.
  ///
  /// - Parameters:
  ///   - queryWords: the distinct words of the query.
  ///   - itemWords: the words of each item, in a short text or in the long text.
  ///   - longSets: the words of each long text with at least one word.
  /// - Returns: the rare words, or `nil`.
  static func rareWords(queryWords: [String], itemWords: [Set<String>], longSets: [Set<String>])
    -> Set<String>?
  {
    var rare: Set<String> = []
    for word in queryWords {
      guard itemWords.contains(where: { $0.contains(word) }) else { return nil }
      let frequency = longSets.count { $0.contains(word) }
      if frequency + frequency < longSets.count { rare.insert(word) }
    }
    return rare.isEmpty ? nil : rare
  }

  /// The order of a catalog for a query, with the rule of main.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - items: the catalog.
  ///   - queryVector: the vector of the query, or `nil` to rank with no cosine.
  ///   - vectors: the vector of each long text.
  /// - Returns: the order, and whether each item has each word of the query.
  public static func order(
    _ query: String, items: [MixedItem], queryVector: [Float]?, vectors: [String: [Float]]
  ) -> Result {
    let queryWords = distinctWords(of: query)
    let longTokens = items.map { $0.longText.map(Tokenizer.tokenize(text:)) }
    let longSets = longTokens.compactMap(\.self).filter { !$0.isEmpty }.map(Set.init)
    let itemWords = items.indices.map { position in
      Set(items[position].shortFields.flatMap(Tokenizer.tokenize(text:)))
        .union(longTokens[position] ?? [])
    }

    // The best short text of an item: a word find before a stem find, then the value.
    let bestText = items.map { item in
      item.shortFields.map { shortFind(query: query, text: $0) }.max { $0 < $1 }
    }
    let trigram = bestText.map { find -> Double? in
      let value = find?.value ?? 0
      return value > 0 ? value : nil
    }
    let bm25 = bm25Scores(queryWords: queryWords, longTokens: longTokens)
    let cosine: [Double?]? = queryVector.map { queryVector in
      items.map { item in
        item.longText.flatMap { vectors[$0] }.map {
          CosineScoring.cosineSimilarity(queryVector, $0)
        }
      }
    }

    // The kinds of `RetrievalScorer.withRanking`: short, long and meaning.
    let short = [placeValues(trigram, isFirst: bestText.map { $0?.find != .stem })]
    let meaning = cosine.map { [placeValues($0)] } ?? []
    let kinds = [short, [placeValues(bm25)] + meaning, meaning]
    var best = [Double](repeating: 0, count: items.count)
    var evidence = [Double](repeating: 0, count: items.count)
    for lists in kinds {
      for position in items.indices {
        let values = lists.compactMap { $0[position] }
        guard !values.isEmpty else { continue }
        let sum = values.reduce(0.0, +)
        best[position] = max(best[position], sum / Double(values.count))
        evidence[position] += sum
      }
    }

    let rare = rareWords(queryWords: queryWords, itemWords: itemWords, longSets: longSets)
    let isFirst = itemWords.map { words in rare.map { $0.isSubset(of: words) } ?? false }
    let order = items.indices.filter { best[$0] > 0 }.sorted {
      if isFirst[$0] != isFirst[$1] { return isFirst[$0] }
      if best[$0] != best[$1] { return best[$0] > best[$1] }
      return evidence[$0] != evidence[$1] ? evidence[$0] > evidence[$1] : $0 < $1
    }
    let queryWordSet = Set(queryWords)
    return Result(order: order, hasEachWord: itemWords.map { queryWordSet.isSubset(of: $0) })
  }
}

/// A `MixedItem` as an item of the registry: the short texts after the id are the
/// text values of the key `shortKey`, and the long text is the body.
public struct MixedSearchItem: SearchableMetadata {
  /// The metadata key of the short texts after the id.
  public static let shortKey = "short"

  /// The item.
  public let item: MixedItem

  /// Makes an item of the registry.
  ///
  /// - Parameter item: the item.
  public init(_ item: MixedItem) {
    self.item = item
  }

  public var id: String { item.id }

  /// The long text, or the id for an item with no long text.
  public func renderBlock() -> String {
    item.longText ?? item.id
  }

  /// The long text, or `nil`.
  public func renderBody(from block: String) -> String? {
    item.longText
  }

  public var searchMetadata: SearchMetadata {
    SearchMetadata([Self.shortKey: .list(item.shortFields.dropFirst().map { .text($0) })])
  }
}

/// The check of `MainRuleCopy` against the registry.
public enum MixedCatalogCheck {
  /// The ids of the `.retrieval` search of `MetadataSearcher` for each query, over a
  /// mixed catalog.
  ///
  /// - Parameters:
  ///   - items: the catalog.
  ///   - queries: the queries.
  ///   - embedder: the embedder, or `nil` for BM25 and trigram only.
  /// - Returns: the ranked ids of each query.
  public static func registryOrders(
    items: [MixedItem], queries: [String], embedder: (any PooledEmbedding)?
  ) async throws -> [String: [String]] {
    let searcher = MetadataSearcher<MixedSearchItem>(
      items: [], mode: .retrieval,
      signals: embedder == nil ? [.bm25, .trigram] : SearchSignal.all, embedder: embedder)
    await searcher.update(items: items.map(MixedSearchItem.init))
    await searcher.waitForEmbeddings()
    var orders: [String: [String]] = [:]
    for query in Set(queries) {
      let page = try await searcher.search(
        query: SearchQuery(parsing: query, timeZone: .gmt), limit: items.count, snippetLength: nil)
      orders[query] = page.hits.map(\.id)
    }
    return orders
  }

  /// A pair of the option `--places` with no `=` between the query and the target.
  public struct PlacePairError: Error, CustomStringConvertible {
    /// The pair as the command line gives it.
    public let pair: String

    /// The error, for the log.
    public var description: String { "--places: the pair `\(pair)` has no `=` (query=target)" }
  }

  /// The pairs of the option `--places` of `MixedCatalogBenchmark`: each pair is
  /// `query=target`, and a `;` separates two pairs.
  ///
  /// - Parameter text: the value of the option.
  /// - Returns: each query with the target whose place the run writes.
  /// - Throws: `PlacePairError` for a pair with no `=`.
  public static func placePairs(_ text: String) throws -> [(query: String, target: String)] {
    try text.split(separator: ";").map { pair in
      guard let separator = pair.lastIndex(of: "=") else {
        throw PlacePairError(pair: String(pair))
      }
      return (String(pair[..<separator]), String(pair[pair.index(after: separator)...]))
    }
  }

  /// The queries whose order in `MainRuleCopy` is not the order of the registry.
  ///
  /// - Parameters:
  ///   - items: the catalog.
  ///   - queries: the queries.
  ///   - embedder: the embedder, or `nil` for BM25 and trigram only.
  ///   - vectors: the vector of each long text and of each query, for the copy. It
  ///     is not read when `embedder` is `nil`.
  /// - Returns: each query with a different order, with the two orders.
  public static func differences(
    items: [MixedItem], queries: [String], embedder: (any PooledEmbedding)?,
    vectors: [String: [Float]]
  ) async throws -> [(query: String, copy: [String], registry: [String])] {
    let registry = try await registryOrders(items: items, queries: queries, embedder: embedder)
    return Array(Set(queries)).sorted().compactMap { query in
      let copy = MainRuleCopy.order(
        query, items: items, queryVector: embedder == nil ? nil : vectors[query], vectors: vectors
      ).order.map { items[$0].id }
      let other = registry[query] ?? []
      return copy == other ? nil : (query, copy, other)
    }
  }
}
