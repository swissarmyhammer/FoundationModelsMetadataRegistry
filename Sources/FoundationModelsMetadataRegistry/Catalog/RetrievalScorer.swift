import Foundation

/// The `.retrieval` ranking of a `MetadataIndex` (plan.md §5, decision #18).
///
/// Each signal reads the kind of text that it is good on:
///
/// - Trigram: the Dice coefficient of the query and each short text alone, for a
///   short text that a word of the query finds (`ShortTextMatch`). The best text
///   is the score of the item. One shared trigram is not sufficient: `commit`
///   does not find the value `MIT`.
/// - BM25: the formula and the constants of `BM25Corpus`, over the long texts,
///   with the rare words of the query (each word when none is rare; see
///   `rareOrEachTerm(of:in:)`).
/// - Cosine: `CosineScoring.cosineSimilarity` with the same sequential `Float`
///   arithmetic, over the parts of the query and of the long text. The best pair is the score.
///
/// **The fusion is the rule "best kind".** Each list gives an item its
/// reciprocal rank, `1 / (RRF.k + rank)`. The short value is the one of the
/// trigram list. The long value is the mean of the BM25 list and the cosine
/// list, over the lists that rank the item. The better one is the value of the
/// item. Thus an item with no long text, or with no metadata that matches, is
/// not behind an item that is in more lists, and an item that only the
/// embedding finds (a paraphrase, with no word of the query) is not behind each
/// item that BM25 finds by a common word. There is no weight and no threshold.
///
/// The source of "the lists that rank the item" (in place of each list in use)
/// is a measurement: `Benchmarks/Results/2026-12-08-long-value`. A paraphrase
/// target that BM25 did not rank got at most one half of the value of the
/// first place, so it was behind each item that BM25 found.
///
/// **The items that have each rare word of the query are first.** A word is a
/// whole token, in a short text or in the long text. A word is rare when fewer
/// than one half of the long texts have it: then its weight of Robertson and
/// Sparck Jones, `log((N - n + 0.5) / (n + 0.5))`, the IDF of the first BM25, is
/// above zero. So the line is where the weight changes its sign, and there is no
/// number of this package. A query with no rare word puts no item first. Without
/// this key, an item with each word of the query was behind an item with fewer
/// words; with all words in place of the rare words, a long text with "what",
/// "is" and "it" was before the short item that the query means. This applies
/// when BM25 and trigram are both in use. At the same value, the catalog order
/// decides.
///
/// The source of the rule is a measurement: `MixedCatalogBenchmark` of the
/// `Benchmarks` package, with its result in
/// `Benchmarks/Results/2026-12-06-mixed-catalog`. The catalog is the labeled
/// catalog of 62 items, and the embedder is Qwen3-Embedding-0.6B-4bit-DWQ.
///
/// The source of `RRF.k = 60` is Cormack, Clarke and Buettcher, "Reciprocal
/// Rank Fusion outperforms Condorcet and individual Rank Learning Methods",
/// SIGIR 2009: a pilot test there chose 60. The ranks of the paper start at 1.
/// The ranks here start at 0, as in FoundationModelsRanker.
///
/// `BM25Corpus.score` adds the terms of the query in the order of a `Set`. This
/// scorer adds them in the order of their first occurrence in the query, so a
/// sum can differ from it in the last bits.
///
/// The scan over the entries runs on all cores (`ParallelWork`).
enum RetrievalScorer {
  /// One ranked position of the catalog.
  struct ScoredPosition: Sendable, Equatable {
    /// The position in `MetadataIndex.ids`.
    let position: Int

    /// The fused value, from 0 to 1. The first place of its kind gives 1.
    let score: Double

    /// The raw score of each signal.
    let signals: Signals
  }

  /// One term of a query that some long text has, with its IDF.
  private struct QueryTerm: Sendable {
    /// The term id.
    let id: UInt32

    /// The inverse document frequency of the term.
    let idf: Double
  }

  /// Ranks `index` for `query`.
  ///
  /// - Parameters:
  ///   - index: the index to rank.
  ///   - query: the search query.
  ///   - queryVectors: the vectors of the parts of the query, or `nil` to rank with no
  ///     cosine signal.
  ///   - signals: the signals in use.
  ///   - limit: the maximum count of positions to return.
  ///   - candidates: the positions to rank, in ascending order, or `nil` to
  ///     rank each position. The ranks are made among the candidates; the
  ///     word statistics of BM25 are those of the whole index.
  /// - Returns: at most `limit` ranked positions, best first. Only positions
  ///   that at least one fused signal ranked.
  static func topMatches<Item>(
    in index: MetadataIndex<Item>,
    query: String,
    queryVectors: PreparedQueryVectors?,
    signals: Set<SearchSignal>,
    limit: Int,
    candidates: [Int]? = nil,
  ) -> [ScoredPosition] {
    rankedMatches(
      in: index, query: query, queryVectors: queryVectors, signals: signals, limit: limit,
      candidates: candidates
    ).positions
  }

