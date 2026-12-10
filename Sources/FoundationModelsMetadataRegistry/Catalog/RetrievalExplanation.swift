/// The facts of one `.retrieval` rank, for a measurement of the ranking rule
/// (card 01M9BEG0X2B4M0XHEMN8ADAWV4). Only a measurement reads it: an app reads
/// `SearchPage`.
///
/// `MetadataSearcher.explainRetrieval(query:)` makes it with the same query
/// vectors, the same signals and the same scorer as a search, so its order is
/// the order of the search.
@_spi(Measurement)
public struct RetrievalExplanation: Sendable {
  /// One term of the query that some long text has.
  public struct Term: Sendable {
    /// The term, as the tokenizer gives it.
    public let text: String

    /// The inverse document frequency of the term, as BM25 computes it.
    public let idf: Double
  }

  /// The part of the BM25 score of an item that one term of the query gives.
  public struct TermScore: Sendable {
    /// The term.
    public let text: String

    /// The BM25 score of the item for this term alone.
    public let score: Double
  }

  /// The facts of one ranked item.
  public struct Row: Sendable {
    /// The id of the item.
    public let id: String

    /// The place of the item in the fused order, from 1.
    public let place: Int

    /// Whether the item has each rare word of the query, so it is before each
    /// item that does not.
    public let hasRareWords: Bool

    /// The fused value: the best value of the kinds.
    public let value: Double

    /// The sum of the kind sums: the trigram value, plus the BM25 and cosine
    /// values, plus the cosine value again. So the cosine value counts two
    /// times. At the same value, the item with more evidence is first.
    public let evidence: Double

    /// The value of the short kind (the trigram list), or 0.
    public let shortValue: Double

    /// The value of the long kind (the mean over the BM25 list and the cosine
    /// list that rank the item), or 0.
    public let longValue: Double

    /// The value of the meaning kind (the cosine list), or 0.
    public let meaningValue: Double

    /// The raw BM25 score.
    public let bm25: Double

    /// The raw trigram score.
    public let trigram: Double

    /// The raw cosine score.
    public let cosine: Double

    /// The place of the item in the BM25 list, from 1, or `nil`. Equal scores
    /// share a place.
    public let bm25Place: Int?

    /// The place of the item in the trigram list, from 1, or `nil`.
    public let trigramPlace: Int?

    /// The place of the item in the cosine list, from 1, or `nil`.
    public let cosinePlace: Int?

    /// The terms of the query that the item has, with the BM25 score of each
    /// term alone.
    public let bm25Terms: [TermScore]

    /// The short text that gave the trigram score, or `nil` when the score is 0.
    public let shortText: String?
  }

  /// The text that the search ranks.
  public let rankingText: String

  /// The terms of the query that some long text has, with their IDF.
  public let terms: [Term]

  /// The rare words of the query: the key that puts an item first, in
  /// alphabetical order, so that the same query gives the same text in each
  /// run. Empty when no item is first.
  public let rareWords: [String]

  /// Each ranked item, in the fused order.
  public let rows: [Row]
}

extension RetrievalScorer {
  /// The facts of the rank of `index` for `query`, with each ranked item.
  ///
  /// - Parameters: the parameters of `rankedMatches`, with no limit.
  /// - Returns: the facts, with the rows in the order of `rankedMatches`.
  static func explanation<Item>(
    in index: MetadataIndex<Item>,
    query: String,
    queryVectors: PreparedQueryVectors?,
    signals: Set<SearchSignal>,
    candidates: [Int]?,
  ) -> RetrievalExplanation {
    let lexicon = index.lexicon
    guard (candidates?.count ?? index.count) > 0 else {
      return RetrievalExplanation(rankingText: query, terms: [], rareWords: [], rows: [])
    }
    return withRanking(
      in: index, query: query, queryVectors: queryVectors, signals: signals,
      candidates: candidates
    ) { ranking in
      let kindValues = ranking.kinds.map { kindValue($0, count: ranking.count) }
      // The place from 1 of each position in each list, with no list as `nil`.
      func places(_ rankings: [[Place]]) -> [Int: Int] {
        Dictionary(uniqueKeysWithValues: (rankings.first ?? []).map { ($0.position, $0.rank + 1) })
      }
      let shortPlaces = places(ranking.kinds[0])
      let meaningPlaces = places(ranking.kinds[2])
      // The long kind holds the BM25 list and then the cosine list, when each is in use.
      let bm25Places =
        signals.contains(.bm25) ? places(ranking.kinds[1]) : [:]
      let rows = ranking.fused.order.enumerated().map { place, position in
        let slot = index.slotOrder[candidates?[position] ?? position]
        guard let entry = index.entries[slot] else {
          preconditionFailure("RetrievalScorer: a position names a free slot")
        }
        let termScores = entry.features.words.withUnsafeBufferPointer { words in
          ranking.terms.compactMap { term -> RetrievalExplanation.TermScore? in
            let score = bm25Score(words, terms: [term], averageLength: ranking.averageLength)
            guard score != 0 else { return nil }
            return RetrievalExplanation.TermScore(text: lexicon.terms[Int(term.id)], score: score)
          }
        }
        let trigram = ranking.trigram[position]
        let best = ShortTextMatch.Value(
          find: ranking.isStemFind[position] ? .stem : .word, dice: trigram)
        let shortText =
          trigram > 0
          ? entry.metadata.shortTexts(id: entry.item.id).first {
            ranking.shortMatch.value(of: $0) == best
          } : nil
        func value(_ kind: Int) -> Double {
          let lists = kindValues[kind].lists[position]
          return lists > 0 ? kindValues[kind].sum[position] / Double(lists) : 0
        }
        return RetrievalExplanation.Row(
          id: index.ids[candidates?[position] ?? position], place: place + 1,
          hasRareWords: ranking.hasRareWords[position], value: ranking.fused.scores[position],
          evidence: ranking.fused.evidence[position], shortValue: value(0),
          longValue: value(1), meaningValue: value(2), bm25: ranking.bm25[position],
          trigram: trigram, cosine: ranking.cosine[position], bm25Place: bm25Places[position],
          trigramPlace: shortPlaces[position], cosinePlace: meaningPlaces[position],
          bm25Terms: termScores, shortText: shortText)
      }
      return RetrievalExplanation(
        rankingText: query,
        terms: ranking.terms.map {
          RetrievalExplanation.Term(text: lexicon.terms[Int($0.id)], idf: $0.idf)
        },
        rareWords: (ranking.rareIDs ?? []).map { lexicon.terms[Int($0)] }.sorted(), rows: rows)
    }
  }
}
