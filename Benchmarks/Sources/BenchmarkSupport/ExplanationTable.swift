import Foundation
@_spi(Measurement) import FoundationModelsMetadataRegistry

/// The Markdown table of a `RetrievalExplanation`: the facts of each item before a
/// target. `ParaphraseExplain` and the `--explain` output of `PrefixBenchmark` use
/// it (cards 01M9BEG0X2B4M0XHEMN8ADAWV4 and 01M9EANVKNS5TMAX3QH43PW642).
@_spi(Measurement) public enum ExplanationTable {
  /// A number with 3 decimals, the format of the MRR of the other reports
  /// (`PrefixBenchmark`). 3 decimals show each place value: the value of the place
  /// `r` (from 0) is `RRF.k / (RRF.k + r)`, and in a catalog of 62 items the
  /// smallest difference of two places is `60 / 120 - 60 / 121 = 0.0041` (the
  /// places 60 and 61, with `RRF.k = 60`). Two raw values of a signal can be equal
  /// at 3 decimals, so each raw value has its place next to it.
  ///
  /// - Parameter value: the number.
  /// - Returns: the text.
  public static func number(_ value: Double) -> String { String(format: "%.3f", value) }

  /// A place from 1, or "-" for no place.
  ///
  /// - Parameter value: the place.
  /// - Returns: the text.
  public static func place(_ value: Int?) -> String { value.map(String.init) ?? "-" }

  /// The head of the table: the names of the columns and the line under them.
  public static let header = """
    | Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
    |---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|

    """

  /// One row of the table.
  ///
  /// - Parameters:
  ///   - row: the facts of one item.
  ///   - isTarget: whether the item is a target of the query.
  /// - Returns: the row, in Markdown, with no line end.
  public static func row(_ row: RetrievalExplanation.Row, isTarget: Bool) -> String {
    let terms = row.bm25Terms.map { "\($0.text) \(number($0.score))" }.joined(separator: ", ")
    let cells = [
      "\(row.place)", isTarget ? "**\(row.id)** (target)" : row.id,
      row.hasRareWords ? "yes" : "no", number(row.value), number(row.evidence),
      number(row.shortValue), number(row.longValue), number(row.meaningValue),
      "\(number(row.bm25)) (\(place(row.bm25Place)))",
      "\(number(row.trigram)) (\(place(row.trigramPlace)))",
      "\(number(row.cosine)) (\(place(row.cosinePlace)))", terms.isEmpty ? "-" : terms,
      row.shortText.map { "`\($0)`" } ?? "-",
    ]
    return "| " + cells.joined(separator: " | ") + " |"
  }

  /// The BM25 terms of the query with their IDF, as text.
  ///
  /// - Parameter explanation: the facts of the rank.
  /// - Returns: the terms, or "none".
  public static func terms(of explanation: RetrievalExplanation) -> String {
    let terms = explanation.terms.map { "\($0.text) (idf \(number($0.idf)))" }
      .joined(separator: ", ")
    return terms.isEmpty ? "none" : terms
  }

  /// The rare words of the query (the key), as text.
  ///
  /// - Parameter explanation: the facts of the rank.
  /// - Returns: the words, or "none".
  public static func rareWords(of explanation: RetrievalExplanation) -> String {
    explanation.rareWords.isEmpty ? "none" : explanation.rareWords.joined(separator: ", ")
  }
}