  /// Ranks `index` for `query`, as `topMatches`, and counts each position that a
  /// fused signal ranked. The scorer orders each candidate before it cuts the
  /// order at `limit`, so the count costs nothing more.
  ///
  /// - Parameters: the parameters of `topMatches`.
  /// - Returns: at most `limit` ranked positions, best first, and the count of
  ///   each ranked position before the cut.
  static func rankedMatches<Item>(
    in index: MetadataIndex<Item>,
    query: String,
    queryVectors: PreparedQueryVectors?,
    signals: Set<SearchSignal>,
    limit: Int,
    candidates: [Int]? = nil,
  ) -> (positions: [ScoredPosition], count: Int) {
    let count = candidates?.count ?? index.count
    guard limit > 0, count > 0 else { return ([], 0) }

    let terms = rareOrEachTerm(of: queryTerms(query, in: index), in: index)
    let averageLength =
      Double(index.lexicon.totalLength) / Double(max(1, index.lexicon.documentCount))
    let rareIDs = signals.isSuperset(of: [.bm25, .trigram]) ? rareWordIDs(query, in: index) : nil
    let shortMatch = ShortTextMatch(query: query)
    let trigramSet = shortMatch.queryTrigrams
    let shortWordIDs = shortMatch.wordsWithNoTrigram.compactMap { index.lexicon.termID($0) }
    let trigramIDs = trigramSet.compactMap { index.lexicon.trigramID($0) }.sorted()
    let queryTrigramCount = trigramSet.count

    let bm25 = UnsafeMutableBufferPointer<Double>.allocate(capacity: count)
    let trigram = UnsafeMutableBufferPointer<Double>.allocate(capacity: count)
    let cosine = UnsafeMutableBufferPointer<Double>.allocate(capacity: count)
    let hasCosine = UnsafeMutableBufferPointer<Bool>.allocate(capacity: count)
    let hasRareWords = UnsafeMutableBufferPointer<Bool>.allocate(capacity: count)
    defer {
      hasRareWords.deallocate()
      bm25.deallocate()
      trigram.deallocate()
      cosine.deallocate()
      hasCosine.deallocate()
    }
    let outputs = (
      bm25: SendableBuffer(bm25), trigram: SendableBuffer(trigram),
      cosine: SendableBuffer(cosine), hasCosine: SendableBuffer(hasCosine),
      hasRareWords: SendableBuffer(hasRareWords)
    )

    ParallelWork.forEachChunk(count: count) { range in
      for position in range {
        let slot = index.slotOrder[candidates?[position] ?? position]
        guard let entry = index.entries[slot] else {
          preconditionFailure("RetrievalScorer: a position names a free slot")
        }
        entry.features.words.withUnsafeBufferPointer { words in
          outputs.bm25[position] = bm25Score(
            words, terms: terms, averageLength: averageLength)
          outputs.trigram[position] = trigramScore(
            words, queryIDs: trigramIDs, queryCount: queryTrigramCount)
        }
        // The stored trigrams find the texts that share a trigram with the query,
        // and the words decide which of them are found.
        if outputs.trigram[position] > 0
          || shortWordIDs.contains(where: entry.features.contains(termID:))
        {
          outputs.trigram[position] =
            entry.metadata.shortTexts(id: entry.item.id).map(shortMatch.score(of:)).max() ?? 0
        }
        outputs.hasRareWords[position] =
          rareIDs?.allSatisfy(entry.features.contains(termID:)) ?? false
        if let queryVectors,
          let score = index.vectors.bestPart(slot: slot, query: queryVectors)?.score
        {
          outputs.cosine[position] = score
          outputs.hasCosine[position] = true
        } else {
          outputs.cosine[position] = 0.0
          outputs.hasCosine[position] = false
        }
      }
    }

    let short =
      signals.contains(.trigram)
      ? [ranking(count: count) { trigram[$0] > 0.0 ? trigram[$0] : nil }] : []
    let words =
      signals.contains(.bm25)
      ? [ranking(count: count) { bm25[$0] > 0.0 ? bm25[$0] : nil }] : []
    let meaning =
      queryVectors != nil && signals.contains(.cosine)
      ? [ranking(count: count) { hasCosine[$0] ? cosine[$0] : nil }] : []
    let fused = fuse(kinds: [short, words + meaning], count: count) { hasRareWords[$0] }
    let positions = fused.order.prefix(limit).map { position in
      ScoredPosition(
        position: candidates?[position] ?? position,
        score: fused.scores[position],
        signals: Signals(
          bm25: bm25[position], trigram: trigram[position], cosine: cosine[position]),
      )
    }
    return (positions, fused.order.count)
  }

