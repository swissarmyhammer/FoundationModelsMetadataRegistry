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

  /// The expression of a term with the text `x`: `a || b`; each other term
  /// stays.
  static func xIsAOrB(_ term: SearchQuery.Term) -> Expression {
    term.text == "x" ? .or([a, b]) : .term(term)
  }

  @Test(arguments: [
    ("x", "a || b"), ("!x", "!(a || b)"), ("c || x", "c || a || b"), ("c x", "c (a || b)"),
    ("!(c || x)", "!(c || a || b)"), ("c || !x", "c || !(a || b)"), ("c", "c"),
  ])
  func anExpressionTakesThePlaceOfATerm(text: String, expected: String) throws {
    #expect(try Self.parsed(text).replacingTerms(with: Self.xIsAOrB) == Self.parsed(expected))
  }

  @Test func aReplacementJoinsAndCancelsAsTheBuildersDo() throws {
    let (a, b) = (Self.a, Self.b)
    let notA: (SearchQuery.Term) -> Expression = { $0.text == "x" ? .not(a) : .term($0) }
    let andAB: (SearchQuery.Term) -> Expression = { $0.text == "x" ? .and([a, b]) : .term($0) }
    let always: (SearchQuery.Term) -> Expression = { $0.text == "x" ? .and([]) : .term($0) }

    #expect(try Self.parsed("!x").replacingTerms(with: notA) == a)
    #expect(try Self.parsed("c x").replacingTerms(with: andAB) == .and([Self.c, a, b]))
    #expect(try Self.parsed("c x").replacingTerms(with: always) == Self.c)
    #expect(try Self.parsed("c || x").replacingTerms(with: always) == .or([Self.c, .and([])]))
  }

  @Test func aReplacementOfEachTermWithItselfKeepsTheExpression() throws {
    let expression = try Self.parsed("a || !(b c) -d !(!e f)")

    #expect(expression.replacingTerms { .term($0) } == expression)
  }

  @Test func theReplacementIsCalledOneTimeForEachTermInTheOrderOfTheTerms() throws {
    let expression = try Self.parsed("a || !(b c) -d")
    var calls: [String] = []

    _ = expression.replacingTerms { term in
      calls.append(term.text)
      return .term(term)
    }

    #expect(calls == expression.terms.map(\.text))
  }

  @Test func aDecodedExpressionThatIsNotReducedGivesTheExpressionOfTheBuilders() throws {
    let decoded = try JSONDecoder().decode(
      Expression.self,
      from: JSONEncoder().encode([
        Expression.Step.term(SearchQuery.Term(text: "c", test: .word)),
        .term(SearchQuery.Term(text: "x", test: .word)), .not, .not, .or(parts: 2),
      ]))

    #expect(decoded.replacingTerms(with: Self.xIsAOrB) == .or([Self.c, Self.a, Self.b]))
  }

  @Test func aJoinWithNoPartInTheExpressionStays() {
    var called = false

    #expect(Expression.or([.and([]), Self.word("x")]).replacingTerms(with: Self.xIsAOrB) == .or([.and([]), Self.a, Self.b]))
    #expect(Expression.and([]).replacingTerms { called = true; return .term($0) } == .and([]))
    #expect(!called)
  }

  @Test func aReplacementOfAnOrWithNoPartGoesInAnOrAndStaysInAnAnd() throws {
    let never: (SearchQuery.Term) -> Expression = { $0.text == "x" ? .or([]) : .term($0) }

    #expect(try Self.parsed("c || x").replacingTerms(with: never) == Self.c)
    #expect(try Self.parsed("c x").replacingTerms(with: never) == .and([Self.c, .or([])]))
  }

  @Test func aJoinBelowANotStaysBelowIt() throws {
    let andAB: (SearchQuery.Term) -> Expression = { $0.text == "x" ? .and([Self.a, Self.b]) : .term($0) }

    #expect(try Self.parsed("!x").replacingTerms(with: andAB) == .not(.and([Self.a, Self.b])))
    #expect(try Self.parsed("c !x").replacingTerms(with: andAB) == .and([Self.c, .not(.and([Self.a, Self.b]))]))
  }

  @Test func theErrorOfAReplacementIsThrown() throws {
    struct Refused: Error {}

    #expect(throws: Refused.self) { try Self.parsed("a b").replacingTerms { _ in throw Refused() } }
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
