extension SearchQuery {
  /// The expression of a query: terms, joined with "and", "or" and "not".
  ///
  /// A client writes the text of a query, so an expression can be very deep. It is
  /// thus a flat list and not a tree: no function here is recursive, and the
  /// release of an expression is the release of one array. Read the terms with
  /// `terms`, and not with a recursive function.
  ///
  /// An "and" in an "and" is one "and", and the same for an "or". Two "not"
  /// cancel.
  public struct Expression: Sendable, Hashable {
    /// One step of the postfix form. The parts of a join are directly before it.
    enum Step: Sendable, Hashable, Codable {
      /// One term.
      case term(Term)

      /// Each of the last `parts` expressions must pass.
      case and(parts: Int)

      /// One or more of the last `parts` expressions must pass.
      case or(parts: Int)

      /// The last expression must not pass.
      case not
    }

    /// The steps. The last one is the top of the expression.
    private(set) var steps: [Step]

    /// Makes an expression from its postfix form, which must be correct.
    fileprivate init(steps: [Step]) {
      self.steps = steps
    }

    // MARK: - Making an expression

    /// One term.
    public static func term(_ term: Term) -> Self {
      Self(steps: [.term(term)])
    }

    /// Each part must pass. One part is itself. No part gives an expression that
    /// always passes.
    public static func and(_ parts: [Self]) -> Self {
      var builder = Builder()
      var count = 0
      for part in parts {
        builder.steps += part.steps
        count += builder.takeParts(of: .and)
      }
      builder.join(count, as: .and)
      return builder.expression
    }

    /// One or more parts must pass. One part is itself. No part gives an
    /// expression that never passes.
    public static func or(_ parts: [Self]) -> Self {
      var builder = Builder()
      var count = 0
      for part in parts {
        builder.steps += part.steps
        count += builder.takeParts(of: .or)
      }
      builder.join(count, as: .or)
      return builder.expression
    }

    /// The expression must not pass.
    public static func not(_ expression: Self) -> Self {
      var builder = Builder(steps: expression.steps)
      builder.negate()
      return builder.expression
    }

    // MARK: - Reading an expression

    /// Each term, also an excluded one, in the order of the query.
    public var terms: [Term] {
      steps.compactMap { if case .term(let term) = $0 { term } else { nil } }
    }

    /// For each of `terms`, whether one or more "not" contain it.
    public var termsBelowNot: [Bool] {
      zip(steps, notCounts).compactMap { step, count in
        if case .term = step { count > 0 } else { nil }
      }
    }

    /// This expression with other terms in the places of its terms.
    ///
    /// - Parameter terms: the new terms, one for each of `terms`, in their order.
    /// - Returns: the expression.
    public func replacingTerms(with terms: [Term]) -> Self {
      var rest = terms[...]
      let steps = steps.map { step -> Step in
        guard case .term = step else { return step }
        guard let term = rest.popFirst() else {
          preconditionFailure("SearchQuery.Expression: a term has no replacement")
        }
        return .term(term)
      }
      precondition(rest.isEmpty, "SearchQuery.Expression: a replacement has no term")
      return Self(steps: steps)
    }

    /// Puts an expression in the place of each term. This is also correct for
    /// a term in an "or" and for a term below a "not". Example: a host changes
    /// `@name` into `@id1 || @id2` when two items have that name, and
    /// `!@name` becomes `!(@id1 || @id2)`.
    ///
    /// The result is the same as the expression that the public builders
    /// (`and`, `or`, `not`) make: an "or" in an "or" is one "or", and two "not"
    /// cancel. The work is one pass over the steps, with no recursion, so a
    /// deep expression is safe.
    ///
    /// - Parameter replacement: gives the expression for a term. Give
    ///   `.term(term)` to keep a term. It is called one time for each term, in
    ///   the order of `terms`. After an error, it is not called again.
    /// - Returns: the expression.
    /// - Throws: the error of `replacement`.
    public func replacingTerms(with replacement: (Term) throws -> Self) rethrows -> Self {
      let parents = parents
      var builder = Builder()
      // The count of the parts that each join of `steps` has in the result so far.
      var partCounts = [Int](repeating: 0, count: steps.count)
      for (index, step) in steps.enumerated() {
        switch step {
        case .term(let term): builder.steps += try replacement(term).steps
        case .not: builder.negate()
        case .and: builder.join(partCounts[index], as: .and)
        case .or: builder.join(partCounts[index], as: .or)
        }
        // The expression of this step is complete and at the end of the
        // builder. A join takes its parts now, as `and(_:)` and `or(_:)` do.
        guard let parent = parents[index] else { continue }
        switch steps[parent] {
        case .and: partCounts[parent] += builder.takeParts(of: .and)
        case .or: partCounts[parent] += builder.takeParts(of: .or)
        case .not, .term: break
        }
      }
      return builder.expression
    }

