import CryptoKit
import Foundation

/// The place of the next page of a search. It is valid only for the query and
/// the kind of search that made it.
///
/// The text of a cursor (`description`) is opaque. Give it to a client, and
/// make the cursor again with `init(_:)`.
public struct SearchCursor: Sendable, Hashable, Codable, LosslessStringConvertible {
  /// Where the next page starts.
  enum Place: Sendable, Hashable, Codable {
    /// The keys of the matches or the groups that the pages before gave. The
    /// next page ranks the catalog again with no such match or group. So a
    /// change of the catalog between two pages gives no match two times, and
    /// loses only a removed match. The cursor grows by one page of keys for each
    /// page.
    case given([String])

    /// These ids remain. The answer of a model can change, so the next page
    /// does not ask the model again.
    case remaining([String])
  }

  /// The tier that gave the order.
  let tier: SearchTier

  /// Where the next page starts.
  let place: Place

  /// The digest of the query and the kind of search.
  let fingerprint: Data

  /// Makes a cursor.
  init(tier: SearchTier, place: Place, fingerprint: Data) {
    self.tier = tier
    self.place = place
    self.fingerprint = fingerprint
  }

  /// Makes a cursor from its text.
  ///
  /// - Parameter description: the text of a cursor.
  /// - Returns: `nil` when the text is not a cursor.
  public init?(_ description: String) {
    guard let data = Data(base64Encoded: description),
      let cursor = try? JSONDecoder().decode(SearchCursor.self, from: data)
    else { return nil }
    self = cursor
  }

  /// The text of the cursor. Two equal cursors have the same text.
  public var description: String {
    // A cursor has only text, numbers and bytes, so it always encodes.
    (try? Self.encoder().encode(self).base64EncodedString()) ?? ""
  }

  /// An encoder that gives the same bytes for the same value. With no sorted
  /// keys, the order of the keys can change.
  private static func encoder() -> JSONEncoder {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    return encoder
  }

  /// The digest that ties a cursor to its search.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - filter: the filter of the search, or `nil`.
  ///   - isGrouped: whether the search groups its matches.
  /// - Returns: the digest.
  /// - Throws: an error of the encoder.
  static func fingerprint(of query: SearchQuery, filter: SearchQuery?, isGrouped: Bool) throws
    -> Data
  {
    let encoder = encoder()
    var hash = SHA256()
    hash.update(data: try encoder.encode(query))
    hash.update(data: try encoder.encode(filter))
    hash.update(data: try encoder.encode(isGrouped))
    return Data(hash.finalize())
  }
}

/// A cursor of another query, or of another kind of search.
public struct SearchCursorMismatch: Error, Sendable, Hashable, LocalizedError {
  /// The problem.
  public var errorDescription: String? { "The cursor is not a cursor of this query." }
}
