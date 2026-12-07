import Foundation
import FoundationModelsExtras
import Tracing

/// Index-build/update-time embedding support for `MetadataIndex`: hash-keyed
/// incremental re-embedding (plan.md §8), the redundant-update guard, and
/// the batch-merge helpers `MetadataSearcher`'s catch-up paths call through.
extension MetadataIndex {
  /// The ids, the embedded texts and the embedded-text digests of the
  /// entries that wait for an embed, positionally aligned.
  struct PendingEmbeddings: Sendable {
    /// The ids, in catalog order.
    var ids: [String] = []

    /// The embedded text of each id.
    var texts: [String] = []

    /// The digest of each embedded text.
    var digests: [Data] = []

    /// The vectors that each id can use again, by the digest of the text of a
    /// part.
    var reusable: [[Data: [Float]]] = []
  }

  /// The vectors of one embed batch, and the embedded-text digest of each id
  /// at the time of the embed.
  ///
  /// `embedPendingEntries(with:source:limit:onDiagnostic:)` makes it. The
  /// caller merges it with `merge(_:)` or `merged(into:)`, into the index that
  /// it has after the embed. The batch keeps no copy of the index that it was
  /// embedded from: the digests are all that the merge checks.
  struct EmbeddedBatch: Sendable {
    /// The ids of the embedded entries, positionally aligned with `parts`.
    let ids: [String]

    /// The embedded parts of each id in `ids`, in the order of its text.
    let parts: [[EmbeddedPart]]

    /// The digest of the embedded text of each id, when the batch was
    /// embedded. The merge target must still have these digests.
    let embeddedTextDigests: [Data]

    /// Whether the embedder gave a token limit and a token count for each
    /// text. When not, each text is one part, and the caller reports
    /// `.embeddingTokenLimitUnknown`.
    let knowsTokenLimit: Bool

    /// Returns a copy of `index` with the vectors of this batch merged in.
    ///
    /// A vector lands only where the entry of `index` still has the
    /// embedded text that the vector was made from (see `merge(_:)`).
    ///
    /// - Parameter index: the index to merge into.
    /// - Returns: a copy of `index` with the vectors applied wherever the
    ///   hash check passed.
    func merged(into index: MetadataIndex<Item>) -> MetadataIndex<Item> {
      var merged = index
      merged.merge(self)
      return merged
    }
  }

  /// Merges the vectors of `batch` into this index.
  ///
  /// Each vector applies only where this index's *current* entry for that id
  /// still has the embedded-text digest that the batch recorded. Everything
  /// else is unchanged.
  ///
  /// The digest check is what makes that safe for the same id changing
  /// *twice* across overlapping updates, not just an id being removed: if
  /// a slower embed A (of id `"x"`'s old text) resolves after a faster,
  /// later embed B has already merged `"x"`'s *new* text, this index's entry
  /// for `"x"` carries B's digest, which no longer matches A's — so A's stale
  /// vector is skipped instead of silently overwriting B's correct, newer
  /// one. An id no longer present at all is likewise skipped, never
  /// resurrected.
  ///
  /// - Parameter batch: the batch to merge.
  /// - Returns: the ids whose vectors were stored.
  @discardableResult
  mutating func merge(_ batch: EmbeddedBatch) -> [String] {
    var stored: [String] = []
    for (id, (parts, digest)) in zip(batch.ids, zip(batch.parts, batch.embeddedTextDigests))
    where setParts(parts, forID: id, embeddedTextDigest: digest) {
      stored.append(id)
    }
    return stored
  }

