import Foundation

/// The `.retrieval` ranking of a `MetadataIndex` (plan.md §5, decision #18).
///
/// Each signal reads the kind of text that it is good on:
///
/// - Trigram: the Dice coefficient of the query and each short text alone, for a
///   short text that a word of the query finds (`ShortTextMatch`). The best text
///   is the score of the item. One shared trigram is not sufficient: `commit`
///   does not find the value `MIT`. In the trigram list, an item that a word
///   finds is before an item that only the S-stem of a word finds
///   (`ShortTextMatch.Find`). This key is before the Dice value in the trigram
///   list only, not before the fused value. Thus it does not lower an item that
///   the long list or the cosine list ranks: the value of the item is the best
///   value of its kinds.
/// - BM25: the formula and the constants of `BM25Corpus`, over the long texts.
/// - Cosine: `CosineScoring.cosineSimilarity` with the same sequential `Float`
///   arithmetic, over the parts of the query and of the long text. The best pair is the score.
///
/// **The fusion is the rule "best kind".** Each list gives an item its
/// reciprocal rank, `1 / (RRF.k + rank)`; equal scores share one rank. The short
/// value is the one of the trigram list. The long value is the mean of the BM25
/// list and the cosine list, over the lists that rank the item, and the cosine
/// value alone is a third kind, a floor. The best one is the value of the item,
/// and at the same value the item with more evidence is first
/// (`Benchmarks/Results/2026-12-08-fusion-fix`). Thus
/// an item with no long text, or with no metadata that matches, is not behind
/// an item that is in more lists. There is no weight and no threshold.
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
  struct QueryTerm: Sendable {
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
    guard limit > 0, (candidates?.count ?? index.count) > 0 else { return ([], 0) }
    return withRanking(
      in: index, query: query, queryVectors: queryVectors, signals: signals,
      candidates: candidates
    ) { ranking in
      let positions = ranking.fused.order.prefix(limit).map { position in
        ScoredPosition(
          position: candidates?[position] ?? position,
          score: ranking.fused.scores[position],
          signals: ranking.signals(at: position),
        )
      }
      return (positions, ranking.fused.order.count)
    }
  }

  /// The values of one rank of `rankedMatches`, which `body` reads. The
  /// buffers live only during `body`.
  struct Ranking {
    /// The count of ranked candidates.
    let count: Int

    /// The terms of the query that some long text has.
    let terms: [QueryTerm]

    /// The mean length of a long text.
    let averageLength: Double

    /// The ids of the rare words of the query, or `nil` when no entry is first.
    let rareIDs: [UInt32]?

    /// The rule of the trigram signal for the query.
    let shortMatch: ShortTextMatch

    /// The raw BM25 score of each candidate.
    let bm25: UnsafeMutableBufferPointer<Double>

    /// The raw trigram score of each candidate.
    let trigram: UnsafeMutableBufferPointer<Double>

    /// The raw cosine score of each candidate.
    let cosine: UnsafeMutableBufferPointer<Double>

    /// Whether each candidate has each rare word of the query.
    let hasRareWords: UnsafeMutableBufferPointer<Bool>

    /// Whether only the S-stem of a query word finds the best short text of each
    /// candidate (`ShortTextMatch.Find.stem`).
    let isStemFind: UnsafeMutableBufferPointer<Bool>

    /// The rankings of each kind: short (trigram), long (BM25 and cosine), and
    /// meaning (cosine).
    let kinds: [[[Place]]]

    /// The fused value, the evidence and the order of the candidates.
    let fused: (scores: [Double], evidence: [Double], order: [Int])

    /// The raw score of each signal of the candidate at `position`.
    func signals(at position: Int) -> Signals {
      Signals(bm25: bm25[position], trigram: trigram[position], cosine: cosine[position])
    }
  }

  /// Ranks `index` for `query` and gives the values of the rank to `body`.
  ///
  /// - Parameters: the parameters of `topMatches`, with no limit.
  ///   - body: reads the values of the rank.
  /// - Returns: the value of `body`.
  static func withRanking<Item, Result>(
    in index: MetadataIndex<Item>,
    query: String,
    queryVectors: PreparedQueryVectors?,
    signals: Set<SearchSignal>,
    candidates: [Int]?,
    _ body: (Ranking) -> Result,
  ) -> Result {
    let count = candidates?.count ?? index.count
    let terms = queryTerms(query, in: index)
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
    let isStemFind = UnsafeMutableBufferPointer<Bool>.allocate(capacity: count)
    defer {
      isStemFind.deallocate()
      hasRareWords.deallocate()
      bm25.deallocate()
      trigram.deallocate()
      cosine.deallocate()
      hasCosine.deallocate()
    }
    let outputs = (
      bm25: SendableBuffer(bm25), trigram: SendableBuffer(trigram),
      cosine: SendableBuffer(cosine), hasCosine: SendableBuffer(hasCosine),
      hasRareWords: SendableBuffer(hasRareWords), isStemFind: SendableBuffer(isStemFind)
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
        outputs.isStemFind[position] = false
        if outputs.trigram[position] > 0
          || shortWordIDs.contains(where: entry.features.contains(termID:))
        {
          let best = entry.metadata.shortTexts(id: entry.item.id).map(shortMatch.value(of:)).max()
          outputs.trigram[position] = best?.dice ?? 0
          outputs.isStemFind[position] = best?.find == .stem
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
      ? [
        ranking(count: count, isFirst: { !isStemFind[$0] }) {
          trigram[$0] > 0.0 ? trigram[$0] : nil
        }
      ] : []
    let words =
      signals.contains(.bm25)
      ? [ranking(count: count) { bm25[$0] > 0.0 ? bm25[$0] : nil }] : []
    let meaning =
      queryVectors != nil && signals.contains(.cosine)
      ? [ranking(count: count) { hasCosine[$0] ? cosine[$0] : nil }] : []
    // The cosine list is also a kind of its own: a weak BM25 place does not
    // lower an item below its cosine value (card 01M9BEG0X2B4M0XHEMN8ADAWV4).
    let kinds = [short, words + meaning, meaning]
    let fused = fuse(kinds: kinds, count: count) { hasRareWords[$0] }
    return body(
      Ranking(
        count: count, terms: terms, averageLength: averageLength, rareIDs: rareIDs,
        shortMatch: shortMatch, bm25: bm25, trigram: trigram, cosine: cosine,
        hasRareWords: hasRareWords, isStemFind: isStemFind, kinds: kinds, fused: fused))
  }

  /// The ids of the rare words of `query` (see `RetrievalScorer`), or `nil` when
  /// no entry is first: the query has no rare word, or the lexicon does not have
  /// one of them.
  static func rareWordIDs<Item>(_ query: String, in index: MetadataIndex<Item>)
    -> [UInt32]?
  {
    let documentCount = index.lexicon.documentCount
    var ids: [UInt32] = []
    for word in Set(Tokenizer.tokenize(text: query)) {
      guard let id = index.lexicon.termID(word) else { return nil }
      let frequency = Int(index.lexicon.documentFrequency[Int(id)])
      if frequency + frequency < documentCount { ids.append(id) }
    }
    return ids.isEmpty ? nil : ids
  }

  /// The distinct terms of `query` that some long text has, in the order of
  /// their first occurrence, with their IDF as `BM25Corpus` computes it.
  ///
  /// A term that no entry contains scores nothing in any entry, so it is
  /// left out.
  static func queryTerms<Item>(_ query: String, in index: MetadataIndex<Item>)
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
  static func bm25Score(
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

  /// The positions that `score` gives a score: by `isFirst`, then descending
  /// score, then ascending position.
  ///
  /// - Parameters:
  ///   - count: the count of positions.
  ///   - isFirst: whether a position is before each position for which this is
  ///     `false`. Each position is first when it is not given.
  ///   - score: the score of a position, or `nil` when the list does not rank it.
  /// - Returns: the places.
  private static func ranking(
    count: Int, isFirst: (Int) -> Bool = { _ in true }, _ score: (Int) -> Double?,
  ) -> [Place] {
    var scored: [(isFirst: Bool, score: Double, position: Int)] = []
    for position in 0..<count {
      if let value = score(position) { scored.append((isFirst(position), value, position)) }
    }
    scored.sort {
      if $0.isFirst != $1.isFirst { return $0.isFirst }
      return $0.score != $1.score ? $0.score > $1.score : $0.position < $1.position
    }
    // Equal keys share the place of the first of them: a tie, for example a
    // constant embedding, gives no item a better place (card 01M9BEG0X2B4M0XHEMN8ADAWV4).
    var places: [Place] = []
    for (index, entry) in scored.enumerated() {
      let previous = index > 0 ? scored[index - 1] : nil
      let isTie = previous.map { $0.isFirst == entry.isFirst && $0.score == entry.score } ?? false
      places.append(Place(position: entry.position, rank: isTie ? places[index - 1].rank : index))
    }
    return places
  }

  /// One place of a ranked list: the position, and its rank from 0. Equal scores
  /// have the same rank.
  struct Place: Sendable, Equatable {
    /// The position in the candidates.
    let position: Int

    /// The rank from 0.
    let rank: Int
  }

  /// Fuses the rankings with the rule "best kind" (see `RetrievalScorer`).
  ///
  /// The value of a kind is the mean over the lists of the kind that RANK the
  /// item, so a list that does not rank it does not lower it. The value of the
  /// item is the best value of its kinds. At the same value, the item with more
  /// evidence (the sum of its values over each list) is first, so an item that
  /// two lists rank is before an item that one list ranks.
  ///
  /// - Parameters:
  ///   - kinds: the rankings in use of each kind of text.
  ///   - count: the count of positions.
  ///   - isFirst: whether a position is before each position for which this is
  ///     `false`.
  /// - Returns: the value of each position, from 0 to 1, and the ranked
  ///   positions: by `isFirst`, then descending value, then descending
  ///   evidence, then ascending position.
  private static func fuse(kinds: [[[Place]]], count: Int, isFirst: (Int) -> Bool)
    -> (scores: [Double], evidence: [Double], order: [Int])
  {
    var best = [Double](repeating: 0.0, count: count)
    var evidence = [Double](repeating: 0.0, count: count)
    for rankings in kinds {
      let kind = kindValue(rankings, count: count)
      for position in 0..<count where kind.lists[position] > 0 {
        best[position] = max(best[position], kind.sum[position] / Double(kind.lists[position]))
        evidence[position] += kind.sum[position]
      }
    }
    var order = (0..<count).filter { best[$0] > 0.0 }
    order.sort {
      if isFirst($0) != isFirst($1) { return isFirst($0) }
      if best[$0] != best[$1] { return best[$0] > best[$1] }
      return evidence[$0] != evidence[$1] ? evidence[$0] > evidence[$1] : $0 < $1
    }
    return (best, evidence, order)
  }

  /// The values of one kind: for each position, the sum of its values over the
  /// lists of the kind, and the count of the lists of the kind that rank it.
  /// The value of the kind is the sum over the count.
  ///
  /// - Parameters:
  ///   - rankings: the rankings of the kind.
  ///   - count: the count of positions.
  /// - Returns: the sum and the count of lists of each position.
  static func kindValue(_ rankings: [[Place]], count: Int) -> (sum: [Double], lists: [Int]) {
    var sum = [Double](repeating: 0.0, count: count)
    var lists = [Int](repeating: 0, count: count)
    for ranking in rankings {
      for place in ranking {
        // `RRF.k` times the reciprocal rank, so that the first place gives 1.
        sum[place.position] += RRF.k / (RRF.k + Double(place.rank))
        lists[place.position] += 1
      }
    }
    return (sum, lists)
  }
}
