/// The text of the query syntax, for the description of a tool.
///
/// The forms and the rules here are the tables and the list items of
/// `QUERY.md`. A test compares the two, and parses an example of each form.
extension SearchQuery {
  /// One form of the syntax: one row of a table of `QUERY.md`.
  struct SyntaxForm: Sendable, Hashable {
    /// The ways to write the form.
    let forms: [String]

    /// What the form means.
    let meaning: String

    /// The ways to write the form, each one as code.
    var code: String { SearchQuery.code(of: forms) }
  }

  /// The forms of the syntax that belong to one key, and the rule of the
  /// values of that key.
  struct KeySyntax: Sendable, Hashable {
    /// The key that each form names.
    let key: String

    /// The forms that name the key: forms of ``syntaxTerms``.
    let forms: [String]

    /// The rule of the values of the key, or `nil` for none: a rule of
    /// ``syntaxSummary``.
    let rule: String?
  }

  /// The form of a tag in the table "The terms" of `QUERY.md`. It names the
  /// key `tags`.
  static let tagForm = "#<tag>"

  /// The form of an id in the table "The terms" of `QUERY.md`. It names the
  /// key `id`.
  static let idForm = "^<id>"

  /// The form of a cross reference in the table "The terms" of `QUERY.md`.
  /// It names no key.
  static let referenceForm = "@<moniker or id>"

  /// The form of the start of a range on `updated`, in the table "The terms"
  /// of `QUERY.md`.
  static let afterForm = "after:<date>"

  /// The form of the end of a range on `updated`, in the table "The terms" of
  /// `QUERY.md`.
  static let beforeForm = "before:<date>"

  /// The form of the date `created`, in the table "The terms" of `QUERY.md`.
  static let createdForm = "created:<date>"

  /// The form of the date `updated`, in the table "The terms" of `QUERY.md`.
  static let updatedForm = "updated:<date>"

  /// The rule of a space, from the table "The booleans" of `QUERY.md`, in
  /// short.
  static let spaceRule = "A space is \"and\"."

  /// The rule of a date, from the list "The rules" of `QUERY.md`, in short.
  static let dateRule = "A date is YYYY-MM-DD."

  /// The rule of a tag, `TagKey` of FoundationModelsExtras, from the list
  /// "The rules" of `QUERY.md`, in short.
  static let tagRule = "In a tag, letter case does not count, and a space, - and _ are the same."

  /// The rules of ``syntaxSummary``, in their order. A text of the syntax
  /// that has a part of these rules keeps this order.
  static let syntaxSummaryRules = [spaceRule, dateRule, tagRule]

  /// The forms of each key that has forms of its own, with the rule of its
  /// values. The order of the rows is the order of `SearchMetadata.Key`, and
  /// the form `<key>:<date>` of a key comes before its ranges. The rule of a
  /// date key is the date rule. A test parses each form and finds its key.
  static let syntaxKeyForms = [
    KeySyntax(key: SearchMetadata.Key.tags, forms: [tagForm], rule: tagRule),
    KeySyntax(key: SearchMetadata.Key.created, forms: [createdForm], rule: dateRule),
    KeySyntax(key: SearchMetadata.Key.updated, forms: [updatedForm, afterForm, beforeForm], rule: dateRule),
  ]

  /// The forms of ``syntaxTerms`` that name no key of their own, in the
  /// order of the table: each list can match them.
  ///
  /// A general form is each form of ``syntaxTerms`` that is not a key form
  /// (the id, the cross reference and the forms of ``syntaxKeyForms``). So
  /// each new form that names a key needs a row in ``syntaxKeyForms``: with
  /// no row, ``syntaxText(keys:dateKeys:)`` names it for each list.
  static let syntaxGeneralForms: [String] = {
    let keyForms = Set([idForm, referenceForm] + syntaxKeyForms.flatMap(\.forms))
    return syntaxTerms.flatMap(\.forms).filter { !keyForms.contains($0) }
  }()

  /// A short text of the syntax, for the description of a query parameter.
  ///
  /// Use it as it is, so that each tool says the same:
  ///
  /// ```swift
  /// @Guide(description: SearchQuery.syntaxSummary)
  /// var query: String
  /// ```
  public static let syntaxSummary =
    "The query. Terms: \(code(of: syntaxTerms)). Operators: \(code(of: syntaxOperators)). "
    + syntaxSummaryRules.joined(separator: " ")

  /// The text of the syntax for the `filter` of one list, limited to the keys
  /// of the items of that list. So the text names only the terms that an item
  /// of the list can match.
  ///
  /// The text has the general forms of the syntax, the form of the id (each
  /// item has an id), and the forms of each key that the keys contain and
  /// that has forms of its own: `tags`, `created` and `updated`. It then has
  /// the list of the keys, the operators, and the rules of ``syntaxSummary``.
  /// It never has the form of a cross reference, because a cross reference
  /// is not a key.
  ///
  /// - The list of the keys names each key one time, at its first place.
  /// - With no key (`keys` and `dateKeys` are both empty), the text has no
  ///   part "Keys".
  /// - The text has the date rule when `dateKeys` is not empty, or when the
  ///   forms of `created` or `updated` are in the text (also for a key in
  ///   `keys`).
  /// - The text has the tag rule only when the keys contain `tags`.
  ///
  /// ```swift
  /// let text = SearchQuery.syntaxText(keys: ["tags", "name"], dateKeys: ["updated"])
  /// ```
  ///
  /// - Parameters:
  ///   - keys: The keys of the items whose values are not dates.
  ///   - dateKeys: The keys of the items whose values are dates.
  /// - Returns: The text, with each form and each key as code.
  public static func syntaxText(keys: [String], dateKeys: [String] = []) -> String {
    var seen = Set<String>()
    let allKeys = (keys + dateKeys).filter { seen.insert($0).inserted }
    let rows = syntaxKeyForms.filter { allKeys.contains($0.key) }
    let terms = syntaxGeneralForms + [idForm] + rows.flatMap(\.forms)
    let usedRules = Set([spaceRule] + (dateKeys.isEmpty ? [] : [dateRule]) + rows.compactMap(\.rule))
    let rules = syntaxSummaryRules.filter(usedRules.contains)
    let keysPart = allKeys.isEmpty ? "" : "Keys: \(code(of: allKeys)). "
    return "Terms: \(code(of: terms)). " + keysPart
      + "Operators: \(code(of: syntaxOperators)). " + rules.joined(separator: " ")
  }

