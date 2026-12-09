import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// Tests for the parser of `QUERY.md`. The first parts are the tests of the
/// session query parser of FoundationModelsMultitool, in the general form.
struct SearchQueryTests {
  typealias Expression = SearchQuery.Expression

  /// The time zone of each parse, so that no test depends on the machine.
  static let zone = TimeZone.gmt

  /// Midnight of a day in `zone`.
  static func midnight(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    return try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
  }

  /// The expression of `text`.
  static func parse(_ text: String) throws -> Expression {
    try SearchQuery(parsing: text, timeZone: zone).expression
  }

  /// The error of `text`.
  static func error(of text: String) throws -> SearchQueryError {
    try #require(#expect(throws: SearchQueryError.self) { try parse(text) })
  }

  static func word(_ text: String) -> Expression { .term(.init(text: text, test: .word)) }
  static func phrase(_ text: String) -> Expression { .term(.init(text: text, test: .phrase)) }
  static func tag(_ value: String) -> Expression {
    .term(.init(text: "#" + value, test: .field(key: "tags", value: value)))
  }
  static func reference(_ value: String) -> Expression {
    .term(.init(text: "@" + value, test: .reference(value)))
  }
  static func field(_ key: String, _ value: String, text: String? = nil) -> Expression {
    .term(.init(text: text ?? "\(key):\(value)", test: .field(key: key, value: value)))
  }
  static func dates(_ text: String, _ key: String, _ start: Date?, _ end: Date?) -> Expression {
    .term(.init(text: text, test: .dates(key: key, range: .init(start: start, end: end))))
  }

  // MARK: - Words, phrases and exclusions

  @Test
  func plainWordsAreAnAnd() throws {
    #expect(try Self.parse("retry budget") == .and([Self.word("retry"), Self.word("budget")]))
  }

