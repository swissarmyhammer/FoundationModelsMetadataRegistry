import FoundationModelsExtras
import Synchronization

/// The content that the live searchers of one catalog share, and the embeds of
/// this content.
///
/// Each searcher with the same content holds the same `LiveCatalog`, and the
/// process holds it only with a weak reference (`LiveCatalogs`). Thus it lives
/// as long as a searcher uses it. It is not a store: when the last searcher
/// goes away, or changes its content, the tokens and the vectors go away too.
///
/// The content never changes. A searcher that changes its catalog leaves this
/// value and looks for another one, so an update of one searcher does not
/// change the catalog of another one.
final class LiveCatalog<Item: SearchableMetadata>: Sendable {
  /// Where the embed of this content with one embedder stands.
  private enum Embed {
    /// One searcher embeds. The others wait for `EmbedFlight`.
    case running(EmbedFlight)

    /// Each entry has its vectors. The slots are those of `index`.
    case done(PartEmbeddings)
  }

  /// What a searcher with pending entries does next.
  enum Turn {
    /// This searcher embeds, and ends its lead with `EmbedLead.end(with:)`.
    case embed(EmbedLead<Item>)

    /// Another searcher embeds. Wait, and ask again.
    case wait(EmbedFlight)

    /// Take these vectors. The slots are those of `index`.
    case take(PartEmbeddings)
  }

  /// The content, with no vectors.
  let index: MetadataIndex<Item>

  /// The embeds, by the identity of the embedder.
  private let embeds = Mutex<[EmbeddingIdentity: Embed]>([:])

  /// Makes the shared form of a content.
  ///
  /// - Parameter index: an index with the content.
  init(_ index: MetadataIndex<Item>) {
    self.index = index.withoutVectors()
  }

  /// Gives a searcher its turn. The first searcher that asks is the one that
  /// embeds.
  ///
  /// - Parameter identity: the identity of the embedder of the searcher.
  /// - Returns: what the searcher does next.
  func turn(for identity: EmbeddingIdentity) -> Turn {
    embeds.withLock { embeds in
      switch embeds[identity] {
      case .running(let flight): return .wait(flight)
      case .done(let vectors): return .take(vectors)
      case nil:
        let flight = EmbedFlight()
        embeds[identity] = .running(flight)
        return .embed(EmbedLead(catalog: self, identity: identity, flight: flight))
      }
    }
  }

  /// Records the end of an embed.
  ///
  /// - Parameters:
  ///   - identity: the identity of the embedder.
  ///   - vectors: the vectors of each entry, or `nil` when the embed is not
  ///     complete. The next searcher that asks then embeds.
  fileprivate func end(_ identity: EmbeddingIdentity, with vectors: PartEmbeddings?) {
    embeds.withLock { $0[identity] = vectors.map { .done($0) } }
  }
}

/// The right and the duty of one searcher to embed a shared content.
struct EmbedLead<Item: SearchableMetadata>: Sendable {
  /// The content. The reference is weak, so that a change of the catalog during
  /// the embed does not copy the index.
  private(set) weak var catalog: LiveCatalog<Item>?

  /// The identity of the embedder.
  let identity: EmbeddingIdentity

  /// What the other searchers wait for.
  let flight: EmbedFlight

  /// Ends the lead, and lets the other searchers continue.
  ///
  /// - Parameter vectors: the vectors of each entry, or `nil` when the embed
  ///   failed, or when the searcher changed its content or went away.
  func end(with vectors: PartEmbeddings?) {
    catalog?.end(identity, with: vectors)
    flight.end()
  }
}

/// One embed in flight, which any count of searchers can wait for.
final class EmbedFlight: Sendable {
  /// The searchers that wait, or the end.
  private enum State {
    case running([CheckedContinuation<Void, Never>])
    case ended
  }

  /// The state of the embed.
  private let state = Mutex(State.running([]))

  /// Returns when the embed ended.
  func wait() async {
    await withCheckedContinuation { continuation in
      let hasEnded = state.withLock { state in
        guard case .running(let waiting) = state else { return true }
        state = .running(waiting + [continuation])
        return false
      }
      if hasEnded { continuation.resume() }
    }
  }

  /// Ends the embed, and lets each waiting searcher continue.
  func end() {
    let waiting = state.withLock { state in
      defer { state = .ended }
      guard case .running(let waiting) = state else { return [CheckedContinuation<Void, Never>]() }
      return waiting
    }
    for continuation in waiting { continuation.resume() }
  }
}

/// The shared contents of the live searchers of this process.
///
/// The references are weak, so there is no capacity and nothing to remove.
enum LiveCatalogs {
  /// A weak reference to a `LiveCatalog` of any item type.
  private struct Reference: Sendable {
    weak var catalog: (any AnyObject & Sendable)?
  }

  /// The references, by the item type.
  private static let references = Mutex<[ObjectIdentifier: [Reference]]>([:])

  /// Gives the shared content that is equal to the content of `index`, and adds
  /// it when no searcher has it.
  ///
  /// - Parameter index: the index of a searcher.
  /// - Returns: the shared content, or `nil` for an empty index.
  static func join<Item>(_ index: MetadataIndex<Item>) -> LiveCatalog<Item>? {
    guard index.count > 0 else { return nil }
    return references.withLock { references in
      let key = ObjectIdentifier(Item.self)
      var live = references[key, default: []].filter { $0.catalog != nil }
      defer { references[key] = live }
      for case let catalog as LiveCatalog<Item> in live.lazy.compactMap(\.catalog)
      where catalog.index.hasIdenticalContent(to: index) {
        return catalog
      }
      let catalog = LiveCatalog(index)
      live.append(Reference(catalog: catalog))
      return catalog
    }
  }

  /// Finds the index of a live searcher with the content of rendered items.
  ///
  /// The match is exact: the same ids in the same order, and the same SHA-256
  /// digests of the three texts and the metadata of each item.
  ///
  /// - Parameter rendered: the items, each id one time.
  /// - Returns: the index with no vectors, or `nil`.
  static func index<Item>(with rendered: [MetadataIndex<Item>.RenderedItem]) -> MetadataIndex<
    Item
  >? {
    let live = references.withLock { $0[ObjectIdentifier(Item.self)] ?? [] }
    for case let catalog as LiveCatalog<Item> in live.lazy.compactMap(\.catalog)
    where catalog.index.count == rendered.count {
      let hasContent = zip(catalog.index.ids, rendered).allSatisfy { id, item in
        id == item.item.id && catalog.index.entry(forID: id)?.digests == item.digests
      }
      if hasContent { return catalog.index }
    }
    return nil
  }
}