    /// The parts that must all pass: the parts of the top "and", or this
    /// expression.
    public var conjuncts: [Self] {
      guard case .and(let count) = steps.last else { return [self] }
      let parents = parents
      let top = steps.count - 1
      var parts: [Self] = []
      parts.reserveCapacity(count)
      var start = 0
      for index in 0..<top where parents[index] == top {
        parts.append(Self(steps: Array(steps[start...index])))
        start = index + 1
      }
      return parts
    }

    /// The terms that an even number of nots contains, in the order of the
    /// query.
    var rankingTerms: [Term] {
      zip(steps, notCounts).compactMap { step, count in
        if case .term(let term) = step, count.isMultiple(of: 2) { term } else { nil }
      }
    }

    /// Whether the expression is one plain word.
    var isWord: Bool {
      if steps.count == 1, case .term(let term) = steps[0] { term.test == .word } else { false }
    }

    /// The count of the nots that contain each step.
    private var notCounts: [Int] {
      let parents = parents
      var counts = [Int](repeating: 0, count: steps.count)
      // A parent is after its parts, so it has its count already.
      for index in steps.indices.reversed() {
        guard let parent = parents[index] else { continue }
        counts[index] = counts[parent] + (steps[parent] == .not ? 1 : 0)
      }
      return counts
    }

    /// The index of the join or the not that each step is a part of. The top has
    /// none.
    fileprivate var parents: [Int?] {
      var parents = [Int?](repeating: nil, count: steps.count)
      // The tops of the expressions that have no parent yet.
      var tops: [Int] = []
      for (index, step) in steps.enumerated() {
        for part in tops.suffix(step.partCount) { parents[part] = index }
        tops.removeLast(step.partCount)
        tops.append(index)
      }
      return parents
    }
  }
}

extension SearchQuery.Expression.Step {
  /// The count of the expressions before this step that are its parts.
  fileprivate var partCount: Int {
    switch self {
    case .term: 0
    case .not: 1
    case .and(let parts), .or(let parts): parts
    }
  }

  /// The value of one part that decides a join: `false` for an "and" and `true`
  /// for an "or". Not for a term and a not.
  fileprivate var decidingValue: Bool? {
    switch self {
    case .and: false
    case .or: true
    case .term, .not: nil
    }
  }
}

// MARK: - Codable

extension SearchQuery.Expression: Codable {
  /// Reads the postfix form.
  ///
  /// - Throws: `DecodingError` when the steps are not one expression.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    let steps = try container.decode([Step].self)
    var tops = 0
    for step in steps {
      let count = step.partCount
      guard count >= 0, count <= tops else {
        throw DecodingError.dataCorruptedError(
          in: container, debugDescription: "A join has more parts than there are.")
      }
      tops += 1 - count
    }
    guard tops == 1 else {
      throw DecodingError.dataCorruptedError(
        in: container, debugDescription: "The steps are not one expression.")
    }
    self.init(steps: steps)
  }

  /// Writes the postfix form.
  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(steps)
  }
}

// MARK: - The builder