  /// The guide of the syntax, for the description of a tool or for the
  /// instructions of a model. It has the meaning of each form, and the rules
  /// that a person or a model needs to write a query.
  public static let syntaxGuide = """
    The terms of a query:
    \(list(of: syntaxTerms))

    The operators of a query:
    \(list(of: syntaxOperators))

    The rules of a query:
    \(syntaxRules.map { "- " + $0 }.joined(separator: "\n"))
    """

  /// The table "The terms" of `QUERY.md`.
  static let syntaxTerms = [
    SyntaxForm(
      forms: ["word"],
      meaning:
        "A plain word. It goes into the ranking. Inside an \"or\" or a \"not\", it is also a test of the text."
    ),
    SyntaxForm(
      forms: ["\"two words\""],
      meaning:
        "A phrase. The text of a match must have these words one after the other. It also goes into the ranking."
    ),
    SyntaxForm(
      forms: [tagForm],
      meaning:
        "The items with this tag. The same as `tags:<tag>`. Letter case does not count, and a space, a `-` and a `_` are the same: `#bug-fix` finds `Bug Fix`."
    ),
    SyntaxForm(forms: [idForm], meaning: "The item with this id. The same as `id:<id>`."),
    SyntaxForm(
      forms: [referenceForm],
      meaning:
        "A cross reference. The items that refer to the item with this moniker or this id. The other item can be of any noun."
    ),
    SyntaxForm(
      forms: ["<key>:<value>"], meaning: "The items whose metadata `key` has this value."),
    SyntaxForm(
      forms: [afterForm, beforeForm],
      meaning: "A range on `updated`. `after:` includes its day, and `before:` does not."),
    SyntaxForm(
      forms: [createdForm, updatedForm],
      meaning:
        "A date, or a range with `..`. The two days are in the range. One of them can be absent: `updated:2026-12-01..`."
    ),
    SyntaxForm(forms: ["is:<key>"], meaning: "The key is true. The same as `<key>:true`."),
    SyntaxForm(
      forms: ["not:<key>"], meaning: "The key is false, or the item does not have the key."),
  ]

  /// The table "The booleans" of `QUERY.md`.
  static let syntaxOperators = [
    SyntaxForm(forms: ["a b"], meaning: "And. A space between two terms is \"and\"."),
    SyntaxForm(forms: ["a && b"], meaning: "And."),
    SyntaxForm(forms: ["a || b"], meaning: "Or."),
    SyntaxForm(forms: ["!a", "-a"], meaning: "Not."),
    SyntaxForm(forms: ["( a b )"], meaning: "A group."),
  ]

  /// The list items of `QUERY.md` that the writer of a query needs.
  static let syntaxRules = [
    "\"Not\" binds before \"and\", and \"and\" binds before \"or\": `a b || !c` is `(a b) || (!c)`.",
    "A `-` must touch its term. A `-` alone is ignored, and `follow-up` is one word.",
    "A value can be in quotes, directly after its sigil or its `:`. Example: `@\"Fix login\"`, `#\"two words\"`, `folder:\"/Users/me/my app\"`.",
    "A term with a sigil (`#x`, `^x`, `@x`) is never a plain word, and its meaning does not depend on the items of the catalog. When no item has the tag, the id or the cross reference, the term matches no item, and its exclusion excludes no item. To search for the word, write it in quotes: `\"@Test\"`, `\"#include\"`.",
    "The date form is `YYYY-MM-DD`. A day starts at midnight of the time zone of the caller.",
    "Two tags are the same when they differ only in letter case and in their separators. A space, a `-`, a `_` and each other white space are one separator, a run of separators is one, and a separator at the start or at the end does not count. Each other character stays: `Bug Fix`, `bug-fix` and `bug_fix` are one tag, and `c++`, `c#` and `c` are three tags. The rule is `TagKey` of FoundationModelsExtras, and it is the rule of each noun.",
  ]

  /// The ways to write each form, in one line.
  private static func code(of forms: [SyntaxForm]) -> String {
    forms.map(\.code).joined(separator: ", ")
  }

  /// The texts, each one as code, in one line.
  private static func code(of texts: [String]) -> String {
    texts.map { "`\($0)`" }.joined(separator: ", ")
  }

  /// A list with the meaning of each form.
  private static func list(of forms: [SyntaxForm]) -> String {
    forms.map { "- \($0.code): \($0.meaning)" }.joined(separator: "\n")
  }
}
