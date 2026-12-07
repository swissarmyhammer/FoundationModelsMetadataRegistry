import Logging

/// The single shared diagnostics surface every tier of
/// `FoundationModelsMetadataRegistry` emits through (plan.md §1 "Graceful
/// degradation ... every degradation is reported, never silent"). Generalizes
/// Multitool's `Librarian.PrefilterCutEvent` / `onPrefilterCut` pattern
/// (plan.md §2) into one payload-carrying enum delivered via a single
/// `onDiagnostic: @Sendable (MetadataDiagnostic) -> Void` callback, so later
/// tasks add cases here rather than inventing parallel diagnostic
/// mechanisms.
public enum MetadataDiagnostic: Sendable, Equatable {
  /// Maps one of FoundationModelsRanker's neutral `RankDiagnostic` cases
  /// into the same-named case of this channel — how `MetadataSearcher`
  /// forwards the selection tier's diagnostics (now emitted by Ranker's
  /// `SelectionTier`) through its existing `onDiagnostic` callback
  /// unchanged for consumers.
  ///
  /// - Parameter diagnostic: the Ranker diagnostic to map.
  init(_ diagnostic: RankDiagnostic) {
    switch diagnostic {
    case .retrievalCut(let considered, let kept):
      self = .retrievalCut(considered: considered, kept: kept)
    case .unknownSelectedId(let id):
      self = .unknownSelectedId(id: id)
    case .embeddingUnavailable:
      self = .embeddingUnavailable
    }
  }

  /// A catalog item's `id` collided with one already indexed. The
  /// duplicate is dropped and the first-seen item is kept —
  /// `MetadataIndex`'s duplicate-id policy: never a crash, never silent.
  case duplicateId(id: String)

  /// No embedder is configured (or none of the catalog's items carry an
  /// embedding yet), so cosine ranking was skipped and results degraded to
  /// keyword-only (BM25 + trigram).
  case embeddingUnavailable

  /// The selection model returned an id absent from the current candidate
  /// set. Guided generation limits the answer to the shape of `Selection`,
  /// not to the candidate ids, so the tier removes such an id from the
  /// answer and reports it here (plan.md §6).
  case unknownSelectedId(id: String)

  /// The over-budget capacity fallback (plan.md §6) cut the candidate set
  /// from `considered` items down to `kept` before seeding a one-off
  /// selection session — the `onPrefilterCut` pattern generalized to
  /// ranked retrieval.
  ///
  /// Never reported. FoundationModelsRanker's `SelectionTier` stopped
  /// cutting candidates: over budget it divides the catalog into runs and
  /// gives every run one prompt, so every id reaches a prompt. The case
  /// stays because `RankDiagnostic` keeps its own, and `init(_:)` maps
  /// every case of it.
  case retrievalCut(considered: Int, kept: Int)

  /// Incremental re-embedding (plan.md §8) is still catching up: `pending`
  /// of `total` catalog items have no embedding yet.
  case embedCatchUp(pending: Int, total: Int)

  /// The embedder does not give its token limit, or cannot count tokens
  /// (`PooledEmbedding.tokenLimit()`, `tokenCounts(of:)`). Each text is then
  /// embedded as one part, and the end of a long text can be missing from its
  /// vector. A searcher reports this one time.
  ///
  /// A usual cause is a type that wraps an embedder and does not forward these
  /// two functions: their defaults give "not known", with no error.
  case embeddingTokenLimitUnknown

  /// The items take keys from their parents
  /// (`SearchableMetadata.keysFromParent`), and the searcher has no parent. A term
  /// such as `not:archived` then passes for each of these items. Give the parents
  /// to the initializer, or call `MetadataSearcher.update(parents:removing:)`
  /// before the first search. A searcher reports this one time, at a search.
  case parentMetadataMissing

  /// The stored catalog of a persistent searcher was not loaded, and its
  /// files were removed: its format is old, its embedding model is not the
  /// model of the searcher, or it is damaged. The searcher starts with an
  /// empty catalog, and the next update of the caller builds it again.
  case storedCatalogDropped(reason: StoredCatalogDropReason)

  /// A persistent searcher could not write its catalog to its folder. The
  /// files keep the last state that was written. The next save tries again.
  case catalogSaveFailed

