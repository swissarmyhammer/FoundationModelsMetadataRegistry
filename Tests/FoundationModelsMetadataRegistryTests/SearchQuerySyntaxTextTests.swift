import Foundation
import Testing

@testable import FoundationModelsMetadataRegistry

/// The text of the syntax of one list, `SearchQuery.syntaxText(keys:dateKeys:)`.
///
/// Each expected text is the output of `CatalogListFilter.syntaxText(keys:dateKeys:)`
/// of FoundationModelsMultitool at commit 64d7618d for the same input. That
/// package removes its copy when the two texts are the same. Two cases are a
/// decision of Multitool (2026-12-10), and their expected texts are written
/// here: a list with no key has no part "Keys", and a date key in `keys` gives
/// the date rule.
struct SearchQuerySyntaxTextTests {
  typealias Parsed = SearchQueryTests

  /// The example value of a `<date>` placeholder.
  static let exampleDate = "2026-12-01"

  /// The example value of each other placeholder.
  static let exampleValue = "x"

  /// The text of a list with a tag, a name and the date `updated`.
  @Test
  func aListWithADateKeyHasTheDateTermsAndTheDateRule() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `#<tag>`, `updated:<date>`, `after:<date>`, `before:<date>`. Keys: `tags`, `name`, `updated`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD. In a tag, letter case does not count, and a space, - and _ are the same."#
    #expect(SearchQuery.syntaxText(keys: ["tags", "name"], dateKeys: ["updated"]) == expected)
  }

  /// The text of a list with a tag and a name, and no date. The date keys
  /// are empty by default.
  @Test
  func aListWithNoDateKeyHasNoDateRule() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `#<tag>`. Keys: `tags`, `name`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". In a tag, letter case does not count, and a space, - and _ are the same."#
    #expect(SearchQuery.syntaxText(keys: ["tags", "name"]) == expected)
  }

  /// The text of a list with the two dates of the syntax and no tag.
  @Test
  func aListWithTheTwoDatesHasTheTermsOfEachDate() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `created:<date>`, `updated:<date>`, `after:<date>`, `before:<date>`. Keys: `name`, `created`, `updated`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD."#
    #expect(SearchQuery.syntaxText(keys: ["name"], dateKeys: ["created", "updated"]) == expected)
  }

  /// The text of a list with no key: the general forms and the id only, and
  /// no part "Keys" (a decision of Multitool).
  @Test
  func aListWithNoKeyHasNoKeysPart() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and"."#
    #expect(SearchQuery.syntaxText(keys: []) == expected)
  }

  /// A date key of the syntax in `keys`, and not in `dateKeys`, gives its
  /// date forms and the date rule (a decision of Multitool).
  @Test
  func aDateKeyOfTheSyntaxInTheKeysHasTheDateRule() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `updated:<date>`, `after:<date>`, `before:<date>`. Keys: `updated`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD."#
    #expect(SearchQuery.syntaxText(keys: ["updated"]) == expected)
  }

  /// A date key with no term of its own gives the date rule and no date term.
  @Test
  func aDateKeyWithNoTermOfItsOwnHasTheDateRule() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `#<tag>`. Keys: `tags`, `sentAt`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD. In a tag, letter case does not count, and a space, - and _ are the same."#
    #expect(SearchQuery.syntaxText(keys: ["tags"], dateKeys: ["sentAt"]) == expected)
  }

  /// The text of a list with only a date key.
  @Test
  func aListWithOnlyADateKeyHasTheDateTermsAndTheDateRule() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `updated:<date>`, `after:<date>`, `before:<date>`. Keys: `updated`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD."#
    #expect(SearchQuery.syntaxText(keys: [], dateKeys: ["updated"]) == expected)
  }

  /// A key two times gives its forms one time, and the list of the keys
  /// names it one time.
  @Test
  func aKeyTwoTimesGivesItsFormsOneTime() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `#<tag>`. Keys: `tags`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". In a tag, letter case does not count, and a space, - and _ are the same."#
    #expect(SearchQuery.syntaxText(keys: ["tags", "tags"]) == expected)
  }

  /// A key in `keys` and in `dateKeys` comes one time in the list of the
  /// keys, at its first place.
  @Test
  func aKeyInBothListsComesOneTimeAtItsFirstPlace() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `updated:<date>`, `after:<date>`, `before:<date>`. Keys: `updated`, `name`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD."#
    #expect(SearchQuery.syntaxText(keys: ["updated", "name"], dateKeys: ["name", "updated"]) == expected)
  }

  /// The forms come in the order of the table of the keys, and not in the
  /// order of the input: the forms of `created` before the forms of
  /// `updated`. The list of the keys keeps the order of the input.
  @Test
  func theFormsFollowTheOrderOfTheTableAndNotOfTheInput() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`, `created:<date>`, `updated:<date>`, `after:<date>`, `before:<date>`. Keys: `updated`, `created`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD."#
    #expect(SearchQuery.syntaxText(keys: [], dateKeys: ["updated", "created"]) == expected)
  }

  /// A list whose keys have no forms of their own has the general forms and
  /// the id only, and names its keys.
  @Test
  func keysWithNoFormsOfTheirOwnGiveTheGeneralFormsAndTheId() {
    let expected =
      #"Terms: `word`, `"two words"`, `<key>:<value>`, `is:<key>`, `not:<key>`, `^<id>`. Keys: `name`, `files`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and"."#
    #expect(SearchQuery.syntaxText(keys: ["name", "files"]) == expected)
  }

  /// The summary of the syntax keeps its text when its rules become parts
  /// that `syntaxText(keys:dateKeys:)` also uses.
  @Test
  func theSummaryKeepsItsText() {
    let expected =
      #"The query. Terms: `word`, `"two words"`, `#<tag>`, `^<id>`, `@<moniker or id>`, `<key>:<value>`, `after:<date>`, `before:<date>`, `created:<date>`, `updated:<date>`, `is:<key>`, `not:<key>`. Operators: `a b`, `a && b`, `a || b`, `!a`, `-a`, `( a b )`. A space is "and". A date is YYYY-MM-DD. In a tag, letter case does not count, and a space, - and _ are the same."#
    #expect(SearchQuery.syntaxSummary == expected)
  }

  /// Each form of a key of the syntax names that key, as the parser reads
  /// the form.
  @Test(arguments: SearchQuery.syntaxKeyForms)
  func eachFormOfAKeyNamesTheKey(row: SearchQuery.KeySyntax) throws {
    let keys = try row.forms.map(Self.namedKey(of:))
    #expect(keys == row.forms.map { _ in row.key })
  }

  /// The form of the id names the key `id`, as the parser reads the form.
  @Test
  func theFormOfTheIdNamesTheId() throws {
    #expect(try Self.namedKey(of: SearchQuery.idForm) == SearchMetadata.Key.id)
  }

  /// The key that the parser reads from one form, with an example value in
  /// each placeholder.
  ///
  /// - Parameter form: The form, for example `after:<date>`.
  /// - Returns: The key of the test of the term, or `nil` for a test with no
  ///   key.
  /// - Throws: `SearchQueryError` when the example does not parse.
  static func namedKey(of form: String) throws -> String? {
    let example = form.replacing("<date>", with: exampleDate).replacing(/<[^>]*>/, with: exampleValue)
    switch try Parsed.parse(example).terms.first?.test {
    case .field(let key, _), .dates(let key, _), .isTrue(let key), .isNotTrue(let key): return key
    case .word, .phrase, .reference, nil: return nil
    }
  }
}
