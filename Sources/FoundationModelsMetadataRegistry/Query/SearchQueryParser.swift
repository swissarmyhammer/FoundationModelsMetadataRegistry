import Foundation

/// Parses the tokens of a query into an expression.
///
/// ```
/// query = or
/// or    = and (("||" | "or") and)*
/// and   = not (("&&" | "and")? not)*
/// not   = ("!" | "-" | "not") not | term | "(" or ")"
/// ```
///
/// The words `and`, `or` and `not` are operators only beside structured terms
/// (see `resolvingWordOperators(_:)`).
struct SearchQueryParser {
  /// The tokens, with each word operator as its operator.
  private let tokens: [SearchQueryToken]

  /// The calendar of the days of the query.
  private let calendar: Calendar

  /// The index of the next token.
  private var index = 0

  /// Parses the text of a query.
  ///
  /// - Parameters:
  ///   - text: the text.
  ///   - timeZone: the time zone in which a day starts.
  /// - Returns: the expression.
  /// - Throws: the first problem.
  static func expression(of text: String, timeZone: TimeZone) throws(SearchQueryError)
    -> SearchQuery.Expression
  {
    let tokens = resolvingWordOperators(try SearchQueryScanner.tokens(of: text))
    guard !tokens.isEmpty else {
      throw SearchQueryError(problem: .empty, term: "", position: 0..<0)
    }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    var parser = SearchQueryParser(tokens: tokens, calendar: calendar)
    // The scanner refused each `)` with no `(`, so `or` reads each token.
    return try parser.or()
  }

  /// Makes a parser.
  private init(tokens: [SearchQueryToken], calendar: Calendar) {
    self.tokens = tokens
    self.calendar = calendar
  }

  // MARK: - Word operators

  /// Makes each `and`, `or` and `not` that is an operator into its operator.
  ///
  /// `and` and `or` are operators only between two structured terms, and
  /// `not` only before one. A structured term has a sigil or a key, or is a
  /// group. So `#bug or #ui` has an operator, and `search and replace` has
  /// three plain words.
  ///
  /// - Parameter tokens: the tokens of the scanner.
  /// - Returns: the tokens, with the operators.
  private static func resolvingWordOperators(_ tokens: [SearchQueryToken]) -> [SearchQueryToken] {
    var resolved = tokens
    var nextIsStructured = false
    for index in tokens.indices.reversed() {
      let token = tokens[index]
      let previousIsStructured = index > 0 && endsStructuredTerm(tokens[index - 1])
      if let kind = wordOperator(token), nextIsStructured, kind == .not || previousIsStructured {
        resolved[index] = SearchQueryToken(
          kind: kind, source: token.source, position: token.position)
      }
      switch resolved[index].kind {
      case .open, .sigil: nextIsStructured = true
      case .field(_, let value): nextIsStructured = !value.isEmpty
      case .not: break
      default: nextIsStructured = false
      }
    }
    return resolved
  }

  /// The operator that a word can be, in lower case or in upper case. `And` is
  /// the start of a sentence, so it is a plain word.
  private static func wordOperator(_ token: SearchQueryToken) -> SearchQueryToken.Kind? {
    guard case .word(let text) = token.kind else { return nil }
    return switch text {
    case "and", "AND": .and
    case "or", "OR": .or
    case "not", "NOT": .not
    default: nil
    }
  }

  /// Whether a structured term ends with a token.
  private static func endsStructuredTerm(_ token: SearchQueryToken) -> Bool {
    switch token.kind {
    case .close, .sigil: true
    case .field(_, let value): !value.isEmpty
    default: false
    }
  }

  // MARK: - Rules

  /// The kind of the next token, or `nil` at the end.
  private var next: SearchQueryToken.Kind? {
    index < tokens.count ? tokens[index].kind : nil
  }

  /// The rule `or`.
  private mutating func or() throws(SearchQueryError) -> SearchQuery.Expression {
    var parts = [try and()]
    while next == .or {
      index += 1
      parts.append(try and())
    }
    return .joined(parts, as: .or)
  }

  /// The rule `and`.
  private mutating func and() throws(SearchQueryError) -> SearchQuery.Expression {
    var parts = [try not()]
    while let kind = next, kind != .or, kind != .close {
      if kind == .and { index += 1 }
      parts.append(try not())
    }
    return .joined(parts, as: .and)
  }

  /// The rule `not`.
  private mutating func not() throws(SearchQueryError) -> SearchQuery.Expression {
    guard index < tokens.count else { throw missingTerm(at: tokens[tokens.count - 1]) }
    let start = index
    let token = tokens[start]
    index += 1
    switch token.kind {
    case .not:
      return try not().negated
    case .open:
      return try group(from: token)
    case .and, .or:
      throw missingTerm(at: token)
    case .close:
      // The scanner refused a `)` with no `(`, so a token is before this one.
      throw missingTerm(at: tokens[start - 1])
    case .word(let text):
      return .term(SearchQuery.Term(text: text, test: .word))
    case .phrase(let text):
      return .term(SearchQuery.Term(text: text, test: .phrase))
    case .sigil(let sigil, let value):
      return .term(Self.term(of: sigil, value: value))
    case .field(let key, let value):
      return .term(
        SearchQuery.Term(
          text: Self.unquoted(token), test: try test(ofKey: key, value: value, in: token)))
    }
  }