  /// The ids of the rare words of `query` (see `RetrievalScorer`), or `nil` when
  /// no entry is first: the query has no rare word, or the lexicon does not have
  /// one of them.
  private static func rareWordIDs<Item>(_ query: String, in index: MetadataIndex<Item>)
    -> [UInt32]?
  {
    var ids: [UInt32] = []
    for word in Set(Tokenizer.tokenize(text: query)) {
      guard let id = index.lexicon.termID(word) else { return nil }
      if isRare(id, in: index) { ids.append(id) }
    }
    return ids.isEmpty ? nil : ids
  }

  /// Whether a term is rare: fewer than one half of the long texts have it. Then
  /// its weight of Robertson and Sparck Jones is above zero (see
  /// `RetrievalScorer`). The one rule of "rare" for the first key and for BM25.
  ///
  /// - Parameters:
  ///   - id: the term id.
  ///   - index: the index.
  /// - Returns: whether the term is rare.
  private static func isRare<Item>(_ id: UInt32, in index: MetadataIndex<Item>) -> Bool {
    let frequency = Int(index.lexicon.documentFrequency[Int(id)])
    return frequency + frequency < Int(index.lexicon.documentCount)
  }

  /// The distinct terms of `query` that some long text has, in the order of
  /// their first occurrence, with their IDF as `BM25Corpus` computes it.
  ///
  /// A term that no entry contains scores nothing in any entry, so it is
  /// left out.
  /// The terms that BM25 reads: the rare terms of the query, or each term when
  /// the query has no rare term. A term is rare when fewer than one half of the
  /// long texts have it, the line of the rule "each rare word first". So a common
  /// word ("the", "my") gives an item no BM25 place, and an item that only the
  /// embedding finds is not behind each item with a common word of the query.
  ///
  /// - Parameters:
  ///   - terms: the terms of the query that some long text has.
  ///   - index: the index.
  /// - Returns: the terms.
  private static func rareOrEachTerm<Item>(of terms: [QueryTerm], in index: MetadataIndex<Item>)
    -> [QueryTerm]
  {
    let rare = terms.filter { isRare($0.id, in: index) }
    return rare.isEmpty ? terms : rare
  }

  private static func queryTerms<Item>(_ query: String, in index: MetadataIndex<Item>)
    -> [QueryTerm]
  {
    let documentCount = Double(index.lexicon.documentCount)
    var seen = Set<String>()
    return Tokenizer.tokenize(text: query).compactMap { token in
      guard seen.insert(token).inserted, let id = index.lexicon.termID(token) else { return nil }
      let df = Double(index.lexicon.documentFrequency[Int(id)])
      guard df > 0 else { return nil }
      return QueryTerm(id: id, idf: log(1.0 + (documentCount - df + 0.5) / (df + 0.5)))
    }
  }

  /// The BM25 score of one entry, as `BM25Corpus.score` computes it.
  private static func bm25Score(
    _ words: UnsafeBufferPointer<UInt32>,
    terms: [QueryTerm],
    averageLength: Double,
  ) -> Double {
    guard !terms.isEmpty, averageLength > 0 else { return 0.0 }
    let termCount = Int(words[DocumentFeatures.Header.termCount])
    let documentLength = Double(words[DocumentFeatures.Header.length])
    let lengthNorm = BM25.k1 * (1.0 - BM25.b + BM25.b * documentLength / averageLength)
    let idsStart = DocumentFeatures.headerCount
    var total = 0.0
    for term in terms {
      guard let offset = find(term.id, in: words, from: idsStart, to: idsStart + termCount)
      else { continue }
      let termFrequency = Double(words[offset + termCount])
      guard termFrequency != 0.0 else { continue }
      total = total + term.idf * termFrequency * (BM25.k1 + 1.0) / (termFrequency + lengthNorm)
    }
    return total
  }

