import Foundation

/// A tokenized, two-field search index over a catalog of `SearchableMetadata` items.
///
/// Built per plan.md §1, §4 and §5 "Scale". Each item's `id` and rendered
/// texts are precomputed one time, when the item is added or changed, into the
/// data the retrieval tier scores against: the BM25 statistics of the long
/// text and the trigrams of each short text, kept as sorted ids of two
/// interned vocabularies (`DocumentFeatures`, `Lexicon`);
/// the verbatim block; the metadata of the item; the digests of the three
/// rendered texts and of the metadata; and an embedding slot in a contiguous matrix (`EmbeddingMatrix`). Precomputing at
/// add time rather than per query is what makes repeated `search()` calls
/// cheap — tokenizing/trigramming happens one time for each item, not one
/// time for each query.
///
/// Each entry lives in a slot. A removed entry frees its slot, and a later
/// entry takes it, so a change of some items does not move the others.
/// `ids` gives the catalog order, which is also the tie-break order of the
/// retrieval tier.
///
/// `MetadataIndex` never interprets an item's text — it only tokenizes
/// and trigrams the opaque text the item renders, and hands back
/// `renderBlock()`'s output verbatim. The structure that a query can name is
/// the metadata that the item gives (`SearchMetadata`).
public struct MetadataIndex<Item: SearchableMetadata>: Sendable {
  /// One catalog entry's precomputed search data.
  struct Entry: Sendable {
    /// The catalog item itself.
    let item: Item

    /// `item.renderBlock()`, captured once at build time.
    ///
    /// The value every `Match.block` traces back to verbatim, never
    /// re-derived (plan.md §1 "Verbatim by construction, not by
    /// prompt").
    let block: String

    /// `item.searchMetadata`, captured once at build time.
    let metadata: SearchMetadata

    /// SHA-256 digests of this entry's three rendered texts and its metadata.
    ///
    /// `digests.embeddedText` is the key that a stored embedding is reused
    /// by, and the whole value is what `hasIdenticalContent(to:)` and the
    /// hash guard of an update compare (plan.md §8). See
    /// `RenderedTextDigests`.
    let digests: RenderedTextDigests

    /// The BM25 and trigram statistics of this entry, as interned ids.
    let features: DocumentFeatures

    /// The hashes of the id, for the matched keys of a hit
    /// (`ShortTextMatch.mayFind(_:)`). Made one time when the entry is made.
    let idHashes: ShortTextHashes

    /// Whether the entry has a text to embed. An entry with only short metadata
    /// has none, and never waits for an embed.
    var hasTextToEmbed: Bool { digests.embeddedText != RenderedTextDigests.emptyText }
  }

  /// The indexed ids, in catalog order, with duplicates already resolved per the first-wins policy.
  ///
  /// Exactly the set of ids `item(forID:)`/`block(forID:)`/etc. can
  /// resolve.
  public private(set) var ids: [String] = []

  /// The slot of each id of `ids`, at the same position.
  private(set) var slotOrder: [Int] = []

  /// The slot of each id.
  private(set) var slotByID: [String: Int] = [:]

  /// The entries, by slot. A free slot holds `nil`.
  private(set) var entries: [Entry?] = []

  /// The free slots, which the next new entries take.
  private var freeSlots: [Int] = []

  /// The slots of the entries whose own metadata has the key of the Trash
  /// (`SearchMetadata.Key.trashed`) as a value or as the noun or the role of a
  /// reference. Only these entries can fail the default `not:trashed`, so a
  /// search tests only them (`SearchPlan.positions(in:visible:)`, card
  /// 01M9FZAGF4NW01C7KKCQ9MPT0D). It changes with each stored or removed entry.
  private(set) var slotsWithTrashKey: Set<Int> = []

  /// The interned vocabularies and the BM25 counters of the live entries.
  var lexicon = Lexicon()

  /// The stored embeddings of the parts of each entry, by slot.
  private(set) var vectors = PartEmbeddings()

  /// The vectors of a changed entry that waits for its embed, by slot and by
  /// the digest of the text of the part. The next embed uses the vector of
  /// each part that did not change.
  private(set) var reusableVectors: [Int: [Data: [Float]]] = [:]

  /// The count of entries that have a text to embed.
  private(set) var countOfTextsToEmbed = 0

  /// The number of entries in this index after duplicate ids are dropped.
  public var count: Int {
    ids.count
  }

  /// Makes an empty index.
  init() {}

  /// Builds an in-memory index from `items`.
  ///
  /// Tokenizes and trigrams each item's `id` and rendered indexed text
  /// exactly once. **Duplicate-id policy**: when two items share an `id`, the
  /// first one (in `items` order) wins; every later duplicate is dropped
  /// and reported via `onDiagnostic(.duplicateId(id:))` — never a crash,
  /// never silent (plan.md §4 "`id` is the join key").
  ///
  /// - Parameters:
  ///   - items: the catalog's items, in the order duplicate resolution
  ///     should prefer (first occurrence wins).
  ///   - onDiagnostic: called for every diagnostic emitted while building
  ///     this index (currently only `.duplicateId`). Defaults to logging
  ///     via `MetadataDiagnostic.log(_:)`.
  public init(
    items: [Item],
    onDiagnostic: @Sendable (MetadataDiagnostic) -> Void = { MetadataDiagnostic.log($0) },
  ) {
    replaceAll(with: items, onDiagnostic: onDiagnostic)
  }

