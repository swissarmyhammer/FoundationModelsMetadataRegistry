/// How a query applies to a catalog: which part of its expression is a test,
/// and which keys it names.
extension SearchQuery {
  /// The key that a cross reference term names, for a default query.
  private static let referenceKey = String(SearchQuerySigil.reference.rawValue)

  /// Whether a plain word is outside each "or" and each "not". Such a word
  /// only ranks, so the order of the ranking decides which items are matches.
  var hasRankingOnlyWord: Bool {
    expression.conjuncts.contains(where: \.isWord)
  }

  /// The part of the expression that an item must pass: the expression with
  /// no word that only ranks.
  var tests: [Expression] {
    expression.conjuncts.filter { !$0.isWord }
  }

  /// The default of each catalog: an item in the Trash is hidden (decision
  /// of the user, 2026-12-07). No package writes this term.
  static let trashDefault = Expression.term(
    Term(text: "not:\(SearchMetadata.Key.trashed)", test: .isNotTrue(key: SearchMetadata.Key.trashed)))

  /// The parts of the defaults that apply beside this query: each part of the
  /// default query of the catalog, and `trashDefault`, that has no key that
  /// this query names. So `is:trashed` lists the Trash.
  ///
  /// - Parameters:
  ///   - defaultQuery: the default query of the catalog.
  ///   - hidesTrash: whether `trashDefault` applies. Only `matches(_:)` (a
  ///     change feed and a history) gives `false`.
  /// - Returns: the parts.
  func applicableParts(of defaultQuery: SearchQuery?, hidesTrash: Bool = true) -> [Expression] {
    let named = Self.keys(of: expression)
    let parts = (defaultQuery?.expression.conjuncts ?? []) + (hidesTrash ? [Self.trashDefault] : [])
    return parts.filter { named.isDisjoint(with: Self.keys(of: $0)) }
  }

  /// Whether the query asks for the Trash: a term names `trashed` in another
  /// form than a plain `not:trashed`. A searcher made with a plural refuses such
  /// a search with `.trashIsAList`. A composer that searches many nouns tests it
  /// one time, before it asks a noun, so that it refuses one time
  /// (`Trash.searchCorrective(nouns:)`). The rule is the one of the searcher.
  public var asksForTrash: Bool { trashTerm != nil }

  /// The first term that asks for the Trash: a term that names `trashed` in
  /// another form than a plain `not:trashed`, which is the default of each
  /// catalog. `nil` when no term asks for it.
  var trashTerm: Term? {
    zip(expression.terms, expression.termsBelowNot).first { term, isBelowNot in
      guard term.test.key == SearchMetadata.Key.trashed else { return false }
      if case .isNotTrue = term.test, !isBelowNot { return false }
      return true
    }?.0
  }

  /// The keys that the terms of an expression name.
  private static func keys(of expression: Expression) -> Set<String> {
    Set(
      expression.terms.compactMap { term in
        if case .reference = term.test { referenceKey } else { term.test.key }
      })
  }

  /// The metadata keys that the query names, in their order, each one time.
  var metadataKeys: [String] {
    var seen: Set<String> = []
    return expression.terms.compactMap(\.test.key).filter { seen.insert($0).inserted }
  }
}

extension SearchQuery.Test {
  /// The metadata key that the test reads, or `nil` for a test of the text and
  /// for a cross reference.
  var key: String? {
    switch self {
    case .word, .phrase, .reference: nil
    case .field(let key, _), .dates(let key, _), .isTrue(let key), .isNotTrue(let key): key
    }
  }
}
