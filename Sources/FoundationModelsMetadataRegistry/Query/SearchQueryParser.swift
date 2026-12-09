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
    let tokens = finishingTheEnd(resolvingWordOperators(try SearchQueryScanner.tokens(of: text)))
    guard !tokens.isEmpty else {
      throw SearchQueryError(problem: .empty, term: "", position: 0..<0)
    }
    let parser = SearchQueryParser(tokens: tokens, calendar: .searchDays(in: timeZone))
    return try parser.expression()
  }

  /// Makes a parser.
  private init(tokens: [SearchQueryToken], calendar: Calendar) {
    self.tokens = tokens
    self.calendar = calendar
  }

  // MARK: - The end of a text that a person types

  /// The tokens of a text that a person still types, made complete at the END
  /// of the text only (QUERY.md, "The errors"). So a list does not go empty
  /// only because the person still types.
  ///
  /// At the end, these tokens are ignored: an operator with no term after it
  /// (`plan ||`), a word operator after a structured term (`#bug or`), a `(`
  /// with nothing after it, and a key of the syntax with no value (`after:`).
  /// Then each `(` that is still open closes, as an open quote makes a phrase
  /// to the end. The same tokens in the middle of the text stay an error. The
  /// work is one pass back from the end and one pass forward, with no
  /// recursion.
  ///
  /// - Parameter tokens: the tokens of the text.
  /// - Returns: the tokens, made complete at the end.
  static func finishingTheEnd(_ tokens: [SearchQueryToken]) -> [SearchQueryToken] {
    var end = tokens.count
    trim: while end > 0 {
      switch tokens[end - 1].kind {
      case .and, .or, .not, .open: end -= 1
      case .field(let key, let value) where value.isEmpty && SyntaxKey(rawValue: key) != nil: end -= 1
      case .word where wordOperator(tokens[end - 1]) != nil && end > 1 && endsStructuredTerm(tokens[end - 2]):
        end -= 1
      default: break trim
      }
    }
    var finished = Array(tokens[..<end])
    var openGroups = 0
    for token in finished {
      switch token.kind {
      case .open: openGroups += 1
      case .close: openGroups -= 1
      default: break
      }
    }
    let place = finished.last.map { $0.position.upperBound..<$0.position.upperBound } ?? 0..<0
    finished += repeatElement(SearchQueryToken(kind: .close, source: ")", position: place), count: openGroups)
    return finished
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

  /// A group that is open, or the whole query.
  private struct Group {
    /// Whether an odd number of nots is directly before the group.
    let isNegated: Bool

    /// The count of the parts of the "or" that are complete.
    var orParts = 0

    /// The count of the parts of the "and" that is open.
    var andParts = 0
  }

  /// Reads the tokens, with the rules of the grammar.
  ///
  /// The open groups are in an array and not on the stack of the thread, because a
  /// client writes the query: a deep query must not stop the process.
  private func expression() throws(SearchQueryError) -> SearchQuery.Expression {
    var builder = SearchQuery.Expression.Builder()
    var groups = [Group(isNegated: false)]
    var isNegated = false
    var needsTerm = true

    /// Adds the last expression to the "and" that is open.
    func endPart(isNegated: Bool) {
      if isNegated { builder.negate() }
      groups[groups.count - 1].andParts += builder.takeParts(of: .and)
    }

    /// Ends the "and" that is open, and adds it to the "or".
    func endAnd() {
      builder.join(groups[groups.count - 1].andParts, as: .and)
      groups[groups.count - 1].andParts = 0
      groups[groups.count - 1].orParts += builder.takeParts(of: .or)
    }

    for (index, token) in tokens.enumerated() {
      switch token.kind {
      case .and, .or:
        guard !needsTerm else { throw missingTerm(at: token) }
        if token.kind == .or { endAnd() }
        needsTerm = true
      case .close:
        // The scanner refused a `)` with no `(`, so a token is before this one.
        guard !needsTerm else { throw missingTerm(at: tokens[index - 1]) }
        endAnd()
        let group = groups.removeLast()
        builder.join(group.orParts, as: .or)
        endPart(isNegated: group.isNegated)
      case .not:
        isNegated.toggle()
        needsTerm = true
      case .open:
        groups.append(Group(isNegated: isNegated))
        isNegated = false
        needsTerm = true
      case .word, .phrase, .sigil, .field:
        builder.steps.append(.term(try term(of: token)))
        endPart(isNegated: isNegated)
        isNegated = false
        needsTerm = false
      }
    }

    // `finishingTheEnd(_:)` ends the text with a term or a `)`, and closes
    // each group, so no term is missing at the end and no group is open.
    precondition(!needsTerm && groups.count == 1, "SearchQueryParser: the end of the text is not complete")
    endAnd()
    builder.join(groups[0].orParts, as: .or)
    return builder.expression
  }

  /// The term of a token that is not an operator and not a parenthesis.
  private func term(of token: SearchQueryToken) throws(SearchQueryError) -> SearchQuery.Term {
    switch token.kind {
    case .word(let text):
      return SearchQuery.Term(text: text, test: .word)
    case .phrase(let text):
      return SearchQuery.Term(text: text, test: .phrase)
    case .sigil(let sigil, let value):
      return Self.term(of: sigil, value: value)
    case .field(let key, let value):
      return SearchQuery.Term(
        text: Self.unquoted(token), test: try test(ofKey: key, value: value, in: token))
    case .open, .close, .and, .or, .not:
      throw missingTerm(at: token)
    }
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
    guard let day = calendar.searchDay(value) else { throw error(.wrongDate, at: token) }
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
