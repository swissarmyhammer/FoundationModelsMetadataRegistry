/// The catalog contract every domain conforms its metadata to (plan.md §4):
/// a stable, unique `id` and a `renderBlock()` that renders the item to the
/// text that IS its search surface. `MetadataIndex` indexes, retrieves, and
/// seeds sessions with that rendered text and **never interprets it** — YAML
/// for skills, TS+JSDoc for tools, frontmatter summaries for agents all look
/// the same to `FoundationModelsMetadataRegistry`.
///
/// `renderBlock()` is what a result carries back verbatim, and
/// `renderSummaryBlock()` is what the selection tier reads.
///
/// For the ranking, an item has two kinds of text, and no item chooses its
/// signals: the short metadata (the id and the values of `searchMetadata`),
/// and the long text (the description and `renderBody(from:)`).
///
/// `searchMetadata` is the one part of an item that the package reads as
/// structure: the keys and the values that a query can name, the same for
/// each noun.
public protocol SearchableMetadata: Sendable {
  /// A stable id, unique within one catalog — the join key across every
  /// tier: the BM25 `id` field, the trigram target, the id that the
  /// selection model answers with, and the verbatim-lookup key back to
  /// this item (plan.md §4).
  var id: String { get }

  /// Renders this item to the text that IS its search surface: what a
  /// matched `Match` carries back verbatim, and the text every other
  /// render method here defaults to. The package never parses this text.
  func renderBlock() -> String

  /// The metadata keys that an item of this type takes from its parent when it
  /// does not have them itself. Example for a message of a session:
  /// `["archived", "tags", "folder"]`.
  ///
  /// The parent is the reference with the role `parent` in `searchMetadata`, and
  /// the searcher has its metadata from `MetadataSearcher.update(parents:removing:)`.
  /// A key that is not in this list never comes from the parent. So a message
  /// with no `updated` does not take the date of its session. Only the tests of a
  /// query read these keys, and the ranking does not. The parent of a parent is
  /// not read.
  ///
  /// Defaults to no key.
  static var keysFromParent: Set<String> { get }

  /// Renders the body of this item: prose, for example the text of a message or
  /// the instructions of a skill, with no id, no tags and no key names.
  ///
  /// The long text of an item is its `description` (from `searchMetadata`) and
  /// its body. BM25 and the embedding read the long text only. The trigram
  /// signal reads the short metadata only. See `QUERY.md`, "Short metadata and
  /// long text".
  ///
  /// Defaults to `block`. Give `nil` for an item with no body: only its
  /// `description` is then its long text, and an item with neither is not
  /// embedded, and is found by its short metadata only.
  ///
  /// - Parameter block: this item's `renderBlock()` output, already rendered.
  /// - Returns: the body, or `nil`.
  func renderBody(from block: String) -> String?

  /// Renders the text that BM25 reads. Defaults to the long text of the item
  /// (see `renderBody(from:)`).
  ///
  /// - Parameter block: this item's `renderBlock()` output, already rendered.
  /// - Returns: the text to tokenize.
  @available(*, deprecated, message: "Give `searchMetadata` and `renderBody(from:)`.")
  func renderIndexedText(from block: String) -> String

  /// Renders the text that the embedder embeds. Defaults to the long text of
  /// the item (see `renderBody(from:)`). An item with no text here is not
  /// embedded.
  ///
  /// Embedding reuse keys on this text (plan.md §8): changing it alone
  /// re-embeds the entry, and leaving it alone reuses the stored vector
  /// however the rest of the item changed.
  ///
  /// - Parameter block: this item's `renderBlock()` output, already rendered.
  /// - Returns: the text to embed.
  @available(*, deprecated, message: "Give `searchMetadata` and `renderBody(from:)`.")
  func renderEmbeddedText(from block: String) -> String

  /// Renders a (typically shorter) summary of this item, used to seed the
  /// selection tier's prefix (plan.md §4, §6) instead of the full
  /// `renderBlock()` — relevant for catalogs (e.g. MCP resources) whose
  /// full description is large. Defaults to `renderBlock()`.
  func renderSummaryBlock() -> String

  /// The metadata of this item: the keys and the values that the field terms
  /// of a query match, and the cross references to other items (plan.md §4).
  ///
  /// Give the YAML metadata of the item as it is, and the facts that the
  /// domain has as data. Map the names of the domain to the keys of
  /// `SearchMetadata.Key`. Defaults to no metadata: such an item is searched
  /// through its texts only.
  ///
  /// The name is not `metadata`, because a domain type can have a property
  /// `metadata` of its own type already.
  var searchMetadata: SearchMetadata { get }
}

extension SearchableMetadata {
  /// The default `keysFromParent`: no key.
  public static var keysFromParent: Set<String> { [] }

  /// The default `searchMetadata`: no metadata and no cross reference.
  public var searchMetadata: SearchMetadata {
    SearchMetadata()
  }

  /// The default `renderBody(from:)`: the block itself.
  ///
  /// - Parameter block: this item's already-rendered block.
  /// - Returns: `block`, unchanged.
  public func renderBody(from block: String) -> String? {
    block
  }

  /// The default `renderIndexedText(from:)`: the long text.
  ///
  /// - Parameter block: this item's already-rendered block.
  /// - Returns: the long text.
  public func renderIndexedText(from block: String) -> String {
    longText(from: block)
  }

  /// The default `renderEmbeddedText(from:)`: the long text.
  ///
  /// - Parameter block: this item's already-rendered block.
  /// - Returns: the long text.
  public func renderEmbeddedText(from block: String) -> String {
    longText(from: block)
  }

  /// The description and the body, as two paragraphs. A description that the
  /// body has already is not added a second time.
  ///
  /// - Parameter block: this item's already-rendered block.
  /// - Returns: the long text, or an empty text.
  func longText(from block: String) -> String {
    let body = renderBody(from: block) ?? ""
    let descriptions = searchMetadata.texts(forKey: SearchMetadata.Key.description)
    return (descriptions.filter { !body.contains($0) } + [body])
      .filter { !$0.isEmpty }.joined(separator: "\n\n")
  }

  /// The default `renderSummaryBlock()`: identical to `renderBlock()`, for
  /// domains with no shorter summary to offer.
  public func renderSummaryBlock() -> String {
    renderBlock()
  }
}

// The package must call the two deprecated texts until no caller overrides
// them. A call through this protocol gives no deprecation warning.
private protocol ItemTextReading {
  func indexedText(of item: some SearchableMetadata, block: String) -> String
  func embeddedText(of item: some SearchableMetadata, block: String) -> String
}

private struct ItemTextReader: ItemTextReading {
  @available(*, deprecated)
  func indexedText(of item: some SearchableMetadata, block: String) -> String {
    item.renderIndexedText(from: block)
  }

  @available(*, deprecated)
  func embeddedText(of item: some SearchableMetadata, block: String) -> String {
    item.renderEmbeddedText(from: block)
  }
}

private let itemTextReader: any ItemTextReading & Sendable = ItemTextReader()

extension SearchableMetadata {
  /// The text that BM25 reads: the long text, until an item overrides it.
  func textForWords(from block: String) -> String {
    itemTextReader.indexedText(of: self, block: block)
  }

  /// The text that the embedder reads: the long text, until an item overrides
  /// it.
  func textToEmbed(from block: String) -> String {
    itemTextReader.embeddedText(of: self, block: block)
  }
}
