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

  /// Renders the body of this item: prose, for example the text of a message or
  /// the instructions of a skill, with no id, no tags and no key names.
  ///
  /// The long text of an item is its `description` (from `searchMetadata`) and
  /// its body. BM25 and the embedding read the long text only. The trigram
  /// signal reads the short metadata only. See `QUERY.md`, "Short metadata and
  /// long text".
  ///
  /// Defaults to `block`. Give `nil` for an item with no body: only its
  /// `description` is then its long text, and an item with neither is ranked by
  /// its short metadata alone and is not embedded.
  ///
  /// - Parameter block: this item's `renderBlock()` output, already rendered.
  /// - Returns: the body, or `nil`.
  func renderBody(from block: String) -> String?

  /// Renders the text that BM25 reads. Defaults to the long text of the item
  /// (see `renderBody(from:)`).
  ///
  /// Do not override it in new code: give the description and the body. It
  /// leaves the public API when no caller overrides it.
  ///
  /// - Parameter block: this item's `renderBlock()` output, already rendered.
  /// - Returns: the text to tokenize.
  func renderIndexedText(from block: String) -> String

  /// Renders the text that the embedder embeds. Defaults to the long text of
  /// the item (see `renderBody(from:)`). An item with no text here is not
  /// embedded.
  ///
  /// Embedding reuse keys on this text (plan.md §8): changing it alone
  /// re-embeds the entry, and leaving it alone reuses the stored vector
  /// however the rest of the item changed.
  ///
  /// Do not override it in new code: give the description and the body. It
  /// leaves the public API when no caller overrides it.
  ///
  /// - Parameter block: this item's `renderBlock()` output, already rendered.
  /// - Returns: the text to embed.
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