  /// The trigram score of one entry: the Dice coefficient of its best short
  /// text.
  private static func trigramScore(
    _ words: UnsafeBufferPointer<UInt32>,
    queryIDs: [UInt32],
    queryCount: Int,
  ) -> Double {
    let countsStart = DocumentFeatures.trigramCountsStart(
      termCount: Int(words[DocumentFeatures.Header.termCount]))
    let countsEnd = countsStart + Int(words[DocumentFeatures.Header.shortTextCount])
    var start = countsEnd
    var best = 0.0
    for place in countsStart..<countsEnd {
      let targetCount = Int(words[place])
      let shared = intersectionCount(queryIDs, words, from: start, to: start + targetCount)
      best = max(best, dice(shared: shared, queryCount: queryCount, targetCount: targetCount))
      start += targetCount
    }
    return best
  }

  /// The Dice coefficient, as `Trigram.dice(querySet:targetSet:)` computes it.
  private static func dice(shared: Int, queryCount: Int, targetCount: Int) -> Double {
    guard queryCount > 0, targetCount > 0 else { return 0.0 }
    return 2.0 * Double(shared) / Double(queryCount + targetCount)
  }

  /// The count of `sortedIDs` that are in `words[from..<to]`, which is sorted.
  private static func intersectionCount(
    _ sortedIDs: [UInt32],
    _ words: UnsafeBufferPointer<UInt32>,
    from start: Int,
    to end: Int,
  ) -> Int {
    var shared = 0
    var low = start
    for id in sortedIDs {
      low = lowerBound(id, in: words, from: low, to: end)
      guard low < end else { break }
      if words[low] == id {
        shared += 1
        low += 1
      }
    }
    return shared
  }

  /// The index of `id` in `words[from..<to]`, which is sorted, or `nil`.
  static func find(
    _ id: UInt32, in words: UnsafeBufferPointer<UInt32>, from start: Int, to end: Int,
  ) -> Int? {
    let index = lowerBound(id, in: words, from: start, to: end)
    return index < end && words[index] == id ? index : nil
  }

  /// The first index of `words[from..<to]`, which is sorted, whose value is
  /// not less than `id`.
  private static func lowerBound(
    _ id: UInt32, in words: UnsafeBufferPointer<UInt32>, from start: Int, to end: Int,
  ) -> Int {
    var low = start
    var high = end
    while low < high {
      let middle = (low + high) / 2
      if words[middle] < id { low = middle + 1 } else { high = middle }
    }
    return low
  }

  /// The positions that `score` gives a score, by descending score, then ascending position.
  private static func ranking(count: Int, _ score: (Int) -> Double?) -> [Int] {
    var scored: [(score: Double, position: Int)] = []
    for position in 0..<count {
      if let value = score(position) { scored.append((value, position)) }
    }
    scored.sort { $0.score != $1.score ? $0.score > $1.score : $0.position < $1.position }
    return scored.map(\.position)
  }

  /// Fuses the rankings with the rule "best kind" (see `RetrievalScorer`).
  ///
  /// - Parameters:
  ///   - kinds: the rankings in use of each kind of text.
  ///   - count: the count of positions.
  ///   - isFirst: whether a position is before each position for which this is
  ///     `false`.
  /// - Returns: the value of each position, from 0 to 1, and the ranked
  ///   positions: by `isFirst`, then descending value, then ascending position.
  private static func fuse(kinds: [[[Int]]], count: Int, isFirst: (Int) -> Bool)
    -> (scores: [Double], order: [Int])
  {
    var best = [Double](repeating: 0.0, count: count)
    for rankings in kinds {
      var sum = [Double](repeating: 0.0, count: count)
      // The count of the lists of the kind that rank each position.
      var lists = [Int](repeating: 0, count: count)
      for ranking in rankings {
        for (rank, position) in ranking.enumerated() {
          // `RRF.k` times the reciprocal rank, so that the first place gives 1.
          sum[position] += RRF.k / (RRF.k + Double(rank))
          lists[position] += 1
        }
      }
      for position in 0..<count where lists[position] > 0 {
        best[position] = max(best[position], sum[position] / Double(lists[position]))
      }
    }
    var order = (0..<count).filter { best[$0] > 0.0 }
    order.sort {
      if isFirst($0) != isFirst($1) { return isFirst($0) }
      return best[$0] != best[$1] ? best[$0] > best[$1] : $0 < $1
    }
    return (best, order)
  }
}
