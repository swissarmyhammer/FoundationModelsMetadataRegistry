import Foundation
import FoundationModelsExtras
import Testing

@testable import FoundationModelsMetadataRegistry

/// Live searchers with the same content share the tokens, and with the same
/// embedder also the embed.
@Suite struct LiveCatalogTests {
  /// An item with a value that no rendered text shows.
  struct OwnedItem: SearchableMetadata {
    let id: String
    let block: String
    var owner = ""

    func renderBlock() -> String { block }
  }

  /// An embedder with an identity over a fake or a gated one.
  struct IdentifiedEmbedder: WholeTextEmbedding {
    let base: any PooledEmbedding
    let embeddingIdentity: EmbeddingIdentity?

    func embed(texts: [String]) async throws -> [[Float]] { try await base.embed(texts: texts) }
  }

  struct EmbedFailure: Error {}

  /// Items with new ids, so that no other test has the same content.
  static func items(_ count: Int = 3) -> [OwnedItem] {
    (0..<count).map { OwnedItem(id: UUID().uuidString, block: "text of item \($0)") }
  }

  static func identity() -> EmbeddingIdentity { EmbeddingIdentity(UUID()) }

  static func searcher(_ items: [OwnedItem], _ embedder: (any PooledEmbedding)? = nil)
    -> MetadataSearcher<OwnedItem>
  {
    MetadataSearcher(items: items, mode: .retrieval, embedder: embedder, onDiagnostic: { _ in })
  }

  // MARK: - The tokens

  /// The first searcher has free slots. A new build starts at slot 0, so the
  /// slots show that the second searcher took the index of the first one.
  @Test func aSecondSearcherUsesTheTokensOfTheFirstOne() async {
    let items = Self.items()
    let first = Self.searcher(items)
    await first.update(items: Array(items.dropFirst()))

    let second = Self.searcher(Array(items.dropFirst()))

    #expect(await second.index.slotOrder == [1, 2])
    #expect(await second.live === first.live)
  }

  @Test func aSearcherKeepsItsOwnItems() async throws {
    let items = Self.items()
    let first = Self.searcher(items)
    let second = Self.searcher(
      items.map { OwnedItem(id: $0.id, block: $0.block, owner: "second") })

    let page = try await second.search(query: .gmt("text"), limit: 3, snippetLength: nil)

    #expect(page.hits.map(\.item.owner) == ["second", "second", "second"])
    #expect(await first.live === second.live)
  }

  @Test(arguments: [true, false])
  func anotherTextOrAnotherOrderIsNotShared(changesText: Bool) async {
    let items = Self.items()
    let first = Self.searcher(items)
    let other =
      changesText
      ? [OwnedItem(id: items[0].id, block: "another text")] + items.dropFirst() : items.reversed()

    let second = Self.searcher(other)

    #expect(await first.live !== second.live)
    #expect(
      await second.index.block(forID: items[0].id) == other.first { $0.id == items[0].id }?.block)
  }

  /// The item type is for this test only. `LiveCatalogs` holds each content of one
  /// item type for a moment while it compares them, so a test that runs at the same
  /// time with the same type can keep this content alive.
  @Test func theSharedContentLivesOnlyWithItsSearchers() throws {
    struct OnlyHere: SearchableMetadata {
      let id: String
      func renderBlock() -> String { id }
    }
    var held = LiveCatalogs.join(MetadataIndex(items: [OnlyHere(id: "a")]))
    weak let content = held
    #expect(content != nil)

    held = nil

    #expect(content == nil)
  }

  // MARK: - The embed

  @Test func twoSearchersWithTheSameEmbedderEmbedOneTime() async {
    let items = Self.items()
    let base = FakeEmbedder()
    let embedder = IdentifiedEmbedder(base: base, embeddingIdentity: Self.identity())
    let first = Self.searcher(items, embedder)
    let second = Self.searcher(items, embedder)

    async let one: Void = first.waitForEmbeddings()
    async let two: Void = second.waitForEmbeddings()
    _ = await (one, two)

    #expect(base.embeddedBatches == [items.map(\.block)])
    #expect(await first.index.pendingEmbeddingCount == 0)
    #expect(await second.index.pendingEmbeddingCount == 0)
  }

  @Test(arguments: [true, false])
  func anotherIdentityOrNoIdentityIsNotShared(hasIdentity: Bool) async {
    let items = Self.items()
    let base = FakeEmbedder()
    for _ in 0..<2 {
      let embedder = IdentifiedEmbedder(
        base: base, embeddingIdentity: hasIdentity ? Self.identity() : nil)
      await Self.searcher(items, embedder).waitForEmbeddings()
    }

    #expect(base.embeddedBatches == [items.map(\.block), items.map(\.block)])
  }

  @Test func aFailedEmbedIsNotShared() async {
    let items = Self.items()
    let identity = Self.identity()
    let first = Self.searcher(
      items,
      IdentifiedEmbedder(
        base: FakeEmbedder(failure: EmbedFailure()), embeddingIdentity: identity))
    let second = Self.searcher(
      items, IdentifiedEmbedder(base: FakeEmbedder(), embeddingIdentity: identity))

    await first.waitForEmbeddings()
    await second.waitForEmbeddings()

    #expect(await first.index.pendingEmbeddingCount == items.count)
    #expect(await second.index.pendingEmbeddingCount == 0)
  }

  @Test func anUpdateOfOneSearcherDoesNotChangeTheOther() async {
    let items = Self.items()
    let added = Self.items(1)
    let base = FakeEmbedder()
    let embedder = IdentifiedEmbedder(base: base, embeddingIdentity: Self.identity())
    let first = Self.searcher(items, embedder)
    let second = Self.searcher(items, embedder)
    await first.waitForEmbeddings()
    await second.waitForEmbeddings()

    await first.update(upserting: added)
    await first.waitForEmbeddings()
    #expect(await second.index.ids == items.map(\.id))
    #expect(await second.index.pendingEmbeddingCount == 0)

    // The second searcher gets the same change, and the vector of the first.
    await second.update(items: items + added)
    await second.waitForEmbeddings()
    #expect(await second.live === first.live)
    #expect(await second.index.pendingEmbeddingCount == 0)
    #expect(base.embeddedBatches == [items.map(\.block), added.map(\.block)])
  }

  /// The gate holds the embed of the first searcher while it changes its
  /// content. The second searcher waits for that embed, gets no complete
  /// vectors, and embeds its own content.
  @Test(.timeLimit(.minutes(1)))
  func aSearcherEmbedsWhenTheFirstOneChangedItsContent() async {
    let items = Self.items()
    let identity = Self.identity()
    let gate = EmbedGate()
    let first = Self.searcher(
      [],
      IdentifiedEmbedder(
        base: GatedEmbedder(vectorsByText: [:], gate: gate), embeddingIdentity: identity))
    await first.update(items: items)
    await gate.waitForStart()
    let base = FakeEmbedder()
    let second = Self.searcher(
      [], IdentifiedEmbedder(base: base, embeddingIdentity: identity))
    await second.update(items: items)
    await first.update(items: Self.items(1))

    await gate.release()
    await second.waitForEmbeddings()

    #expect(base.embeddedBatches == [items.map(\.block)])
    #expect(await second.index.pendingEmbeddingCount == 0)
  }
}