  /// Builds an in-memory index from `items` with optional async embedding.
  ///
  /// Indexes `items` the same way `init(items:onDiagnostic:)` does
  /// (tokenizing, trigramming — always synchronous), then embeds each
  /// item's rendered embedded text through `embedder` (plan.md §5, §8) —
  /// embedding is the one part of index-build that's async, because
  /// it's the one part that may call out to a model.
  ///
  /// **Hash-keyed incremental re-embedding**: an item whose `id` and
  /// embedded-text digest both match `previous`'s, *and* whose `previous`
  /// entry actually carries an embedding, reuses that stored embedding
  /// rather than re-embedding unchanged text. A hash match against a
  /// missing previous embedding is **not** reused — the item is queued for
  /// embedding again here, exactly like a brand-new item (plan.md §8
  /// "embed catch-up"). `embedder.embed(texts:)` is called with exactly the
  /// new-or-changed-or-never-embedded texts, batched into a single call,
  /// never once per item.
  ///
  /// - Parameters:
  ///   - items: same as `init(items:onDiagnostic:)`.
  ///   - embedder: the embedder to embed new-or-changed texts with. `nil`
  ///     leaves every embedding `nil` (identical to `init(items:
  ///     onDiagnostic:)`).
  ///   - previous: the prior build of this index, if any, to reuse
  ///     embeddings from for unchanged `(id, embedded-text-hash)` pairs.
  ///     Defaults to `nil`.
  ///   - onDiagnostic: forwarded for duplicate-id reporting.
  /// - Returns: the built index, with embeddings populated wherever
  ///   `embedder` was configured and ran successfully. If
  ///   `embedder.embed(texts:)` throws, every item that would have been
  ///   (re-)embedded is left with no embedding — graceful degradation.
  public static func build(
    items: [Item],
    embedder: (any PooledEmbedding)?,
    previous: MetadataIndex<Item>? = nil,
    onDiagnostic: @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) async -> MetadataIndex<Item> {
    var index = previous ?? MetadataIndex()
    index.replaceAll(with: items, onDiagnostic: onDiagnostic)
    // An index build reports no `.embedCatchUp`: the embed is part of the
    // build, not a catch-up of an index that exists already.
    guard let embedder,
      let batch = await index.embedPendingEntries(with: embedder, source: .build)
    else { return index }
    if !batch.knowsTokenLimit { onDiagnostic(.embeddingTokenLimitUnknown) }
    index.merge(batch)
    return index
  }

  /// The entries with no embedding yet, in catalog order, at most `limit`.
  ///
  /// This is the batch an embed catch-up hands the embedder (plan.md §8).
  /// The embedded text of each entry is rendered again from its item and its
  /// block, so the index does not keep a third copy of each text.
  ///
  /// - Parameter limit: the maximum count of entries. Defaults to all.
  /// - Returns: the pending ids, their embedded texts and their digests, or
  ///   empty arrays when every entry already carries an embedding.
  func pendingEmbeddings(limit: Int = .max) -> PendingEmbeddings {
    var pending = PendingEmbeddings()
    for (id, slot) in zip(ids, slotOrder) {
      guard pending.ids.count < limit else { break }
      guard !vectors.hasParts(slot: slot), let entry = entries[slot], entry.hasTextToEmbed
      else { continue }
      pending.ids.append(id)
      pending.texts.append(entry.item.textToEmbed(from: entry.block))
      pending.digests.append(entry.digests.embeddedText)
      pending.reusable.append(reusableVectors[slot] ?? [:])
    }
    return pending
  }

  /// The count of entries that have a text to embed and no embedding yet.
  var pendingEmbeddingCount: Int {
    countOfTextsToEmbed - vectors.count
  }

  /// Whether `self` and `other` index identical content (same ids, same order, same rendered-text digests).
  ///
  /// Embeddings are deliberately not part of this comparison.
  ///
  /// - Parameter other: the index to compare against.
  /// - Returns: whether both indexes are content-identical.
  func hasIdenticalContent(to other: MetadataIndex<Item>) -> Bool {
    guard ids == other.ids else { return false }
    return ids.allSatisfy { entry(forID: $0)?.digests == other.entry(forID: $0)?.digests }
  }
}

