import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// An expression that code makes and reads.
@Suite struct SearchQueryExpressionTests {
  typealias Expression = SearchQuery.Expression

  static let (a, b, c) = (word("a"), word("b"), word("c"))

  static func word(_ text: String) -> Expression {
    .term(SearchQuery.Term(text: text, test: .word))
  }

  static func parsed(_ text: String) throws -> Expression { try SearchQuery.gmt(text).expression }

  @Test func codeMakesTheExpressionsOfTheParser() throws {
    let (a, b, c) = (Self.a, Self.b, Self.c)

    #expect(try Expression.and([a, b]) == Self.parsed("a b"))
    #expect(try Expression.or([a, .and([b, .not(c)])]) == Self.parsed("a || (b && !c)"))
    #expect(try Expression.not(.or([a, b])) == Self.parsed("!(a || b)"))
  }

  @Test func aJoinHasNoPartOfItsOwnKindAndNotOnePart() {
    let (a, b, c) = (Self.a, Self.b, Self.c)

    #expect(Expression.and([.and([a, b]), c]) == .and([a, b, c]))
    #expect(Expression.or([a, .or([b, c])]) == .or([a, b, c]))
    #expect(Expression.and([.or([a, b]), c]) != .and([a, b, c]))
    #expect(Expression.and([a]) == a)
    #expect(Expression.not(.not(a)) == a)
  }

  @Test func aJoinWithNoPartHasAValue() {
    #expect(SearchQuery.Evaluator(.and([])).value { _ in nil } == true)
    #expect(SearchQuery.Evaluator(.or([])).value { _ in nil } == false)
    #expect(SearchQuery.Evaluator(.or([.and([]), Self.a])).value { _ in nil } == true)
  }

  @Test func theTermsAreInTheOrderOfTheQuery() throws {
    let expression = try Self.parsed("a || !(b c) -d !(!e f)")

    #expect(expression.terms.map(\.text) == ["a", "b", "c", "d", "e", "f"])
    #expect(expression.termsBelowNot == [false, true, true, true, true, true])
    #expect(expression.rankingTerms.map(\.text) == ["a", "e"])
  }

  @Test func newTermsKeepTheForm() throws {
    let expression = try Self.parsed("a || !(b c)")
    let upper = expression.terms.map { SearchQuery.Term(text: $0.text.uppercased(), test: $0.test) }

    #expect(try expression.replacingTerms(with: upper) == Self.parsed("A || !(B C)"))
  }

  @Test(arguments: [
    ("a", ["a"]), ("a b", ["a", "b"]), ("a || b", ["a || b"]),
    ("a (b || c) !(b c)", ["a", "b || c", "!(b c)"]),
  ])
  func theConjunctsAreThePartsOfTheTopAnd(query: String, parts: [String]) throws {
    #expect(try Self.parsed(query).conjuncts == parts.map(Self.parsed))
  }

  /// A part that decides a join ends it, so the next terms are not read.
  @Test(arguments: [
    ("#f a b", ["#f"]), ("#t || a || b", ["#t"]), ("(#t || a) #f b", ["#t", "#f"]),
    ("#t || (a b)", ["#t"]), ("!(#f a) || b", ["#f"]),
  ])
  func aDecidedJoinReadsNoMoreTerms(query: String, read: [String]) throws {
    var seen: [String] = []
    _ = SearchQuery.Evaluator(try Self.parsed(query)).value { term in
      seen.append(term.text)
      return term.text == "#t" ? true : term.text == "#f" ? false : nil
    }
    #expect(seen == read)
  }

  /// A decoded expression can come from a client, so a wrong one is an error and
  /// not a stop of the process.
  @Test(arguments: [
    "[]", #"[{"not":{}}]"#, #"[{"and":{"parts":2}}]"#, #"[{"and":{"parts":-1}}]"#,
    #"[{"and":{"parts":0}},{"and":{"parts":0}}]"#,
  ])
  func stepsThatAreNotOneExpressionDoNotDecode(json: String) {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(Expression.self, from: Data(json.utf8))
    }
  }
}
