import Foundation

/// The test of a word or a phrase against the text of an item: the tokens of
/// the term are one after the other in the tokens of the text.
struct SearchTextTest {
  /// The text of the term.
  private let text: String

  /// The tokens of the term. Empty for a term such as `:)`.
  let tokens: [String]

  /// Makes the test of a term.
  ///
  /// - Parameter text: the text of the term.
  init(_ text: String) {
    self.text = text
    tokens = Tokenizer.tokenize(text: text)
  }

  /// Whether an item passes. Each short text and the long text is a text of its
  /// own, so a phrase cannot start in one of them and end in another one.
  ///
  /// - Parameters:
  ///   - shortTexts: the short texts of the item.
  ///   - longText: the long text of the item.
  /// - Returns: `true` when one of the texts has the term.
  func passes(shortTexts: [String], longText: String) -> Bool {
    shortTexts.contains(where: isIn) || isIn(longText)
  }

  /// Whether a text has the term. A term with no token is compared as it is.
  private func isIn(_ source: String) -> Bool {
    tokens.isEmpty
      ? source.range(of: text, options: .caseInsensitive) != nil
      : Tokenizer.tokenize(text: source).contains(tokens)
  }
}

extension SearchQuery {
  /// Whether one item passes this query, with no index and no ranking. A
  /// change feed and a history use this.
  ///
  /// Each term is a test: the text of the item must have each plain word that
  /// is not excluded. A term whose key the item does not have is a miss.
  ///
  /// No default applies, also not the default that hides the Trash: a change
  /// feed must see that an item went into the Trash. For a list, use
  /// `matches(_:defaultQuery:parent:canSeeTarget:)`.
  ///
  /// - Parameter item: the item.
  /// - Returns: `true` when the item passes.
  public func matches(_ item: some SearchableMetadata) -> Bool {
    matches(item, defaultQuery: nil, hidesTrash: false)
  }

  /// Whether one item passes this query and the default query of its catalog,
  /// with no index and no ranking.
  ///
  /// The default query applies as in a `MetadataSearcher` that has it: each of
  /// its terms applies on its own, when this query does not name its key. An
  /// item in the Trash is hidden, as in each catalog, when this query does not
  /// name `trashed`. The rest is the same as in `matches(_:)`.
  ///
  /// - Parameters:
  ///   - item: the item.
  ///   - defaultQuery: the default query of the catalog, or `nil`.
  ///   - parent: the metadata of the parent of the item, or `nil`. The item takes
  ///     the keys of `SearchableMetadata.keysFromParent` from it. Defaults to
  ///     `nil`.
  ///   - canSeeTarget: whether the caller can see the target of a reference
  ///     (`TargetVisibility`), or `nil`, the default, when it can see each one.
  ///     With a hidden parent, `parent` is not read.
  /// - Returns: `true` when the item passes.
  public func matches<Item: SearchableMetadata>(
    _ item: Item, defaultQuery: SearchQuery?, parent: SearchMetadata? = nil,
    canSeeTarget: TargetVisibility? = nil,
  ) -> Bool {
    matches(
      item, defaultQuery: defaultQuery, parent: parent, canSeeTarget: canSeeTarget, hidesTrash: true)
  }

  /// The work of `matches(_:)` and `matches(_:defaultQuery:parent:canSeeTarget:)`.
  private func matches<Item: SearchableMetadata>(
    _ item: Item, defaultQuery: SearchQuery?, parent: SearchMetadata? = nil,
    canSeeTarget: TargetVisibility? = nil, hidesTrash: Bool,
  ) -> Bool {
    let filter = Evaluator(
      .and(applicableParts(of: defaultQuery, hidesTrash: hidesTrash) + [expression]))
    let all = item.searchMetadata
    let metadata = all.visible(to: canSeeTarget)
    let parentIsHidden = all.parent != nil && metadata.parent == nil
    let facts = SearchFacts(
      id: item.id, metadata: metadata,
      keysFromParent: Set(Item.keysFromParent.map { $0.lowercased() }),
      parent: { parentIsHidden ? nil : parent })
    let tester = SearchMetadataTester(timeZone: timeZone)
    let byMetadata = filter.value {
      tester.value(of: $0.test, for: facts)
    }
    if let byMetadata { return byMetadata }
    let shortTexts = metadata.shortTexts(id: item.id)
    let longText = item.textForWords(from: item.renderBlock())
    return filter.value {
      tester.value(of: $0.test, for: facts)
        ?? SearchTextTest($0.text).passes(shortTexts: shortTexts, longText: longText)
    } ?? false
  }

  /// The metadata keys that this query names and no item of a list has, in the
  /// order of the query, with no index and no embedder.
  ///
  /// A list with a filter (`matches(_:defaultQuery:parent:canSeeTarget:)`) that is empty gives
  /// these keys, so the person can see why. They are the `unknownKeys` of a search
  /// over the same items. An item has a key that it takes from its parent.
  ///
  /// - Parameters:
  ///   - items: the items that the viewer can see, before the filter.
  ///   - parents: the metadata of the parents of the items. Defaults to none.
  ///   - canSeeTarget: whether the caller can see the target of a reference, or
  ///     `nil`, the default. A key that only a hidden reference gives is unknown.
  /// - Returns: the keys. With no item, each key that the query names.
  public func unknownKeys<Item: SearchableMetadata>(
    in items: [Item], parents: [MetadataParent] = [], canSeeTarget: TargetVisibility? = nil,
  ) -> [String] {
    let keys = metadataKeys
    guard !keys.isEmpty else { return [] }
    let parents = MetadataParents(keys: Item.keysFromParent, parents: parents)
    let facts = items.map {
      parents.facts(id: $0.id, metadata: $0.searchMetadata, canSeeTarget: canSeeTarget)
    }
    return keys.filter { key in !facts.contains { $0.hasKey(key) } }
  }
}
