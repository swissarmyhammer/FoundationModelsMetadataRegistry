import Synchronization

/// The counted work of one search, with no clock (card 01M9FZAGF4NW01C7KKCQ9MPT0D).
///
/// A test of the cost of a search reads these counts: they are the same on each
/// Mac, also on a Mac with much load, so a test fails when the work comes back.
@_spi(Measurement)
public struct SearchWork: Sendable, Equatable {
  /// The count of times that the search tokenized the id of a hit and made the
  /// trigrams of its parts, for the matched keys of the hit
  /// (`SearchHit.matchedKeys`). The stored hashes of the id
  /// (`ShortTextHashes`) add nothing for each id that the hashes rule out. An id
  /// that shares a word or a trigram with the query is counted, also when the
  /// query does not find it.
  public internal(set) var idTrigramSets = 0

  /// The count of items that the search tested for the default `not:trashed`:
  /// each item whose own metadata has the key of the Trash
  /// (`MetadataIndex.slotsWithTrashKey`). When the items take the key from their
  /// parents, each item is tested.
  public internal(set) var trashTests = 0
}

/// Counts the work of one search. Each measured search has its own counter, so
/// two searches at the same time never share a count.
final class SearchWorkCounter: Sendable {
  /// The counts so far.
  private let counts = Mutex(SearchWork())

  /// The counts so far.
  var work: SearchWork {
    counts.withLock { $0 }
  }

  /// Adds to the counts.
  ///
  /// - Parameters:
  ///   - idTrigramSets: the count to add to `SearchWork.idTrigramSets`.
  ///   - trashTests: the count to add to `SearchWork.trashTests`.
  func add(idTrigramSets: Int = 0, trashTests: Int = 0) {
    counts.withLock {
      $0.idTrigramSets += idTrigramSets
      $0.trashTests += trashTests
    }
  }
}

/// The measurement door of the work of a search.
extension MetadataSearcher {
  /// Searches the catalog as `search(query:filter:limit:snippet:cursor:list:visible:canSeeTarget:)`
  /// does with no filter, no snippet and no cursor, and counts its work.
  ///
  /// Only for a measurement of the cost of a search: an app uses `search`.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - limit: the maximum number of hits.
  /// - Returns: the counts of the work of the search.
  /// - Throws: each error of `search`.
  @_spi(Measurement)
  public func searchWork(query: SearchQuery, limit: Int) async throws -> SearchWork {
    let counter = SearchWorkCounter()
    _ = try await hitPage(
      query: query, filter: nil, limit: limit, snippet: nil, cursor: nil, list: nil, visible: nil,
      canSeeTarget: nil, makesCursors: false, work: counter)
    return counter.work
  }
}
