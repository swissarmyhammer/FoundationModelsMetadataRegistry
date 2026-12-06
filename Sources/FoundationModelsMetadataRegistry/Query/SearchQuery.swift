import Foundation

/// A parsed search query. `QUERY.md` at the root of this package is the one
/// definition of its syntax.
///
/// The syntax is the same for each noun, so the parser has no list of keys.
/// It keeps each `key:value` term as a field term. The search compares the
/// key with the catalog later: a key that no item has is a plain word again.
public struct SearchQuery: Sendable, Hashable, Codable {
  /// The expression of a query.
  ///
  /// An `and` and an `or` have two or more parts, and no part of the same
  /// kind.
  public indirect enum Expression: Sendable, Hashable, Codable {
    /// One term.
    case term(Term)

    /// Each part must pass.
    case and([Expression])

    /// One or more parts must pass.
    case or([Expression])

    /// The expression must not pass.
    case not(Expression)
  }

  /// One term of a query.
  public struct Term: Sendable, Hashable, Codable {
    /// The term as the query writes it, with no quotes. This is the plain
    /// word that the term becomes when no item of a catalog has its key.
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
    rankingText { _ in false }
  }

  /// The ranking text, when some field terms are plain words.
  ///
  /// - Parameter isPlainWord: whether a field term is a plain word, because
  ///   no item of the catalog has its key.
  /// - Returns: the ranking text.
  func rankingText(_ isPlainWord: (Term) -> Bool) -> String {
    expression.rankingTerms.filter { term in
      switch term.test {
      case .word, .phrase: true
      default: isPlainWord(term)
      }
    }.map(\.text).joined(separator: " ")
  }
}

extension SearchQuery.Expression {
  /// The terms that an even number of nots contains, in the order of the
  /// query.
  var rankingTerms: [SearchQuery.Term] {
    terms(negated: false)
  }

  /// The terms of this expression that are not excluded.
  ///
  /// - Parameter negated: whether an odd number of nots contains this
  ///   expression.
  /// - Returns: the terms.
  private func terms(negated: Bool) -> [SearchQuery.Term] {
    switch self {
    case .term(let term): negated ? [] : [term]
    case .and(let parts), .or(let parts): parts.flatMap { $0.terms(negated: negated) }
    case .not(let inner): inner.terms(negated: !negated)
    }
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

    /// A `(` has no `)`.
    case unclosedGroup

    /// A `)` has no `(`.
    case unmatchedClose

    /// A key of the syntax, for example `after:`, has no value.
    case missingValue

    /// A value is not a day in the form `YYYY-MM-DD`.
    case wrongDate

    /// The last day of a range is before its first day.
    case reversedRange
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
  public var errorDescription: String? {
    switch problem {
    case .empty: "The query has no term."
    case .missingTerm: "A term is missing at '\(term)'."
    case .unclosedGroup: "The group that starts at character \(position.lowerBound) has no ')'."
    case .unmatchedClose: "The ')' at character \(position.lowerBound) has no '('."
    case .missingValue: "'\(term)' has no value."
    case .wrongDate: "'\(term)' has a wrong date. Write a date as YYYY-MM-DD."
    case .reversedRange: "The range of '\(term)' ends before it starts."
    }
  }
}
