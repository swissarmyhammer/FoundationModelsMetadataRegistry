import Foundation
import Logging

/// A parsed search query. `QUERY.md` at the root of this package is the one
/// definition of its syntax.
///
/// The syntax is the same for each noun, so the parser has no list of keys.
/// Each `key:value` term is a field term, whatever the catalog has. The page of
/// a search names the keys that no item has.
public struct SearchQuery: Sendable, Hashable, Codable {
  /// One term of a query.
  public struct Term: Sendable, Hashable, Codable {
    /// The term as the query writes it, with no quotes.
    public let text: String

    /// What the term tests.
    public let test: Test

    /// Makes a term.
    ///
    /// - Parameters:
    ///   - text: the term as a query writes it, with no quotes.
    ///   - test: what the term tests.
    public init(text: String, test: Test) {
      self.text = text
      self.test = test
    }
  }

  /// What a term tests. Each key is in lower case.
  public enum Test: Sendable, Hashable, Codable {
    /// A plain word.
    case word

    /// The words of the term, one after the other.
    case phrase

    /// The metadata `key` has the value.
    case field(key: String, value: String)

    /// The item has a cross reference to the item with this moniker or id.
    case reference(String)

    /// The date of `key` is in the range.
    case dates(key: String, range: SearchDateRange)

    /// `key` is true.
    case isTrue(key: String)

    /// `key` is false, or the item does not have it.
    case isNotTrue(key: String)
  }

  /// The expression of the query.
  public let expression: Expression

  /// The time zone in which a day of the query starts.
  public let timeZone: TimeZone

  /// Makes a query from an expression.
  ///
  /// - Parameters:
  ///   - expression: the expression.
  ///   - timeZone: the time zone in which a day starts.
  public init(expression: Expression, timeZone: TimeZone) {
    self.expression = expression
    self.timeZone = timeZone
  }

  /// Parses the text of a query.
  ///
  /// - Parameters:
  ///   - text: the text. `QUERY.md` defines its syntax.
  ///   - timeZone: the time zone in which a day of the query starts: the time
  ///     zone of the caller.
  /// - Throws: a `SearchQueryError` with the term, its position and the
  ///   problem.
  public init(parsing text: String, timeZone: TimeZone) throws(SearchQueryError) {
    self.init(
      expression: try SearchQueryParser.expression(of: text, timeZone: timeZone),
      timeZone: timeZone)
  }

  /// The words and the phrases that rank the items, in the order of the
  /// query. A term that a not excludes does not rank. The text is empty for a
  /// query with only field terms.
  public var rankingText: String {
    expression.rankingTerms.filter { $0.test == .word || $0.test == .phrase }
      .map(\.text).joined(separator: " ")
  }
}

/// A range of dates with an optional start and an optional end.
public struct SearchDateRange: Sendable, Hashable, Codable {
  /// The first instant of the range, or `nil` for no start.
  public let start: Date?

  /// The first instant after the range, or `nil` for no end.
  public let end: Date?

  /// Makes a range.
  ///
  /// - Parameters:
  ///   - start: the first instant, or `nil` for no start.
  ///   - end: the first instant after the range, or `nil` for no end.
  public init(start: Date?, end: Date?) {
    self.start = start
    self.end = end
  }

  /// Whether a date is in the range.
  ///
  /// - Parameter date: the date.
  /// - Returns: `true` when the date is in the range.
  public func contains(_ date: Date) -> Bool {
    (start.map { date >= $0 } ?? true) && (end.map { date < $0 } ?? true)
  }
}

/// Why the text of a query does not parse.
public struct SearchQueryError: Error, Sendable, Hashable {
  /// The kind of a problem.
  public enum Problem: Sendable, Hashable {
    /// The query has no term.
    case empty

    /// No term follows an operator or a `(`, or no term is before an operator.
    case missingTerm

    /// A `(` has no `)`. The parser no longer gives it. Each `(` that is open
    /// at the end of a text closes (QUERY.md, "The errors"). The case stays,
    /// so a client that reads it still builds.
    case unclosedGroup

    /// A `)` has no `(`.
    case unmatchedClose

    /// A key of the syntax, for example `after:`, has no value.
    case missingValue

    /// A value is not a day in the form `YYYY-MM-DD`.
    case wrongDate

    /// The last day of a range is before its first day.
    case reversedRange

    /// A search asks for the Trash. The Trash is a list, not a search:
    /// `corrective` is the text of `Trash.searchCorrective(nouns:)` of
    /// FoundationModelsExtras, with the plural of the searcher.
    case trashIsAList(corrective: String)
  }

  /// The problem.
  public let problem: Problem

  /// The part of the query with the problem. Empty for an empty query.
  public let term: String

  /// The place of `term` in the query, in characters.
  public let position: Range<Int>
}

extension SearchQueryError: LocalizedError {
  /// The problem, with the part of the query and a correct form.
  ///
  /// The text is one line: the part of the query is a JSON string, so a line
  /// break or a quote in it is escaped, and the text of a caller cannot start a
  /// line of an answer.
  public var errorDescription: String? {
    let part = Self.quoted(term)
    return switch problem {
    case .empty: "The query has no term."
    case .missingTerm: "A term is missing at \(part)."
    case .unclosedGroup: "The group that starts at character \(position.lowerBound) has no ')'."
    case .unmatchedClose: "The ')' at character \(position.lowerBound) has no '('."
    case .missingValue: "\(part) has no value."
    case .wrongDate: "\(part) has a wrong date. Write a date as YYYY-MM-DD."
    case .reversedRange: "The range of \(part) ends before it starts."
    case .trashIsAList(let corrective): corrective
    }
  }

  /// A part of the query as a JSON string: in double quotes, with each quote,
  /// backslash and control character escaped.
  ///
  /// - Parameter text: The part of the query.
  /// - Returns: The JSON string.
  static func quoted(_ text: String) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .withoutEscapingSlashes
    // A String always encodes; a failure is a defect and stops a debug build.
    guard let data = try? encoder.encode(text), let json = String(data: data, encoding: .utf8) else {
      assertionFailure("A part of a query did not encode as JSON.")
      RegistryTelemetry.makeLogger().error("A part of a query did not encode as JSON; the empty text stands.")
      return "\"\""
    }
    return json
  }
}