  /// The default `onDiagnostic` conformer every tier falls back to: logs
  /// `diagnostic` rather than doing nothing, so degradation is never silent
  /// even when a caller supplies no callback of its own.
  ///
  /// Writes one `.notice` record through the swift-log logger of the
  /// registry (``RegistryTelemetry/loggerLabel``). Each call makes a new
  /// logger through ``RegistryTelemetry/makeLogger()``, so the record goes
  /// to the log backend that the host bootstrapped, also when the host
  /// bootstrapped it after the first call. The metadata of the record holds
  /// the case name and each associated value under its own
  /// ``RegistryTelemetry/MetadataKey``, so a backend can query a value
  /// without a parse of the message. The record holds ids and counts only,
  /// never content of an item or of a query.
  ///
  /// - Parameter diagnostic: the diagnostic to log.
  public static func log(_ diagnostic: MetadataDiagnostic) {
    let record = diagnostic.logRecord
    RegistryTelemetry.makeLogger().notice(record.message, metadata: record.metadata)
  }

  /// The log record that ``log(_:)`` writes for one diagnostic.
  private struct LogRecord {
    /// The name of the case that the record reports.
    let diagnosticCase: RegistryTelemetry.DiagnosticCase

    /// The message of the record. It holds ids and counts only.
    let message: Logger.Message

    /// The metadata values of the record other than the case name.
    let values: Logger.Metadata

    /// The metadata of the record: ``values``, and the case name under
    /// ``RegistryTelemetry/MetadataKey/diagnosticCase``.
    var metadata: Logger.Metadata {
      values.merging([
        RegistryTelemetry.MetadataKey.diagnosticCase: .string(diagnosticCase.rawValue)
      ]) { $1 }
    }
  }

  /// The log record that ``log(_:)`` writes for this diagnostic.
  private var logRecord: LogRecord {
    typealias Key = RegistryTelemetry.MetadataKey
    switch self {
    case .duplicateId(let id):
      return LogRecord(
        diagnosticCase: .duplicateId,
        message: "duplicate id \"\(id)\" in catalog; first occurrence kept, duplicate dropped.",
        values: [Key.catalogId: .string(id)],
      )
    case .embeddingUnavailable:
      return LogRecord(
        diagnosticCase: .embeddingUnavailable,
        message: """
          no embedder configured or catalog not yet embedded; \
          results are keyword-only (BM25 + trigram).
          """,
        values: [:],
      )
    case .unknownSelectedId(let id):
      return LogRecord(
        diagnosticCase: .unknownSelectedId,
        message: "selection model returned unknown id \"\(id)\"; ignored.",
        values: [Key.catalogId: .string(id)],
      )
    case .retrievalCut(let considered, let kept):
      return LogRecord(
        diagnosticCase: .retrievalCut,
        message: "retrieval cut candidates from \(considered) to \(kept) before selection.",
        values: [
          Key.retrievalConsidered: .stringConvertible(considered),
          Key.retrievalKept: .stringConvertible(kept),
        ],
      )
    case .embedCatchUp(let pending, let total):
      return LogRecord(
        diagnosticCase: .embedCatchUp,
        message: "embedding catch-up: \(pending)/\(total) item(s) pending.",
        values: [
          Key.embedPendingCount: .stringConvertible(pending),
          Key.catalogSize: .stringConvertible(total),
        ],
      )
    case .embeddingTokenLimitUnknown:
      return LogRecord(
        diagnosticCase: .embeddingTokenLimitUnknown,
        message: """
          the embedder does not give its token limit or cannot count tokens; \
          the end of a long text can be missing from its vector.
          """,
        values: [:],
      )
    case .parentMetadataMissing:
      return LogRecord(
        diagnosticCase: .parentMetadataMissing,
        message: "the items take metadata from their parents, and the searcher has no parent.",
        values: [:],
      )
    case .storedCatalogDropped(let reason):
      return LogRecord(
        diagnosticCase: .storedCatalogDropped,
        message: "stored catalog dropped (\(reason.rawValue)); the next update builds it again.",
        values: [Key.storeDropReason: .string(reason.rawValue)],
      )
    case .catalogSaveFailed:
      return LogRecord(
        diagnosticCase: .catalogSaveFailed,
        message: "the catalog could not be saved; the stored catalog keeps its last state.",
        values: [:],
      )
    }
  }
}

/// Why a persistent searcher dropped its stored catalog
/// (`MetadataDiagnostic.storedCatalogDropped(reason:)`).
public enum StoredCatalogDropReason: String, Sendable, Equatable, CaseIterable {
  /// The files have a format version other than the version of this
  /// package.
  case formatVersion

  /// The vectors were made by an embedding model other than the model of
  /// `CatalogPersistence.embeddingModelID`.
  case embeddingModel

  /// A file is damaged or cannot be decoded: a wrong checksum, a short file,
  /// or an item that does not decode.
  case damaged
}
