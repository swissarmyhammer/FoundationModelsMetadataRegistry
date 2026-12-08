import Foundation
import FoundationModelsExtras

extension SearchHit {
  /// The row of the hit in the unified search: one row of a section of
  /// `SearchResult` of FoundationModelsExtras. Each noun gives its rows with this
  /// function, so each section has the same form.
  ///
  /// - The title is the first `name` of the metadata; else the first line of
  ///   the block that is not blank; else the id.
  /// - The snippet is the text of `snippet`, or `nil` when the search asked for
  ///   no snippet.
  /// - The matched keys are `matchedKeys`.
  ///
  /// - Parameter noun: the SINGULAR noun of the tool's noun table, for
  ///   example `skill`, `session` or `mcp server`: the noun of the section, and
  ///   the word of the `nouns:` argument of the unified search.
  /// - Returns: the row.
  public func row(noun: String) -> SearchRow {
    SearchRow(
      id: ToolkitID(id), noun: noun, title: title, snippet: snippet?.text,
      matchedKeys: matchedKeys)
  }

  /// The title of the row (see `row(noun:)`).
  private var title: String {
    if let name = metadata.texts(forKey: SearchMetadata.Key.name).first(where: { !$0.isBlank }) {
      return name
    }
    let firstLine = block.split(whereSeparator: \.isNewline).first { !String($0).isBlank }
    return firstLine.map { String($0).trimmingCharacters(in: .whitespaces) } ?? id
  }
}

extension String {
  /// Whether the text has only white space.
  fileprivate var isBlank: Bool {
    allSatisfy(\.isWhitespace)
  }
}