  /// The rest of a group after its `(`.
  private mutating func group(from open: SearchQueryToken) throws(SearchQueryError)
    -> SearchQuery.Expression
  {
    guard next != nil else { throw error(.unclosedGroup, at: open) }
    let expression = try or()
    guard next == .close else { throw error(.unclosedGroup, at: open) }
    index += 1
    return expression
  }

  // MARK: - Terms

  /// The term of a sigil and its value.
  private static func term(of sigil: SearchQuerySigil, value: String) -> SearchQuery.Term {
    let test: SearchQuery.Test =
      switch sigil {
      case .tag: .field(key: SearchMetadata.Key.tags, value: value)
      case .id: .field(key: SearchMetadata.Key.id, value: value)
      case .reference: .reference(value)
      }
    return SearchQuery.Term(text: String(sigil.rawValue) + value, test: test)
  }

  /// The source of a field token with no quotes.
  private static func unquoted(_ token: SearchQueryToken) -> String {
    token.source.replacing("\"", with: "")
  }

  /// The test of a field token.
  ///
  /// - Parameters:
  ///   - key: the key, in lower case.
  ///   - value: the value.
  ///   - token: the token, for the error.
  /// - Returns: the test. A key that is not a key of the syntax, with no
  ///   value, gives a plain word: `error: text` has two words.
  private func test(ofKey key: String, value: String, in token: SearchQueryToken)
    throws(SearchQueryError) -> SearchQuery.Test
  {
    guard let syntaxKey = SyntaxKey(rawValue: key) else {
      return value.isEmpty ? .word : .field(key: key, value: value)
    }
    guard !value.isEmpty else { throw error(.missingValue, at: token) }
    switch syntaxKey {
    case .after:
      let day = try day(value, in: token)
      return .dates(
        key: SearchMetadata.Key.updated, range: SearchDateRange(start: day.start, end: nil))
    case .before:
      let day = try day(value, in: token)
      return .dates(
        key: SearchMetadata.Key.updated, range: SearchDateRange(start: nil, end: day.start))
    case .created, .updated:
      return .dates(key: key, range: try range(value, in: token))
    case .is:
      return .isTrue(key: value.lowercased())
    case .not:
      return .isNotTrue(key: value.lowercased())
    }
  }

  /// The keys that the syntax gives a meaning.
  private enum SyntaxKey: String {
    case after, before, created, updated, `is`, not
  }

  // MARK: - Dates

  /// The text between the two days of a range.
  private static let rangeSeparator = ".."

  /// The range of one day, or of two days with `..` between them. The last
  /// day is in the range. One of the two days can be absent.
  private func range(_ value: String, in token: SearchQueryToken) throws(SearchQueryError)
    -> SearchDateRange
  {
    guard let separator = value.firstRange(of: Self.rangeSeparator) else {
      let day = try day(value, in: token)
      return SearchDateRange(start: day.start, end: day.end)
    }
    let first = String(value[..<separator.lowerBound])
    let last = String(value[separator.upperBound...])
    guard !first.isEmpty || !last.isEmpty else { throw error(.wrongDate, at: token) }
    let start = first.isEmpty ? nil : try day(first, in: token).start
    let end = last.isEmpty ? nil : try day(last, in: token).end
    if let start, let end, end <= start { throw error(.reversedRange, at: token) }
    return SearchDateRange(start: start, end: end)
  }

  /// The first instant of a day and the first instant of the next day.
  private func day(_ value: String, in token: SearchQueryToken) throws(SearchQueryError)
    -> DateInterval
  {
    guard let match = value.wholeMatch(of: /([0-9]{4})-([0-9]{2})-([0-9]{2})/) else {
      throw error(.wrongDate, at: token)
    }
    let components = DateComponents(
      year: Int(match.1), month: Int(match.2), day: Int(match.3))
    guard components.isValidDate(in: calendar), let date = calendar.date(from: components),
      let day = calendar.dateInterval(of: .day, for: date)
    else { throw error(.wrongDate, at: token) }
    return day
  }

  // MARK: - Errors

  /// The error of a missing term beside a token.
  private func missingTerm(at token: SearchQueryToken) -> SearchQueryError {
    error(.missingTerm, at: token)
  }

  /// An error at a token.
  private func error(_ problem: SearchQueryError.Problem, at token: SearchQueryToken)
    -> SearchQueryError
  {
    SearchQueryError(problem: problem, term: token.source, position: token.position)
  }
}

extension SearchQuery.Expression {
  /// How an expression joins its parts.
  fileprivate enum Join {
    case and, or
  }

  /// Joins parts. One part is itself, and a part of the same kind gives its
  /// own parts.
  fileprivate static func joined(_ parts: [Self], as join: Join) -> Self {
    guard parts.count > 1 else { return parts[0] }
    let flat = parts.flatMap { part -> [Self] in
      switch (join, part) {
      case (.and, .and(let inner)), (.or, .or(let inner)): inner
      default: [part]
      }
    }
    return join == .and ? .and(flat) : .or(flat)
  }

  /// The not of this expression. Two nots cancel.
  fileprivate var negated: Self {
    if case .not(let inner) = self { return inner }
    return .not(self)
  }
}
