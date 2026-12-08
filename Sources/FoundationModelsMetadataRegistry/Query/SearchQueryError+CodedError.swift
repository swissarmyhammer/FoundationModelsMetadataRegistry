import Foundation
import FoundationModelsExtras
import GraphQL

/// A query that does not parse is a `CodedError` with one code, so that no
/// package writes its own code for a bad query or a bad filter.
///
/// A problem with a place in the query gives the place two times, so that a
/// person and a program can find it: at the end of the message (" The place in
/// the query is <start>..<end>.") and as `start` and `end` in
/// `extensionFields`. `start` is the first character and `end` is the
/// character after the last, counted from 0. A problem with no place (an empty
/// query, a search that asks for the Trash) gives neither.
extension SearchQueryError: CodedError {
  /// The one code of a query that does not parse, for each noun:
  /// `INVALID_QUERY`.
  public static let code = "INVALID_QUERY"

  /// The code of the error: `SearchQueryError.code`.
  public var code: String { Self.code }

  /// What is wrong, and how to correct the query: the `errorDescription`, and
  /// the place of the problem when it has one.
  public var message: String {
    let text = errorDescription ?? Self.code
    guard let place else { return text }
    return text + " The place in the query is \(place.lowerBound)..\(place.upperBound)."
  }

  /// `start` and `end` of the place of the problem, or no key for a problem
  /// with no place.
  public var extensionFields: [String: Map] {
    guard let place else { return [:] }
    return ["start": .number(Number(place.lowerBound)), "end": .number(Number(place.upperBound))]
  }

  /// The place of the problem in the query, or `nil` when it has none.
  private var place: Range<Int>? {
    position.isEmpty ? nil : position
  }
}
