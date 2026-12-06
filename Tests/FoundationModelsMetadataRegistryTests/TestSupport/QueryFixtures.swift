import Foundation

@testable import FoundationModelsMetadataRegistry

/// An item with metadata, for the tests of the query search.
struct QueryItem: SearchableMetadata {
  /// The id of the item.
  let id: String

  /// The block of the item, which is also its indexed text.
  let block: String

  /// The metadata of the item.
  let searchMetadata: SearchMetadata

  /// Makes an item.
  init(
    _ id: String, _ block: String, _ values: [String: MetadataValue] = [:],
    references: [MetadataReference] = [],
  ) {
    self.id = id
    self.block = block
    searchMetadata = SearchMetadata(values, references: references)
  }

  /// Gives the block, verbatim.
  func renderBlock() -> String { block }
}

extension SearchQuery {
  /// Parses a query with days in GMT, so that no test depends on the machine.
  static func gmt(_ text: String) throws -> SearchQuery {
    try SearchQuery(parsing: text, timeZone: .gmt)
  }
}
