import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// `RetrievalScorer` ranks as a direct form of its rule, written with the
/// primitives of FoundationModelsRanker as in `MixedCatalogBenchmark`: the same
/// ids in the same order, the same values and the same signals, over random
/// catalogs, random queries and random vectors.
@Suite
struct RetrievalScorerReferenceTests {
  /// A catalog item with a free id, free tags and a free block. An empty block
  /// is an item with no long text.
  struct ParityItem: SearchableMetadata {
    let id: String
    let block: String
    var tags: [String] = []

    func renderBlock() -> String {
      block
    }

    var searchMetadata: SearchMetadata {
      SearchMetadata([SearchMetadata.Key.tags: .list(tags.map { .text($0) })])
    }
  }

  /// A deterministic random generator (SplitMix64), so a failure repeats.
  struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
      state &+= 0x9E37_79B9_7F4A_7C15
      var value = state
      value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
      value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
      return value ^ (value >> 31)
    }
  }

  /// The words of the random texts: plain words, code identifiers, numbers,
  /// punctuation and non-ASCII words.
  static let words = [
    "deploy", "deployment", "build", "builder", "getUser", "HTTPResponse", "sha256", "utf8",
    "commit", "commits", "push", "pull_request", "merge-conflict", "foo.bar", "don't",
    "kubernetes", "k8s", "café", "naïve", "über", "日本語", "テスト", "error", "errors",
    "search", "searcher", "index", "indexes", "vector", "embed", "embedding", "the", "a",
    "of", "and", "to", "42", "3.14", "-", "--", "...", "x", "yz", "session", "transcript",
  ]

  /// A random text of `count` words.
  static func text(words count: Int, using generator: inout SeededGenerator) -> String {
    (0..<count).map { _ in words.randomElement(using: &generator)! }.joined(separator: " ")
  }

  /// A random catalog of `count` items with blocks of up to `maxWords` words.
  static func catalog(count: Int, maxWords: Int, using generator: inout SeededGenerator)
    -> [ParityItem]
  {
    (0..<count).map { index in
      ParityItem(
        id: "\(words.randomElement(using: &generator)!)-\(index)",
        block: Bool.random(using: &generator)
          ? "" : text(words: Int.random(in: 1...maxWords, using: &generator), using: &generator),
        tags: (0..<Int.random(in: 0...3, using: &generator)).map { _ in
          text(words: 2, using: &generator)
        },
      )
    }
  }

  /// Gives about two thirds of the entries of `index` a random vector of
  /// `dimension` floats, and a few entries a vector of another dimension.
  static func embed(
    _ index: inout MetadataIndex<ParityItem>, dimension: Int, using generator: inout SeededGenerator,
  ) {
    for id in index.ids {
      let roll = Int.random(in: 0..<12, using: &generator)
      guard roll < 8, index.entry(forID: id)!.hasTextToEmbed else { continue }
      let size = roll == 0 ? dimension + 1 : roll == 1 ? 0 : dimension
      let vector = (0..<size).map { _ in Float.random(in: -1...1, using: &generator) }
      let digest = index.entry(forID: id)!.digests.embeddedText
      index.setParts(
        [EmbeddedPart(digest: digest, range: 0..<0, vector: vector)], forID: id,
        embeddedTextDigest: digest)
    }
  }

  /// One item of the reference ranking.
  struct Expected {
    let id: String
    let value: Double
    let signals: Signals
  }

  /// The reciprocal rank of each position with a score, times `RRF.k`. A position
  /// with `isFirst` is before each position without it (the trigram list: a word
  /// find before a stem find).
  static func places(_ scores: [Double?], isFirst: [Bool]? = nil) -> [Double] {
    let first = (isFirst ?? scores.map { _ in true }).map { $0 ? 1 : 0 }
    let order = scores.indices.filter { scores[$0] != nil }
      .sorted { (first[$0], scores[$0]!, $1) > (first[$1], scores[$1]!, $0) }
    var values = [Double](repeating: 0, count: scores.count)
    // Equal keys share the place of the first of them.
    var rank = 0
    for (index, position) in order.enumerated() {
      let previous = index > 0 ? order[index - 1] : position
      if (first[position], scores[position]!) != (first[previous], scores[previous]!) {
        rank = index
      }
      values[position] = RRF.k / (RRF.k + Double(rank))
    }
    return values
  }

  /// The items with each rare word of the query, and then the rule "best kind", in
  /// their direct form.
  static func reference(
    _ index: MetadataIndex<ParityItem>, query: String, queryVector: [Float]?,
    signals: Set<SearchSignal>,
    limit: Int,
  ) -> [Expected] {
    let items = index.ids.compactMap { index.item(forID: $0) }
    let queryTokens = Tokenizer.tokenize(text: query)
    let tokens = items.map { Tokenizer.tokenize(text: $0.block) }
    // As in the scorer, only a word that some long text has counts, each one
    // time, in the order of the query.
    let longSets = tokens.filter { !$0.isEmpty }.map(Set.init)
    var seen: Set<String> = []
    let knownTokens = queryTokens.filter { word in
      longSets.contains { $0.contains(word) } && seen.insert(word).inserted
    }
    let bm25Tokens = knownTokens
    let corpus = BM25Corpus(
      queryTokens: bm25Tokens,
      documents: tokens.filter { !$0.isEmpty }.map { ($0.count, Set($0)) })
    let shortMatch = ShortTextMatch(query: query)
    // The best text of an item: a word find before a stem find, then the Dice value.
    let best = items.map { item in ([item.id] + item.tags).map(shortMatch.value(of:)).max() }
    let trigram = best.map { $0?.dice ?? 0 }
    // One term at a time, in the order of the query, as the scorer adds them.
    // `BM25Corpus.score` adds the terms of one call in the order of a `Set`, which
    // each process seeds at random, so a sum of many terms in one call can differ
    // in its last bits from run to run, and swap two near-equal ranks.
    let bm25 = tokens.map { words -> Double in
      guard !words.isEmpty else { return 0 }
      let frequency = Dictionary(words.map { ($0, 1.0) }, uniquingKeysWith: +)
      return bm25Tokens.reduce(0.0) { sum, token in
        sum
          + corpus.score(
            weightedTermFrequency: frequency, documentLength: words.count, queryTokens: [token])
      }
    }
    let cosine: [Double?] = items.map { item in
      queryVector.flatMap { vector in
        index.embedding(forID: item.id).map { CosineScoring.cosineSimilarity(vector, $0) }
      }
    }
    let short =
      signals.contains(.trigram)
      ? places(trigram.map { $0 > 0 ? $0 : nil }, isFirst: best.map { $0?.find != .stem })
      : trigram.map { _ in 0 }
    var long: [[Double]] = []
    if signals.contains(.bm25) { long.append(places(bm25.map { $0 > 0 ? $0 : nil })) }
    if queryVector != nil, signals.contains(.cosine) { long.append(places(cosine)) }
    // The long value is the mean over the long lists in use.
    // The long value is the mean over the lists that rank the item (a place gives
    // a value above 0). The cosine list is also a kind of its own, so a weak BM25
    // place does not lower an item below its cosine value. The evidence (the sum
    // over each list of each kind) decides at the same value.
    let cosineValue =
      queryVector != nil && signals.contains(.cosine) ? places(cosine) : cosine.map { _ in 0 }
    let ranked = items.indices.map { position in long.map { $0[position] }.filter { $0 > 0 } }
    let values = items.indices.map { position in
      let lists = ranked[position]
      let mean = lists.isEmpty ? 0 : lists.reduce(0, +) / Double(lists.count)
      return max(short[position], mean, cosineValue[position])
    }
    let evidence = items.indices.map { position in
      short[position] + ranked[position].reduce(0, +) + cosineValue[position]
    }
    // A word is rare when fewer than one half of the long texts have it.
    let longTexts = tokens.filter { !$0.isEmpty }.map(Set.init)
    let rare = Set(queryTokens).filter { word in
      2 * longTexts.count { $0.contains(word) } < longTexts.count
    }
    let readsWords = signals.isSuperset(of: [.bm25, .trigram]) && !rare.isEmpty
    let hasEachWord = items.indices.map { position in
      let short = ([items[position].id] + items[position].tags).flatMap(Tokenizer.tokenize(text:))
      return readsWords && rare.isSubset(of: tokens[position] + short) ? 1 : 0
    }
    return values.indices.filter { values[$0] > 0 }
      .sorted {
        (hasEachWord[$0], values[$0], evidence[$0], $1)
          > (hasEachWord[$1], values[$1], evidence[$1], $0)
      }
      .prefix(limit)
      .map { position in
        Expected(
          id: items[position].id, value: values[position],
          signals: Signals(
            bm25: bm25[position], trigram: trigram[position], cosine: cosine[position] ?? 0))
      }
  }

  /// Asserts that the scorer and the reference agree on `index`.
  static func expectParity(
    _ index: MetadataIndex<ParityItem>,
    query: String,
    queryVector: [Float]?,
    signals: Set<SearchSignal>,
    limit: Int,
  ) {
    let expected = reference(
      index, query: query, queryVector: queryVector, signals: signals, limit: limit)
    let scored = RetrievalScorer.topMatches(
      in: index, query: query, queryVectors: queryVector.map { PreparedQueryVectors([$0]) },
      signals: signals, limit: limit)

    #expect(scored.map { index.ids[$0.position] } == expected.map(\.id), "query: \(query)")
    for (mine, theirs) in zip(scored, expected) {
      #expect(abs(mine.score - theirs.value) <= 1e-12, "value of \(theirs.id)")
      #expect(mine.signals.trigram == theirs.signals.trigram, "trigram of \(theirs.id)")
      #expect(mine.signals.cosine == theirs.signals.cosine, "cosine of \(theirs.id)")
      #expect(
        abs(mine.signals.bm25 - theirs.signals.bm25) <= 1e-12 * max(1, abs(theirs.signals.bm25)),
        "bm25 of \(theirs.id)")
    }
  }

  @Test(arguments: [1, 2, 3, 4, 5])
  func agreesWithTheReferenceOnASmallRandomCatalog(seed: UInt64) {
    var generator = SeededGenerator(state: seed)
    var index = MetadataIndex(
      items: Self.catalog(count: 60, maxWords: 30, using: &generator), onDiagnostic: { _ in })
    Self.embed(&index, dimension: 8, using: &generator)
    for _ in 0..<10 {
      let query = Self.text(words: Int.random(in: 0...4, using: &generator), using: &generator)
      let vector = (0..<8).map { _ in Float.random(in: -1...1, using: &generator) }
      Self.expectParity(
        index, query: query, queryVector: vector, signals: SearchSignal.all, limit: 60)
      Self.expectParity(index, query: query, queryVector: nil, signals: SearchSignal.all, limit: 7)
      Self.expectParity(
        index, query: query, queryVector: vector,
        signals: [.bm25, .cosine], limit: 60)
    }
  }

  /// A word that no long text has is not a BM25 term: with only common words
  /// besides it, BM25 reads each common word, as the scorer does.
  @Test
  func agreesWithTheReferenceForAnUnseenWordBesideCommonWords() {
    let items = [
      ParityItem(id: "cat", block: "the cat sleeps"),
      ParityItem(id: "dog", block: "the dog runs"),
      ParityItem(id: "bird", block: "the bird sings"),
    ]
    let index = MetadataIndex(items: items, onDiagnostic: { _ in })
    Self.expectParity(
      index, query: "the qwertyuiop", queryVector: nil, signals: SearchSignal.all, limit: 10)
  }

  @Test
  func agreesWithTheReferenceOnACatalogLargeEnoughToScoreInParallel() {
    var generator = SeededGenerator(state: 99)
    var index = MetadataIndex(
      items: Self.catalog(count: 3_000, maxWords: 80, using: &generator), onDiagnostic: { _ in })
    Self.embed(&index, dimension: 16, using: &generator)
    for _ in 0..<4 {
      let query = Self.text(words: Int.random(in: 1...5, using: &generator), using: &generator)
      let vector = (0..<16).map { _ in Float.random(in: -1...1, using: &generator) }
      Self.expectParity(
        index, query: query, queryVector: vector, signals: SearchSignal.all, limit: 3_000)
    }
  }

  @Test
  func agreesWithTheReferenceAfterSomeItemsAreAddedChangedAndRemoved() {
    var generator = SeededGenerator(state: 7)
    let items = Self.catalog(count: 80, maxWords: 25, using: &generator)
    var index = MetadataIndex(items: items, onDiagnostic: { _ in })
    Self.embed(&index, dimension: 4, using: &generator)

    let changed = items.prefix(10).map {
      ParityItem(id: $0.id, block: Self.text(words: 12, using: &generator))
    }
    let added = (0..<10).map {
      ParityItem(id: "added-\($0)", block: Self.text(words: 9, using: &generator))
    }
    index.apply(
      upserting: changed + added, removing: items.suffix(15).map(\.id), onDiagnostic: { _ in })
    // A removed slot is taken again by a later entry.
    index.apply(
      upserting: [ParityItem(id: "late", block: "deploy the searcher")], removing: [],
      onDiagnostic: { _ in })

    for _ in 0..<10 {
      let query = Self.text(words: Int.random(in: 1...4, using: &generator), using: &generator)
      let vector = (0..<4).map { _ in Float.random(in: -1...1, using: &generator) }
      Self.expectParity(
        index, query: query, queryVector: vector, signals: SearchSignal.all, limit: 200)
    }
  }
}
