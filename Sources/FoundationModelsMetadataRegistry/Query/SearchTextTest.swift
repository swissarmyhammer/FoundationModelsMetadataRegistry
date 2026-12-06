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

  /// Whether an item passes. The id and the text of the item are two texts,
  /// so a phrase cannot start in one of them and end in the other.
  ///
  /// - Parameters:
  ///   - id: the id of the item.
  ///   - indexedText: the indexed text of the item.
  /// - Returns: `true` when one of the two texts has the term.
  func passes(id: String, indexedText: String) -> Bool {
    isIn(id) || isIn(indexedText)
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
  /// is not excluded. There is no catalog here, so a term whose key the item
  /// does not have is a miss, and not a plain word.
  ///
  /// - Parameter item: the item.
  /// - Returns: `true` when the item passes.
  public func matches(_ item: some SearchableMetadata) -> Bool {
    let metadata = item.searchMetadata
    let tester = SearchMetadataTester(timeZone: timeZone)
    let byMetadata = expression.value {
      tester.value(of: $0.test, id: item.id, metadata: metadata)
    }
    if let byMetadata { return byMetadata }
    let indexedText = item.renderIndexedText(from: item.renderBlock())
    return expression.value {
      tester.value(of: $0.test, id: item.id, metadata: metadata)
        ?? SearchTextTest($0.text).passes(id: item.id, indexedText: indexedText)
    } ?? false
  }
}
