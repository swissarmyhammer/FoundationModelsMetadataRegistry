import Foundation

/// Where a persistent `MetadataSearcher` keeps its catalog and its vectors,
/// and which embedding model made the vectors (plan.md decision #10).
///
/// Give it to `MetadataSearcher.init(persistence:mode:signals:embedder:selection:decision:defaultQuery:parents:onDiagnostic:)`
/// or to `SharedCatalogEmbedding.init(persistence:embedder:onDiagnostic:)`.
/// The items must be `Codable`.
///
/// ```swift
/// let searcher = await MetadataSearcher<TranscriptChunk>(
///     persistence: CatalogPersistence(
///         folder: home.appending(path: "session-search/server"),
///         embeddingModelID: "embeddinggemma-300m"),
///     mode: .retrieval,
///     embedder: embedder)
/// ```
///
/// The searcher reads the folder one time, at its start, and then writes it
/// after each change and each embed chunk, on a background queue. Only one
/// searcher (or one group of searchers that share one
/// `SharedCatalogEmbedding`) may use a folder at a time.
///
/// The stored vectors are valid only for one embedding model. When
/// `embeddingModelID` is not the id that the stored catalog was written
/// with, the searcher drops the stored catalog and starts empty, and the next
/// update of the caller builds it again.
public struct CatalogPersistence: Sendable, Equatable {
  /// The folder of the stored catalog. The searcher makes it when it does
  /// not exist, and keeps no other file in it.
  public let folder: URL

  /// The id of the embedding model of the searcher, for example its
  /// Hugging Face repository id. The stored vectors are kept only for this id.
  public let embeddingModelID: String

  /// Makes a persistence option.
  ///
  /// - Parameters:
  ///   - folder: the folder of the stored catalog.
  ///   - embeddingModelID: the id of the embedding model of the searcher.
  public init(folder: URL, embeddingModelID: String) {
    self.folder = folder
    self.embeddingModelID = embeddingModelID
  }

  /// The count of added or changed entries in the journal above which a
  /// save writes a new snapshot. The start replays each record of the
  /// journal, so this count bounds the time of a start. Source: the scale
  /// benchmark at 100,000 items (`Benchmarks/Results/2026-12-07-journal-replay`):
  /// a journal of 4,096 entries started in 2.24 s and one of 16,000 entries
  /// in 7.41 s, and the start limit is 5 s. 4,096 is the largest measured
  /// journal with a start below that limit (a margin of 55 %). A larger value
  /// makes fewer cuts, and each cut writes a snapshot of the whole catalog.
  ///
  /// The value holds for the measured replay cost: approximately 8 ms for
  /// each record of 20 entries at 100,000 items. Measure it again when the
  /// size of a record or the replay changes.
  static let defaultMaximumJournalEntries = 4_096

  /// The journal limit of entries of this folder. Only a measurement
  /// changes it.
  var maximumJournalEntries = Self.defaultMaximumJournalEntries

  /// Whether a journal larger than the snapshot is cut by a new snapshot.
  /// Only a measurement turns it off.
  var cutsAJournalLargerThanTheSnapshot = true

  /// Makes a persistence option with another journal limit of entries. Only
  /// for a measurement of the journal (the scale benchmark): an app uses
  /// `init(folder:embeddingModelID:)`.
  ///
  /// - Parameters:
  ///   - folder: the folder of the stored catalog.
  ///   - embeddingModelID: the id of the embedding model of the searcher.
  ///   - maximumJournalEntries: the count of added or changed entries in the
  ///     journal above which a save writes a new snapshot.
  ///   - cutsAJournalLargerThanTheSnapshot: whether a journal larger than the
  ///     snapshot is cut by a new snapshot.
  @_spi(Measurement)
  public init(
    folder: URL, embeddingModelID: String, maximumJournalEntries: Int,
    cutsAJournalLargerThanTheSnapshot: Bool
  ) {
    self.init(folder: folder, embeddingModelID: embeddingModelID)
    self.maximumJournalEntries = maximumJournalEntries
    self.cutsAJournalLargerThanTheSnapshot = cutsAJournalLargerThanTheSnapshot
  }

  /// The file of the snapshot: the whole catalog at one generation.
  var snapshotURL: URL { folder.appendingPathComponent(CatalogFileFormat.snapshotFileName) }

  /// The file of the journal: the changes after the snapshot.
  var journalURL: URL { folder.appendingPathComponent(CatalogFileFormat.journalFileName) }
}