/// The one embed step that every catalog embed of this package goes through.
extension MetadataIndex {
  /// Embeds at most `limit` entries of this index that have no embedding, in one batch.
  ///
  /// Every catalog embed calls through this function: index build, the
  /// reload embed loop of `MetadataSearcher`,
  /// and `SharedCatalogEmbedding`. The caller merges the result with
  /// `merge(_:)` or `EmbeddedBatch.merged(into:)`.
  ///
  /// A text that is longer than the token limit of the embedder is cut into
  /// parts (`EmbeddedTextSplitter`), and each part gets a vector. A part that
  /// the entry had before its change keeps its vector. An embedder that does
  /// not know its limit, or cannot count tokens, gets each text as one part.
  ///
  /// A no-op, with no diagnostic, no span and no embedder call, when no
  /// entry is pending. Otherwise reports `.embedCatchUp(pending:total:)` one
  /// time before the embedder call, with the count of all pending entries.
  /// A failed embed is graceful degradation, not an error that the caller
  /// must handle: the caller keeps the embeddings it had.
  ///
  /// The embedder call runs in one `RegistryTelemetry.SpanName.catalogEmbed`
  /// span, which records the count of entries of the batch, the catalog
  /// size, `source` and the outcome. An embedder can wait for a long time,
  /// so the span opens through `RegistryTelemetry.withTracedSpan(_:attributes:_:)`
  /// (rule 8, hang detection). A failed embed also marks the span as failed.
  ///
  /// - Parameters:
  ///   - embedder: the embedder to embed the pending entries with.
  ///   - source: the path that started this embed, for the span.
  ///   - limit: the maximum count of entries in the batch. Defaults to all.
  ///   - onDiagnostic: called with `.embedCatchUp(pending:total:)` before
  ///     the embedder call. Defaults to reporting nothing.
  /// - Returns: the embedded batch, or `nil` when no entry is pending, when
  ///   the embedder throws, or when it returns a vector count other than the
  ///   count of the texts that it got.
  func embedPendingEntries(
    with embedder: any PooledEmbedding,
    source: RegistryTelemetry.EmbedSource,
    limit: Int = .max,
    onDiagnostic: @Sendable (MetadataDiagnostic) -> Void = { _ in },
  ) async -> EmbeddedBatch? {
    let pendingCount = pendingEmbeddingCount
    guard pendingCount > 0 else { return nil }
    let pending = pendingEmbeddings(limit: limit)
    onDiagnostic(.embedCatchUp(pending: pendingCount, total: count))
    let attributes: SpanAttributes = [
      RegistryTelemetry.AttributeKey.embedPendingCount: pending.ids.count.toSpanAttribute(),
      RegistryTelemetry.AttributeKey.catalogSize: count.toSpanAttribute(),
      RegistryTelemetry.AttributeKey.embedSource: .string(source.rawValue),
    ]
    do {
      let (parts, knowsTokenLimit) = try await RegistryTelemetry.withTracedSpan(
        RegistryTelemetry.SpanName.catalogEmbed,
        attributes: attributes,
      ) { span in
        try await Self.recordingOutcome(in: span) {
          try await Self.embeddedParts(of: pending, with: embedder)
        }
      }
      return EmbeddedBatch(
        ids: pending.ids, parts: parts, embeddedTextDigests: pending.digests,
        knowsTokenLimit: knowsTokenLimit)
    } catch {
      // Graceful degradation: the span recorded the failure, and the
      // caller keeps the embeddings it had.
      return nil
    }
  }

  /// Runs the embed work and records its outcome on `span`.
  ///
  /// - Parameters:
  ///   - span: the embed span, which gets `RegistryTelemetry.AttributeKey.embedOutcome`.
  ///   - work: the embed work.
  /// - Returns: the result of `work`.
  /// - Throws: the error of `work`.
  private static func recordingOutcome<Value>(
    in span: any Span, _ work: () async throws -> Value,
  ) async throws -> Value {
    let outcomeKey = RegistryTelemetry.AttributeKey.embedOutcome
    do {
      let value = try await work()
      span.attributes[outcomeKey] = RegistryTelemetry.EmbedOutcome.embedded.rawValue
      return value
    } catch {
      span.attributes[outcomeKey] = RegistryTelemetry.EmbedOutcome.failed.rawValue
      throw error
    }
  }