  // MARK: - Lookup

  /// The entry stored under `id`, or `nil` if `id` isn't indexed.
  ///
  /// - Parameter id: the id to look up.
  /// - Returns: the entry, or `nil`.
  func entry(forID id: String) -> Entry? {
    slotByID[id].flatMap { entries[$0] }
  }

  /// The catalog item stored under `id`.
  ///
  /// Returns `nil` if `id` isn't indexed (never indexed, or dropped as a
  /// duplicate).
  ///
  /// - Parameter forID: the id to look up.
  /// - Returns: the catalog item, or `nil` if `id` isn't indexed.
  public func item(forID id: String) -> Item? {
    entry(forID: id)?.item
  }

  /// The rendered block stored under `id`, verbatim from its build-time render.
  ///
  /// Returns `nil` if `id` isn't indexed.
  ///
  /// - Parameter forID: the id to look up.
  /// - Returns: the rendered block, or `nil` if `id` isn't indexed.
  public func block(forID id: String) -> String? {
    entry(forID: id)?.block
  }

  /// The metadata stored under `id`, as the item gave it at build time.
  ///
  /// Returns `nil` if `id` isn't indexed.
  ///
  /// - Parameter forID: the id to look up.
  /// - Returns: the metadata, or `nil` if `id` isn't indexed.
  public func metadata(forID id: String) -> SearchMetadata? {
    entry(forID: id)?.metadata
  }

  /// The embedding stored for `id`, or `nil` if `id` isn't indexed or not yet embedded.
  ///
  /// `nil` until `MetadataIndex.build(items:embedder:previous:
  /// onDiagnostic:)`, or a `MetadataSearcher` catch-up merging an embedded
  /// batch, fills this storage slot.
  ///
  /// An entry whose embedded text is longer than the limit of the embedder
  /// has one vector for each part of the text. This method then gives the
  /// vector of the first part.
  ///
  /// - Parameter forID: the id to look up.
  /// - Returns: the stored embedding, or `nil` if `id` isn't indexed or
  ///   not yet embedded.
  public func embedding(forID id: String) -> [Float]? {
    parts(forID: id).first?.vector
  }

  /// The embedded parts of `id`, in the order of its text, or no parts.
  ///
  /// - Parameter id: the id to look up.
  /// - Returns: the parts.
  func parts(forID id: String) -> [EmbeddedPart] {
    slotByID[id].map { vectors.parts(slot: $0) } ?? []
  }

  /// Whether at least one entry carries an embedding.
  var hasEmbeddings: Bool {
    vectors.count > 0
  }

  // MARK: - Sharing

  /// This index with no vectors.
  func withoutVectors() -> MetadataIndex {
    var copy = self
    copy.vectors = PartEmbeddings()
    copy.reusableVectors = [:]
    return copy
  }

  /// This index with other items of the same content.
  ///
  /// Two items with the same rendered texts can be different values, so a
  /// searcher that uses the index of another one keeps its own items.
  ///
  /// - Parameter items: the items, in the order of `ids`.
  /// - Returns: the index with `items`.
  func replacingItems(with items: [Item]) -> MetadataIndex {
    var copy = self
    for (slot, item) in zip(slotOrder, items) {
      guard let entry = entries[slot] else { continue }
      copy.entries[slot] = Entry(
        item: item, block: entry.block, metadata: entry.metadata, digests: entry.digests,
        features: entry.features, idHashes: entry.idHashes)
    }
    return copy
  }

  /// Takes the vectors of another index with the same content.
  ///
  /// With the same slots, which is usual, the two indexes share the memory of
  /// the vectors.
  ///
  /// - Parameters:
  ///   - other: the vectors, one or more for each entry.
  ///   - index: the index whose slots `other` uses.
  mutating func takeVectors(_ other: PartEmbeddings, of index: MetadataIndex) {
    vectors = other.moved(from: index.slotOrder, to: slotOrder)
    reusableVectors = [:]
  }

  /// The vectors of this index, in the slots of another index with the same
  /// content.
  ///
  /// - Parameter index: the other index.
  /// - Returns: the vectors.
  func vectors(inSlotsOf index: MetadataIndex) -> PartEmbeddings {
    vectors.moved(from: slotOrder, to: index.slotOrder)
  }

  // MARK: - Slots

