import Foundation
import FoundationModelsExtras

/// A query that does not parse is a `CodedError` with one code, so that no
/// package writes its own code for a bad query or a bad filter.
extension SearchQueryError: CodedError {
  /// The one code of a query that does not parse, for each noun:
  /// `INVALID_QUERY`.
  public static let code = "INVALID_QUERY"

  /// The code of the error: `SearchQueryError.code`.
  public var code: String { Self.code }

  /// What is wrong, and how to correct the query: the `errorDescription`.
  public var message: String { errorDescription ?? Self.code }
}