  /// Cuts the pending texts into parts, and embeds each part that has no
  /// vector to use again, in one embedder call.
  ///
  /// - Parameters:
  ///   - pending: the pending entries.
  ///   - embedder: the embedder.
  /// - Returns: the parts of each pending entry, in the order of `pending`, and
  ///   whether the embedder knows its token limit.
  /// - Throws: the error of the embedder, `EmbedTokenCountMismatch`, or
  ///   `EmbedVectorCountMismatch` when it gave a count of vectors other than the
  ///   count of texts.
  private static func embeddedParts(
    of pending: PendingEmbeddings, with embedder: any PooledEmbedding,
  ) async throws -> (parts: [[EmbeddedPart]], knowsTokenLimit: Bool) {
    let knownRanges = try await partRanges(of: pending.texts, with: embedder)
    let knowsTokenLimit = knownRanges != nil
    let ranges = knownRanges ?? pending.texts.map { [$0.startIndex..<$0.endIndex] }
    var parts: [[EmbeddedPart]] = []
    var newTexts: [String] = []
    // The place of each new text in `parts`.
    var places: [(entry: Int, part: Int)] = []
    for (entry, text) in pending.texts.enumerated() {
      var entryParts: [EmbeddedPart] = []
      for range in ranges[entry] {
        let isWhole = range == text.startIndex..<text.endIndex
        let partText = isWhole ? text : String(text[range])
        let digest =
          isWhole ? pending.digests[entry] : RenderedTextDigests.digest(of: partText)
        let vector = pending.reusable[entry][digest]
        if vector == nil {
          places.append((entry, entryParts.count))
          newTexts.append(partText)
        }
        let start = text.utf8.distance(from: text.startIndex, to: range.lowerBound)
        entryParts.append(
          EmbeddedPart(
            digest: digest, range: start..<(start + partText.utf8.count), vector: vector ?? []))
      }
      parts.append(entryParts)
    }
    guard !newTexts.isEmpty else { return (parts, knowsTokenLimit) }
    let vectors = try await embedder.embed(texts: newTexts)
    guard vectors.count == newTexts.count else { throw EmbedVectorCountMismatch() }
    for (place, vector) in zip(places, vectors) {
      parts[place.entry][place.part].vector = vector
    }
    return (parts, knowsTokenLimit)
  }

  /// Cuts a query into parts as `embeddedParts(of:with:)` cuts the text of an
  /// entry, and embeds them in one embedder call.
  ///
  /// - Parameters:
  ///   - query: the query.
  ///   - embedder: the embedder.
  /// - Returns: the vector of each part, and whether the embedder knows its token
  ///   limit.
  /// - Throws: what `embeddedParts(of:with:)` throws.
  static func embeddedParts(
    ofQuery query: String, with embedder: any PooledEmbedding,
  ) async throws -> (vectors: [[Float]], knowsTokenLimit: Bool) {
    let ranges = try await partRanges(of: [query], with: embedder)?.first
    let texts = ranges?.map { String(query[$0]) } ?? [query]
    let vectors = try await embedder.embed(texts: texts)
    guard vectors.count == texts.count else { throw EmbedVectorCountMismatch() }
    return (vectors, ranges != nil)
  }

  /// The ranges of the parts of each text, from the token limit of the
  /// embedder.
  ///
  /// - Parameters:
  ///   - texts: the texts.
  ///   - embedder: the embedder.
  /// - Returns: the ranges of each text, one range for a text that is in the
  ///   limit, or `nil` when the embedder does not know its limit or cannot
  ///   count tokens.
  /// - Throws: the error of the embedder, or `EmbedTokenCountMismatch` when it
  ///   gave some counts, but not one for each text.
  private static func partRanges(
    of texts: [String], with embedder: any PooledEmbedding,
  ) async throws -> [[Range<String.Index>]]? {
    guard let limit = try await embedder.tokenLimit() else { return nil }
    let counts = try await embedder.tokenCounts(of: texts)
    // An empty array says that the embedder cannot count.
    guard !counts.isEmpty else { return nil }
    guard counts.count == texts.count else { throw EmbedTokenCountMismatch() }
    var ranges = texts.map { [$0.startIndex..<$0.endIndex] }
    let splitter = EmbeddedTextSplitter(limit: limit) { text in
      guard let count = try await embedder.tokenCounts(of: [text]).first else {
        throw EmbedTokenCountMismatch()
      }
      return count
    }
    for (position, count) in counts.enumerated() where count > limit {
      ranges[position] = try await splitter.parts(of: texts[position])
    }
    return ranges
  }
}

/// Thrown inside an embed when an embedder that can count tokens does not
/// give one count for each text. The embed span records it as the failure of the
/// embed.
struct EmbedTokenCountMismatch: Error {}

/// Thrown inside an embed when the embedder gives a count of vectors
/// other than the count of texts that it got. The embed span records it as
/// the failure of the embed.
struct EmbedVectorCountMismatch: Error {}
