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
  fileprivate var key: String? {
    switch self {
    case .word, .phrase, .reference: nil
    case .field(let key, _), .dates(let key, _), .isTrue(let key), .isNotTrue(let key): key
    }
  }
}