  /// Stores `entry` under its id: in the same slot when the id is indexed,
  /// else in a free slot at the end of the catalog order.
  ///
  /// The parts of a replaced entry stay when the embedded text did not
  /// change. Otherwise the entry has no parts until its next embed, which can
  /// use the vectors of the parts that did not change. The lexicon counters
  /// follow.
  ///
  /// - Parameters:
  ///   - entry: the entry to store.
  ///   - parts: the embedded parts for a new entry, or no parts. A replaced
  ///     entry ignores them.
  mutating func store(_ entry: Entry, parts: [EmbeddedPart] = []) {
    let id = entry.item.id
    if let slot = slotByID[id], let old = entries[slot] {
      lexicon.uncount(old.features)
      lexicon.count(entry.features)
      if old.hasTextToEmbed { countOfTextsToEmbed -= 1 }
      if entry.hasTextToEmbed { countOfTextsToEmbed += 1 }
      entries[slot] = entry
      noteTrashKey(of: entry, slot: slot)
      if old.digests.embeddedText != entry.digests.embeddedText {
        keepVectorsForReuse(slot: slot)
        vectors.set([], slot: slot)
      }
      return
    }
    let slot: Int
    if let free = freeSlots.popLast() {
      slot = free
      entries[slot] = entry
    } else {
      slot = entries.count
      entries.append(entry)
    }
    slotByID[id] = slot
    ids.append(id)
    slotOrder.append(slot)
    noteTrashKey(of: entry, slot: slot)
    lexicon.count(entry.features)
    if entry.hasTextToEmbed { countOfTextsToEmbed += 1 }
    vectors.set(parts, slot: slot)
  }

  /// Puts the slot of `entry` in `slotsWithTrashKey` when its metadata has the
  /// key of the Trash, and takes it out when not.
  ///
  /// - Parameters:
  ///   - entry: the entry of the slot.
  ///   - slot: the slot.
  private mutating func noteTrashKey(of entry: Entry, slot: Int) {
    if entry.metadata.hasKey(SearchMetadata.Key.trashed) {
      slotsWithTrashKey.insert(slot)
    } else {
      slotsWithTrashKey.remove(slot)
    }
  }

  /// Keeps the vectors of a slot for the next embed of its entry.
  ///
  /// A text with one part has nothing to keep: a change of the text is a
  /// change of the part.
  private mutating func keepVectorsForReuse(slot: Int) {
    let parts = vectors.parts(slot: slot)
    guard parts.count > 1 else { return }
    reusableVectors[slot] = Dictionary(
      parts.map { ($0.digest, $0.vector) }, uniquingKeysWith: { first, _ in first })
  }

  /// Removes the entries of `removed` and frees their slots.
  ///
  /// An id that isn't indexed is ignored.
  ///
  /// - Parameter removed: the ids to remove.
  /// - Returns: the ids that were indexed and are now removed, in catalog
  ///   order.
  @discardableResult
  mutating func remove(_ removed: Set<String>) -> [String] {
    guard !removed.isEmpty else { return [] }
    var removedInOrder: [String] = []
    var keptIDs: [String] = []
    var keptSlots: [Int] = []
    keptIDs.reserveCapacity(ids.count)
    keptSlots.reserveCapacity(ids.count)
    for (id, slot) in zip(ids, slotOrder) {
      guard removed.contains(id) else {
        keptIDs.append(id)
        keptSlots.append(slot)
        continue
      }
      removedInOrder.append(id)
      if let old = entries[slot] {
        lexicon.uncount(old.features)
        if old.hasTextToEmbed { countOfTextsToEmbed -= 1 }
      }
      entries[slot] = nil
      slotsWithTrashKey.remove(slot)
      vectors.set([], slot: slot)
      reusableVectors[slot] = nil
      slotByID[id] = nil
      freeSlots.append(slot)
    }
    guard !removedInOrder.isEmpty else { return [] }
    ids = keptIDs
    slotOrder = keptSlots
    return removedInOrder
  }

  /// Puts the indexed ids in the order of `order`.
  ///
  /// - Parameter order: each indexed id one time, in the new order.
  mutating func reorder(_ order: [String]) {
    precondition(order.count == ids.count, "MetadataIndex.reorder: the order must name each id")
    ids = order
    slotOrder = order.map { id in
      guard let slot = slotByID[id] else {
        preconditionFailure("MetadataIndex.reorder: the order names an id that isn't indexed")
      }
      return slot
    }
  }

  /// Stores `parts` for `id` when its entry still has the embedded text
  /// with the digest `embeddedTextDigest`.
  ///
  /// - Parameters:
  ///   - parts: the parts to store, in the order of the text.
  ///   - id: the id of the entry.
  ///   - embeddedTextDigest: the digest of the whole text that `parts` were
  ///     embedded from.
  /// - Returns: whether the parts were stored.
  @discardableResult
  mutating func setParts(_ parts: [EmbeddedPart], forID id: String, embeddedTextDigest: Data)
    -> Bool
  {
    guard let slot = slotByID[id], let entry = entries[slot],
      entry.digests.embeddedText == embeddedTextDigest
    else { return false }
    vectors.set(parts, slot: slot)
    reusableVectors[slot] = nil
    return true
  }
}