extension SearchQuery.Expression {
  /// Makes the postfix form. The last expression of `steps` is the one that each
  /// function reads.
  struct Builder {
    /// How an expression joins its parts.
    enum Join {
      case and, or
    }

    /// The steps so far.
    var steps: [Step] = []

    /// The expression of the steps.
    var expression: SearchQuery.Expression { SearchQuery.Expression(steps: steps) }

    /// Puts a "not" on the last expression. Two nots cancel.
    mutating func negate() {
      if steps.last == .not { steps.removeLast() } else { steps.append(.not) }
    }

    /// Makes the last expression ready for a join.
    ///
    /// An expression of the same kind gives its own parts, so its join goes away.
    ///
    /// - Parameter join: the kind of the join.
    /// - Returns: the count of the parts that the last expression gives.
    mutating func takeParts(of join: Join) -> Int {
      switch (join, steps.last) {
      case (.and, .and(let parts)), (.or, .or(let parts)):
        steps.removeLast()
        return parts
      default:
        return 1
      }
    }

    /// Joins the last expressions. One part is itself.
    ///
    /// - Parameters:
    ///   - parts: the count of the parts.
    ///   - join: the kind of the join.
    mutating func join(_ parts: Int, as join: Join) {
      guard parts != 1 else { return }
      steps.append(join == .and ? .and(parts: parts) : .or(parts: parts))
    }
  }
}

// MARK: - The value

extension SearchQuery {
  /// Gives the value of an expression for many items.
  struct Evaluator: Sendable {
    /// The steps of the expression.
    private let steps: [Expression.Step]

    /// The index of the parent of each step (see `Expression.parents`).
    private let parents: [Int?]

    /// Whether each step is the first part of its parent.
    private let isFirstPart: [Bool]

    /// The place of each term step in `Expression.terms`, and `nil` for a
    /// step that is not a term.
    private let termPlaces: [Int?]

    /// Makes the evaluator of an expression.
    init(_ expression: Expression) {
      steps = expression.steps
      parents = expression.parents
      var seen = [Bool](repeating: false, count: steps.count)
      isFirstPart = parents.map { parent in
        guard let parent, !seen[parent] else { return false }
        seen[parent] = true
        return true
      }
      var place = 0
      termPlaces = steps.map { step in
        guard case .term = step else { return nil }
        defer { place += 1 }
        return place
      }
    }

    /// The value of the expression, when the value of some terms is not known.
    ///
    /// A part that decides its join ends it: the terms of the other parts are not
    /// read.
    ///
    /// - Parameter test: the value of a term, or `nil` when it is not known.
    /// - Returns: the value, or `nil` when it depends on a term with no value.
    func value(_ test: (Term) -> Bool?) -> Bool? {
      value { _, term in test(term) }
    }

    /// The value of the expression, when the value of some terms is not known,
    /// with the place of each term in `Expression.terms`.
    ///
    /// - Parameter test: the value of a term at a place, or `nil` when it is not
    ///   known.
    /// - Returns: the value, or `nil` when it depends on a term with no value.
    func value(_ test: (_ place: Int, _ term: Term) -> Bool?) -> Bool? {
      // The value so far of each join that has a part already: the value that
      // does not decide it, or `nil` when a part is not known.
      var open: [Bool?] = []
      var value: Bool?
      var index = 0
      while index < steps.count {
        switch steps[index] {
        case .term(let term):
          guard let place = termPlaces[index] else {
            preconditionFailure("SearchQuery.Evaluator: a term step has no place")
          }
          value = test(place, term)
        case .not: value = value.map { !$0 }
        case .and(parts: 0): value = true
        case .or(parts: 0): value = false
        case .and, .or: value = open.removeLast()
        }
        // Gives the value to the join, and to the join of the join when it
        // decides.
        while let parent = parents[index], let deciding = steps[parent].decidingValue {
          if isFirstPart[index] { open.append(!deciding) }
          guard value == deciding else {
            if value == nil { open[open.count - 1] = nil }
            break
          }
          open.removeLast()
          index = parent
        }
        index += 1
      }
      return value
    }
  }
}