  @Test
  func aQuotedTextIsAPhrase() throws {
    #expect(
      try Self.parse("\"retry budget\" timeout")
        == .and([Self.phrase("retry budget"), Self.word("timeout")]))
  }

  @Test(arguments: ["\"  retry \t budget  \"", "\"retry budget", "\"retry budget\" \"\""])
  func thePhraseHasOneSpaceAndCanBeOpen(text: String) throws {
    #expect(try Self.parse(text) == Self.phrase("retry budget"))
  }

  @Test(arguments: ["-flaky", "!flaky", "! flaky"])
  func aDashAndAnExclamationMarkAreANot(text: String) throws {
    #expect(try Self.parse(text) == .not(Self.word("flaky")))
  }

  @Test
  func aPhraseAFieldAndAGroupCanBeExcluded() throws {
    #expect(try Self.parse("-\"flaky test\"") == .not(Self.phrase("flaky test")))
    #expect(try Self.parse("-layer:user") == .not(Self.field("layer", "user")))
    #expect(try Self.parse("-(a b)") == .not(.and([Self.word("a"), Self.word("b")])))
  }

  @Test(arguments: ["retry -", "- retry", "(retry -)"])
  func aLoneDashIsIgnored(text: String) throws {
    #expect(try Self.parse(text) == Self.word("retry"))
  }

  @Test(arguments: ["follow-up", "main()", "f(x)", ":)", "R&D", "a|b", "wow!", "12:30", "@", "##"])
  func thisTextIsOnePlainWord(text: String) throws {
    #expect(try Self.parse(text) == Self.word(text))
  }

  @Test(arguments: ["%todo", "$HOME", "~/path"])
  func anOldFormIsAPlainWord(text: String) throws {
    #expect(try Self.parse(text) == Self.word(text))
  }

  // MARK: - Sigils and fields

  @Test
  func eachSigilHasItsTest() throws {
    #expect(try Self.parse("#release") == Self.tag("release"))
    #expect(try Self.parse("@alice") == Self.reference("alice"))
    #expect(try Self.parse("^01M9") == Self.field("id", "01M9", text: "^01M9"))
  }

  @Test
  func aValueCanBeInQuotes() throws {
    #expect(try Self.parse("@\"Fix login\"") == Self.reference("Fix login"))
    #expect(try Self.parse("#\"two words\"") == Self.tag("two words"))
    #expect(try Self.parse("folder:\"/my app\"") == Self.field("folder", "/my app"))
  }

  @Test
  func aKeyHasNoLetterCaseAndAValueKeepsIt() throws {
    #expect(try Self.parse("Agent:Claude") == Self.field("agent", "Claude", text: "Agent:Claude"))
  }

  @Test
  func aKeyOfANestedMapHasADot() throws {
    #expect(try Self.parse("metadata.author:me") == Self.field("metadata.author", "me"))
  }

  @Test
  func aQuotedFieldIsAPhrase() throws {
    #expect(try Self.parse("\"from:user\"") == Self.phrase("from:user"))
  }

  @Test
  func aURLIsAFieldWithItsWholeText() throws {
    #expect(try Self.parse("http://x.com/a") == Self.word("http://x.com/a"))
    #expect(try Self.parse("std::vector") == Self.word("std::vector"))
    #expect(try Self.parse("folder:/Users/me") == Self.field("folder", "/Users/me"))
    #expect(try Self.parse("link:\"//host/a\"") == Self.field("link", "//host/a"))
  }

  @Test
  func aKeyWithNoValueIsAPlainWord() throws {
    #expect(try Self.parse("error: text") == .and([Self.word("error:"), Self.word("text")]))
  }

  @Test
  func isAndNotTestAKey() throws {
    #expect(
      try Self.parse("IS:Archived")
        == .term(.init(text: "IS:Archived", test: .isTrue(key: "archived"))))
    #expect(
      try Self.parse("not:archived")
        == .term(.init(text: "not:archived", test: .isNotTrue(key: "archived"))))
  }

  // MARK: - Dates

  @Test
  func afterAndBeforeAreRangesOnUpdated() throws {
    let day = try Self.midnight(2026, 11, 19)

    #expect(
      try Self.parse("AFTER:2026-11-19") == Self.dates("AFTER:2026-11-19", "updated", day, nil))
    #expect(
      try Self.parse("before:2026-11-19") == Self.dates("before:2026-11-19", "updated", nil, day))
  }

  @Test(arguments: ["created", "updated"])
  func aDateKeyTakesADayOrARange(key: String) throws {
    let first = try Self.midnight(2026, 11, 19)
    let second = try Self.midnight(2026, 11, 20)
    let fourth = try Self.midnight(2026, 11, 22)
    for (value, start, end) in [
      ("2026-11-19", first, second), ("2026-11-19..2026-11-21", first, fourth),
      ("2026-11-19..", first, nil), ("..2026-11-21", nil, fourth),
    ] as [(String, Date?, Date?)] {
      let text = "\(key):\(value)"
      #expect(try Self.parse(text) == Self.dates(text, key, start, end))
    }
  }

  @Test
  func theDayStartsInTheTimeZoneOfTheParse() throws {
    let zone = try #require(TimeZone(secondsFromGMT: 3600))
    let query = try SearchQuery(parsing: "after:2026-11-19", timeZone: zone)
    let start = try Self.midnight(2026, 11, 19).addingTimeInterval(-3600)

    #expect(query.expression == Self.dates("after:2026-11-19", "updated", start, nil))
  }

  @Test
  func aRangeHasItsStartAndNotItsEnd() throws {
    let start = try Self.midnight(2026, 11, 19)
    let end = try Self.midnight(2026, 11, 20)
    let range = SearchDateRange(start: start, end: end)

    #expect(range.contains(start))
    #expect(!range.contains(end))
    #expect(!range.contains(start.addingTimeInterval(-1)))
    #expect(SearchDateRange(start: nil, end: nil).contains(start))
  }

  @Test(arguments: [
    "after:yesterday", "before:2026-02-30", "after:2026-13-01", "after:26-11-19",
    "after:2026-1-9", "before:2026-11-19x", "after:2026-11-19T08:30:00Z", "created:..",
  ])
  func aWrongDateNamesTheTermAndItsPlace(term: String) throws {
    let error = try Self.error(of: "retry \(term)")

    #expect(error.problem == .wrongDate)
    #expect(error.term == term)
    #expect(error.position == 6..<(6 + term.count))
    #expect(error.localizedDescription.contains(term))
  }

  @Test
  func aRangeThatEndsBeforeItStartsIsAnError() throws {
    #expect(try Self.error(of: "updated:2026-11-21..2026-11-19").problem == .reversedRange)
  }

  // MARK: - Booleans

  @Test(arguments: [
    "#a && #b || !#c", "#a #b || -#c", "#a&&#b||!#c", "#a and #b or not #c",
    "#a AND #b OR NOT #c", "((#a (#b)) || (!#c))",
  ])
  func notBindsBeforeAndAndAndBindsBeforeOr(text: String) throws {
    #expect(
      try Self.parse(text)
        == .or([.and([Self.tag("a"), Self.tag("b")]), .not(Self.tag("c"))]))
  }

  @Test
  func aGroupChangesTheOrder() throws {
    #expect(
      try Self.parse("#a (#b || #c)")
        == .and([Self.tag("a"), .or([Self.tag("b"), Self.tag("c")])]))
  }

  @Test(arguments: ["And", "Or", "Not"])
  func anOperatorWordInMixedCaseIsAPlainWord(text: String) throws {
    #expect(
      try Self.parse("#a \(text) #b") == .and([Self.tag("a"), Self.word(text), Self.tag("b")]))
  }

  @Test
  func twoNotsCancel() throws {
    #expect(try Self.parse("!!#a") == Self.tag("a"))
  }

  @Test(arguments: [
    "search and replace", "not found", "now or later", "AND gate", "retry or #bug", "#bug and gate",
  ])
  func anOperatorWordBesideAPlainWordIsAPlainWord(text: String) throws {
    let expected = text.split(separator: " ").map { part in
      part.hasPrefix("#") ? Self.tag(String(part.dropFirst())) : Self.word(String(part))
    }

    #expect(try Self.parse(text) == .and(expected))
  }

  // MARK: - Errors

  @Test(arguments: ["", "   ", "-", "\"\"", "!", "||", "(", "after:"])
  func aQueryWithNoTermIsAnError(text: String) throws {
    #expect(try Self.error(of: text).problem == .empty)
  }

  @Test(arguments: [
    ("#a && || #b", "||", 6), ("|| #a", "||", 0), ("#a || && #b", "&&", 6), ("! || #a", "||", 2),
    ("#a ()", "(", 3),
  ])
  func aMissingTermNamesTheOperator(text: String, term: String, start: Int) throws {
    let error = try Self.error(of: text)

    #expect(error.problem == .missingTerm)
    #expect(error.term == term)
    #expect(error.position.lowerBound == start)
  }

  @Test
  func aCloseNeedsAnOpen() throws {
    #expect(
      try Self.error(of: "#a )")
        == SearchQueryError(problem: .unmatchedClose, term: ")", position: 3..<4))
  }

  /// The end of a text that a person still types (QUERY.md, "The errors").
  @Test(arguments: [
    ("retry ||", "retry"), ("retry &&", "retry"), ("retry -", "retry"), ("retry !", "retry"),
    ("retry after:", "retry"), ("retry (", "retry"), ("retry (#bug", "retry (#bug)"),
    ("retry ((#bug || #ui", "retry ((#bug || #ui))"), ("retry (#bug ||", "retry (#bug)"),
    ("#bug or", "#bug"), ("#bug OR", "#bug"), ("#bug not", "#bug"), ("plan -(", "plan"),
    ("plan ( ||", "plan"), ("plan (#bug || -", "plan (#bug)"),
  ])
  func theEndOfATypedTextIsComplete(text: String, same: String) throws {
    #expect(try SearchQuery(parsing: text, timeZone: Self.zone) == SearchQuery(parsing: same, timeZone: Self.zone))
  }

  @Test func aWordOrAKeyThatIsNotOfTheSyntaxStaysAWordAtTheEnd() throws {
    #expect(try Self.parse("plan or") == .and([Self.word("plan"), Self.word("or")]))
    #expect(try Self.parse("plan error:").terms.map(\.text) == ["plan", "error:"])
  }

  @Test func anErrorInTheMiddleKeepsItsPlaceWhenAGroupIsOpenAtTheEnd() throws {
    let error = try Self.error(of: "(a || ) (b")

    #expect(error.problem == .missingTerm)
    #expect(error.term == "||")
    #expect(error.position == 3..<5)
  }

  @Test(arguments: ["after:", "before:", "created:", "updated:", "is:", "not:"])
  func aKeyOfTheSyntaxNeedsAValue(term: String) throws {
    let error = try Self.error(of: "retry \(term) more")

    #expect(error.problem == .missingValue)
    #expect(error.term == term)
  }

  // MARK: - Ranking text

  @Test
  func theRankingTextHasTheWordsAndThePhrasesThatAreNotExcluded() throws {
    let query = try SearchQuery(
      parsing: "retry \"token budget\" -flaky from:tool after:2026-01-01 @fix #release (a || !b)",
      timeZone: Self.zone)

    #expect(query.rankingText == "retry token budget a")
  }

  @Test
  func aTextWithAColonThatIsAWordRanksInItsPlace() throws {
    let query = try SearchQuery(
      parsing: "retry http://x.com color:red std::vector error: now", timeZone: Self.zone)

    #expect(query.rankingText == "retry http://x.com std::vector error: now")
  }

  @Test
  func aQueryWithOnlyFieldTermsHasNoRankingText() throws {
    let query = try SearchQuery(
      parsing: "from:tool #release after:2026-01-01", timeZone: Self.zone)

    #expect(query.rankingText.isEmpty)
  }

  @Test
  func aQueryGoesThroughJSONWithNoChange() throws {
    let query = try SearchQuery(
      parsing: "retry (from:tool || is:archived) -@fix after:2026-01-01", timeZone: Self.zone)

    let decoded = try JSONDecoder().decode(SearchQuery.self, from: JSONEncoder().encode(query))

    #expect(decoded == query)
  }
}
