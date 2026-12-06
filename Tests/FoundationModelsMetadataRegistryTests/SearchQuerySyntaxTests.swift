import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// The public text of the syntax, `QUERY.md` and the parser say the same.
struct SearchQuerySyntaxTests {
  typealias Parsed = SearchQueryTests

  /// The rows of the first table of a section of `QUERY.md`, with no header.
  static func rows(ofSection title: String) throws -> [String] {
    let lines = try RepositoryFiles.text(at: "QUERY.md").components(separatedBy: "\n")
    let start = try #require(lines.firstIndex(of: "## " + title))
    let table = lines[start...].drop { !$0.hasPrefix("|") }.prefix { $0.hasPrefix("|") }
    return Array(table.dropFirst(2))
  }

  /// The row of a form in a Markdown table, where a `|` needs a `\`.
  static func row(of form: SearchQuery.SyntaxForm) -> String {
    "| \(form.code.replacing("|", with: "\\|")) | \(form.meaning) |"
  }

  @Test
  func theFormsAreTheTablesOfTheDocument() throws {
    #expect(try Self.rows(ofSection: "The terms") == SearchQuery.syntaxTerms.map(Self.row))
    #expect(try Self.rows(ofSection: "The booleans") == SearchQuery.syntaxOperators.map(Self.row))
  }

  @Test(arguments: SearchQuery.syntaxRules)
  func eachRuleIsAListItemOfTheDocument(rule: String) throws {
    let lines = try RepositoryFiles.text(at: "QUERY.md").components(separatedBy: "\n")
    #expect(lines.contains("- " + rule))
  }

  /// A new form with no example here fails, so each form has a test with the
  /// parser.
  @Test
  func theParserReadsEachForm() throws {
    let day = try Parsed.midnight(2026, 12, 1)
    let nextDay = try Parsed.midnight(2026, 12, 2)
    let (a, b) = (Parsed.word("a"), Parsed.word("b"))
    let examples: [String: (query: String, expected: SearchQuery.Expression)] = [
      "word": ("login", Parsed.word("login")),
      "\"two words\"": ("\"two words\"", Parsed.phrase("two words")),
      "#<tag>": ("#bug", Parsed.tag("bug")),
      "^<id>": ("^x1", Parsed.field("id", "x1", text: "^x1")),
      "@<moniker or id>": ("@todo", Parsed.reference("todo")),
      "<key>:<value>": ("layer:user", Parsed.field("layer", "user")),
      "after:<date>": (
        "after:2026-12-01", Parsed.dates("after:2026-12-01", "updated", day, nil)
      ),
      "before:<date>": (
        "before:2026-12-01", Parsed.dates("before:2026-12-01", "updated", nil, day)
      ),
      "created:<date>": (
        "created:2026-12-01", Parsed.dates("created:2026-12-01", "created", day, nextDay)
      ),
      "updated:<date>": (
        "updated:2026-12-01..", Parsed.dates("updated:2026-12-01..", "updated", day, nil)
      ),
      "is:<key>": (
        "is:archived", .term(.init(text: "is:archived", test: .isTrue(key: "archived")))
      ),
      "not:<key>": (
        "not:archived", .term(.init(text: "not:archived", test: .isNotTrue(key: "archived")))
      ),
      "a b": ("a b", .and([a, b])),
      "a && b": ("a && b", .and([a, b])),
      "a || b": ("a || b", .or([a, b])),
      "!a": ("!a", .not(a)),
      "-a": ("-a", .not(a)),
      "( a b )": ("( a b )", .and([a, b])),
    ]
    let forms = (SearchQuery.syntaxTerms + SearchQuery.syntaxOperators).flatMap(\.forms)

    #expect(Set(forms) == Set(examples.keys))
    for (form, example) in examples {
      #expect(try Parsed.parse(example.query) == example.expected, "\(form)")
    }
  }

  @Test
  func thePublicTextsHaveEachForm() {
    for form in SearchQuery.syntaxTerms + SearchQuery.syntaxOperators {
      #expect(SearchQuery.syntaxSummary.contains(form.code))
      #expect(SearchQuery.syntaxGuide.contains("- \(form.code): \(form.meaning)"))
    }
    #expect(!SearchQuery.syntaxSummary.contains("\n"))
  }
}
