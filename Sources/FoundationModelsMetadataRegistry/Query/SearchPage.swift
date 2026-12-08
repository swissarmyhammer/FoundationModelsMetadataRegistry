/// The tier that gave the order of a search.
public enum SearchTier: String, Sendable, Hashable, Codable {
  /// No tier: the query has no ranking text, so the newest items come first.
  case listing

  /// The retrieval tier: fused BM25, trigram and cosine signals. It makes an
  /// order only. It makes no claim that an item is relevant.
  case retrieval

  /// The selection tier: a model session picks the matches.
  case selection

  /// The decision tier: a decision model answers one question about each
  /// item.
  case decision
}

/// One match of a search. It has no score: the order of the page is the
/// result.
public struct SearchHit<Item: SearchableMetadata>: Sendable {
  /// The id of the item.
  public let id: String

  /// The item.
  public let item: Item

  /// The rendered block of the item, verbatim from the catalog.
  public let block: String

  /// The metadata of the item with no reference to a target that the caller
  /// cannot see (`TargetVisibility`). The registry cannot change a value of the
  /// type of the caller, so `item` still has each reference, and the block can
  /// name a hidden target: show the references from here.
  public let metadata: SearchMetadata

  /// The metadata keys that made the item a match, sorted: the key of each
  /// test of the query or the filter that the item passes (`#bug` is `tags`),
  /// and the key of each short text that a word of the query finds (`id` for
  /// the id). A test below a "not", a `not:key` and the default query give no
  /// key. A match on the long text only has none. A client can show "matched:
  /// name" for a snippet with no marked word.
  public let matchedKeys: [String]

  /// The part of the indexed text with the words of the query, or `nil` when
  /// the search did not ask for snippets.
  public let snippet: SearchSnippet?
}

/// One page of a search.
public struct SearchPage<Item: SearchableMetadata>: Sendable {
  /// The matches, the best one first.
  public let hits: [SearchHit<Item>]

  /// The count of the matches of this page and of each page after it. On the
  /// first page it is the count of each match of the search. It is a count,
  /// not a score. A change of the catalog between two pages can change it.
  public let total: Int

  /// The tier that gave the order.
  public let tier: SearchTier

  /// The cursor of the next page, or `nil` on the last page.
  public let next: SearchCursor?

  /// The metadata keys of the query that no item has, in lower case and in the
  /// order of the query. Only the items that the viewer can see count.
  ///
  /// A caller can use them to say why a search found nothing: `error:x` is a
  /// test of the key `error`, and `"error:x"` searches for the text.
  public let unknownKeys: [String]

  /// Whether the query or the filter asks for the Trash: it names `trashed`
  /// in another form than a plain `not:trashed`. The Trash is a list, not a
  /// search, so a caller with no plural for its searcher can show
  /// `Trash.searchCorrective(nouns:)` itself. A searcher made with `nouns:`
  /// throws instead.
  public let namesTrash: Bool
}

/// The matches of a search that have one parent.
public struct SearchGroup<Item: SearchableMetadata>: Sendable {
  /// The parent, or `nil` for an item with no parent, which is a group of its
  /// own. An item is in the group of the parent whose id is its own id, when
  /// other items of the result refer to it as `parent`. A hidden parent is never
  /// here: its items are groups of their own.
  public let parent: MetadataReference?

  /// The count of the matches of the group.
  public let hitCount: Int

  /// The best matches of the group, the best one first.
  public let hits: [SearchHit<Item>]
}

/// One page of a search that groups its matches by their parent.
public struct SearchGroupPage<Item: SearchableMetadata>: Sendable {
  /// The groups, the group with the best match first.
  public let groups: [SearchGroup<Item>]

  /// The count of the matches (not of the groups) of this page and of each page after it. On the
  /// first page it is the count of each match of the search. It is a count,
  /// not a score. A change of the catalog between two pages can change it.
  public let total: Int

  /// The tier that gave the order.
  public let tier: SearchTier

  /// The cursor of the next page, or `nil` on the last page.
  public let next: SearchCursor?

  /// The metadata keys of the query that no item has, in lower case and in the
  /// order of the query. Only the items that the viewer can see count.
  ///
  /// A caller can use them to say why a search found nothing: `error:x` is a
  /// test of the key `error`, and `"error:x"` searches for the text.
  public let unknownKeys: [String]

  /// Whether the query or the filter asks for the Trash: it names `trashed`
  /// in another form than a plain `not:trashed`. The Trash is a list, not a
  /// search, so a caller with no plural for its searcher can show
  /// `Trash.searchCorrective(nouns:)` itself. A searcher made with `nouns:`
  /// throws instead.
  public let namesTrash: Bool
}
