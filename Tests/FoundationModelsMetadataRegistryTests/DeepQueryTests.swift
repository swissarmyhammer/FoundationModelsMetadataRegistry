import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// A client writes the text of a query, so no text can stop the process. A deep
/// query must not use the stack of the thread.
///
/// Each body runs in its own process, on a thread of a Swift task. So a stack
/// overflow is a failed test, and not the end of the test run.
@Suite struct DeepQueryTests {
  /// The count of the repeated part. A recursive parser failed at 200 in a debug
  /// build and at 400 in an optimized build.
  static let depth = 100_000

  struct Message: SearchableMetadata {
    let id: String

    func renderBlock() -> String { "login a b" }
    var searchMetadata: SearchMetadata { SearchMetadata(["a": "b", "tags": ["bug"]]) }
  }

  /// A part, repeated.
  static func repeated(_ part: String) -> String { String(repeating: part, count: depth) }

  /// Uses a query in each way that reads its expression, and releases it.
  ///
  /// - Parameters:
  ///   - text: the text of the query.
  ///   - isMatch: whether the item passes.
  static func use(_ text: String, isMatch: Bool) async throws {
    let query = try SearchQuery.gmt(text)
    let same = try SearchQuery.gmt(text)
    precondition(query == same && query.hashValue == same.hashValue)
    precondition(query.matches(Message(id: "m")) == isMatch)
    precondition(
      query.matches(Message(id: "m"), defaultQuery: query) == isMatch, "as its own default query")
    _ = query.rankingText
    _ = query.metadataKeys
    let encoded = try JSONEncoder().encode(query)
    let decoded = try JSONDecoder().decode(SearchQuery.self, from: encoded)
    precondition(decoded == query)
    let expression = query.expression
    precondition(expression.replacingTerms(with: expression.terms) == expression)
    precondition(expression.replacingTerms { .term($0) } == expression)
    precondition(expression.termsBelowNot.count == expression.terms.count)
    precondition(SearchQuery.Expression.and(expression.conjuncts) == expression)
    precondition(SearchQuery.Expression.not(.not(expression)) == expression)

    let searcher = MetadataSearcher(
      items: [Message(id: "m"), Message(id: "n")], mode: .retrieval, defaultQuery: query,
      onDiagnostic: { _ in })
    let first = try await searcher.search(query: query, limit: 1, snippetLength: 20)
    precondition(first.hits.count == (isMatch ? 1 : 0))
    precondition(first.unknownKeys.isEmpty)
    if let next = first.next {
      let cursor = SearchCursor(next.description)
      let second = try await searcher.search(
        query: query, limit: 1, snippetLength: nil, cursor: cursor)
      precondition(second.hits.count == 1)
    }
    _ = try await searcher.searchGroups(
      query: query, limit: 1, hitsPerGroup: 1, snippetLength: nil)
  }

  /// Open groups with nothing after them are ignored at the end of a text
  /// (QUERY.md, "The errors"), so the text has no term.
  @Test func openGroupsWithNothingAfterThemAreNoTerm() async {
    await #expect(processExitsWith: .success) {
      do {
        _ = try SearchQuery.gmt(DeepQueryTests.repeated("("))
        preconditionFailure("the query has no term")
      } catch let error as SearchQueryError {
        precondition(error.problem == .empty)
      }
    }
  }

  /// Each group that is still open at the end closes, also very many.
  @Test func deepGroupsThatTheEndCloses() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(DeepQueryTests.repeated("(") + "#bug", isMatch: true)
    }
  }

  @Test func deepGroups() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(
        DeepQueryTests.repeated("(") + "#bug" + DeepQueryTests.repeated(")"), isMatch: true)
    }
  }

  @Test func manyNots() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(DeepQueryTests.repeated("not ") + "#bug", isMatch: true)
      try await DeepQueryTests.use(DeepQueryTests.repeated("!") + "!#bug", isMatch: false)
    }
  }

  @Test func aLongOr() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(DeepQueryTests.repeated("a:x || ") + "#bug", isMatch: true)
    }
  }

  @Test func aLongAnd() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(DeepQueryTests.repeated("a:b && ") + "#bug", isMatch: true)
    }
  }

  /// An "or" in an "and" in an "or", and so on. No two of them join, so the
  /// expression itself is deep, and also its release.
  @Test func aDeepExpression() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(
        DeepQueryTests.repeated("(a:x || a:b (") + "#bug" + DeepQueryTests.repeated("))"),
        isMatch: true)
    }
  }

  /// A deep expression whose terms become an "or": the result is the
  /// expression of the changed text, with no recursion.
  @Test func aDeepReplacementOfTermsWithAnOr() async {
    await #expect(processExitsWith: .success) {
      let expression = try SearchQuery.gmt(
        DeepQueryTests.repeated("(a:x || a:b (") + "#bug" + DeepQueryTests.repeated("))")
      ).expression
      let changed = try SearchQuery.gmt(
        DeepQueryTests.repeated("(a:x || a:y || a:b (") + "#bug" + DeepQueryTests.repeated("))")
      ).expression
      let y = try SearchQuery.gmt("a:y").expression
      let replaced = expression.replacingTerms { term in
        term.test == .field(key: "a", value: "x") ? .or([.term(term), y]) : .term(term)
      }
      precondition(replaced == changed)
    }
  }

  /// A "not" of an "and" of a "not", and so on: no two nots cancel.
  @Test func aDeepExpressionWithNots() async {
    await #expect(processExitsWith: .success) {
      try await DeepQueryTests.use(
        DeepQueryTests.repeated("!(a:b ") + "#bug" + DeepQueryTests.repeated(")"), isMatch: true)
    }
  }
}
