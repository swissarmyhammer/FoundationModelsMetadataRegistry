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

  /// The parts of a default query that apply beside this query: each part
  /// that has no key that this query names.
  ///
  /// - Parameter defaultQuery: the default query of the catalog.
  /// - Returns: the parts.
  func applicableParts(of defaultQuery: SearchQuery?) -> [Expression] {
    let named = Self.keys(of: expression)
    return defaultQuery?.expression.conjuncts.filter { named.isDisjoint(with: Self.keys(of: $0)) }
      ?? []
  }

  /// The keys that the terms of an expression name.
  private static func keys(of expression: Expression) -> Set<String> {
    Set(
      expression.allTerms.compactMap { term in
        if case .reference = term.test { referenceKey } else { term.test.key }
      })
  }

  /// The metadata keys that the query names, in their order, each one time.
  var metadataKeys: [String] {
    var seen: Set<String> = []
    return expression.allTerms.compactMap(\.test.key).filter { seen.insert($0).inserted }
  }
}

extension SearchQuery.Test {
  /// The metadata key that the test reads, or `nil` for a test of the text and
  /// for a cross reference.
  fileprivate var key: String? {
    switch self {
    case .word, .phrase, .reference: nil
    case .field(let key, _), .dates(let key, _), .isTrue(let key), .isNotTrue(let key): key
    }
  }
}

extension SearchQuery.Expression {
  /// The parts that must all pass: the parts of an "and", or the expression.
  var conjuncts: [Self] {
    if case .and(let parts) = self { return parts }
    return [self]
  }

  /// Whether the expression is one plain word.
  var isWord: Bool {
    if case .term(let term) = self { return term.test == .word }
    return false
  }

  /// Each term, also an excluded one, in the order of the query.
  var allTerms: [SearchQuery.Term] {
    switch self {
    case .term(let term): [term]
    case .and(let parts), .or(let parts): parts.flatMap(\.allTerms)
    case .not(let inner): inner.allTerms
    }
  }

  /// The value of the expression, when the value of some terms is not known.
  ///
  /// - Parameter test: the value of a term, or `nil` when it is not known.
  /// - Returns: the value, or `nil` when it depends on a term with no value.
  func value(_ test: (SearchQuery.Term) -> Bool?) -> Bool? {
    switch self {
    case .term(let term): test(term)
    case .not(let inner): inner.value(test).map { !$0 }
    case .and(let parts): Self.value(of: parts, decidedBy: false, test)
    case .or(let parts): Self.value(of: parts, decidedBy: true, test)
    }
  }

  /// The value of an "and" or an "or".
  ///
  /// - Parameters:
  ///   - parts: the parts.
  ///   - deciding: the value of one part that decides the result: `false` for
  ///     an "and", `true` for an "or".
  ///   - test: the value of a term.
  /// - Returns: the value, or `nil` when it is not known.
  private static func value(
    of parts: [Self], decidedBy deciding: Bool, _ test: (SearchQuery.Term) -> Bool?,
  ) -> Bool? {
    var isKnown = true
    for part in parts {
      switch part.value(test) {
      case deciding?: return deciding
      case nil: isKnown = false
      default: break
      }
    }
    return isKnown ? !deciding : nil
  }
}
