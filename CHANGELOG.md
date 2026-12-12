# Changes

## Not released

The one search for each noun. [`QUERY.md`](QUERY.md) defines the query syntax.

### New

- `SearchableSession`: a `SessionSummary` of FoundationModelsExtras as a catalog item, with one
  key for each flat filter of a session list (see QUERY.md, "The keys of a session"). It wraps
  the summary, because a `String` id beside its `ULID` id would make `summary.id` ambiguous in
  each host. A host maps its pages with `Page.map`.
- `SearchMetadata.noun(_:id:name:)`: the one form of a reference to another noun: the keys
  `<noun>.id`, `<noun>.name` and `<noun>`, which matches the name or the id.
- `SearchQueryError` is a `CodedError` of FoundationModelsExtras with the one code
  `SearchQueryError.code`, `INVALID_QUERY`, and the message of the error.
  A problem with a place in the query gives `start` and `end` in `extensionFields` and the
  message suffix " The place in the query is <start>..<end>.". The message is one line: it
  quotes the part of the query as a JSON string, so a line break or a quote in it is escaped. The library target links
  the `GraphQL` product (the pin of FoundationModelsExtras) for the `Map` values.
- `SearchQuery.listPage(of:filter:order:request:list:parts:timeZone:parent:canSeeTarget:)`:
  the one list with a filter of each noun. It parses the filter, tests each item with
  `matches(_:defaultQuery:parent:canSeeTarget:)`, puts the filter into the identity of the
  list, and pages with `ListPaging.page`. An empty page of a filter gives the
  `unknownKeys` of the filter (`Page.withUnknownKeys(_:)`), with the rule of
  `SearchPage.unknownKeys`.
- `nouns:` of each `MetadataSearcher` initializer: the plural of the items of the catalog. A
  searcher with a plural refuses a `search` or a `searchGroups` whose query or filter asks for
  the Trash: it throws `SearchQueryError` with the new problem `.trashIsAList(corrective:)`.
  A plain `not:trashed` does not ask for it. `SearchQuery.asksForTrash` gives the same test, for
  a composer that searches many nouns and refuses one time. `SearchPage.namesTrash` and
  `SearchGroupPage.namesTrash` report it for a searcher with no plural. A list filter is never
  refused.
- Each catalog hides an item in the Trash by default: the registry adds `not:trashed` to
  the default of each catalog, in `search`, `searchGroups` and
  `matches(_:defaultQuery:parent:canSeeTarget:)`. A query that names `trashed` turns it
  off: `is:trashed` lists the Trash. `SearchQuery.matches(_:)` (a change feed) has no such
  default. The key is `SearchMetadata.Key.trashed`, a bool. The stored format is the same.
- `SearchableMetadata.searchMetadata`: the metadata and the cross references of an item.
- `SearchQuery(parsing:timeZone:)`: the one parser. `SearchQuery.syntaxSummary` and
  `SearchQuery.syntaxGuide` are the texts of the syntax for a tool.
- `SearchQuery.syntaxText(keys:dateKeys:)`: the text of the syntax for the `filter` of one
  list. It names only the terms that the items of the list can match: the general forms, `^<id>`,
  and the forms of `tags`, `created` and `updated` when the keys contain them. It never names
  `@<moniker or id>`. It names each key one time, at its first place. With no key, it has no
  part "Keys". It has the date rule when `dateKeys`
  is not empty, or when the forms of `created` or `updated` are in the text (also for a key in
  `keys`). For each other input, the text is the same as the text of
  `CatalogListFilter.syntaxText(keys:dateKeys:)` of FoundationModelsMultitool (commit 64d7618d),
  so that package can remove its copy. The three rules above are decisions of that package.
- `search(query:filter:limit:snippetLength:cursor:visible:)` and
  `searchGroups(query:filter:limit:hitsPerGroup:snippetLength:cursor:visible:)`: pages with
  snippets and a cursor, and no score.
- `SearchQuery.matches(_:defaultQuery:parent:canSeeTarget:)`: the test of one item with no index.
- `SearchQuery.Expression`: a flat list and not a tree, so a very deep query cannot stop the
  process. Make one with `.term`, `.and`, `.or` and `.not`. Read it with `terms`,
  `termsBelowNot`, `replacingTerms(with:)` (one new term for each term) and `conjuncts`.
- `CatalogName`: the one name rule of a catalog item that a person writes (a rule, an agent, a
  skill), from the Agent Skills specification: 1 to 64 of `a`-`z`, `0`-`9` and `-`, with no
  leading, trailing or doubled `-`. Rules, Agents and each client use it.
- `SearchQuery.Expression.replacingTerms(with:)` with a closure: puts an expression in the place
  of each term, also in an "or" and below a "not", for example `@name` becomes `@id1 || @id2`.
  The result is equal to the expression of the builders, and the work is one pass with no
  recursion.
- The end of a text that a person types (QUERY.md, "The errors"). At the end of a query only,
  these are ignored: an operator with no term after it, a word operator after a structured term,
  a `(` with nothing after it, and a key of the syntax with no value. Each open `(` closes. The
  same text in the middle is still an error. So `(x` and `x ||` now parse, and the parser no
  longer throws `.unclosedGroup`. A test of another package that expects an error for such a
  text must use an error in the middle.
- Match as you type (QUERY.md): when a query tests one item (`SearchQuery.matches`: a list
  filter, a change feed, a history), the last term, when it is a plain word and no "not"
  contains it, also passes as the start of a word: `rev` finds `review`. Each other word, a
  negated word, a word in a phrase, a structured last term (`rev #bug`), a term of the default
  query, and the id of the item stay whole words.
- `searchPage(query:filter:first:after:list:snippet:visible:canSeeTarget:)`: the one form of
  the standard `search` field of each noun. It gives a `Page<SearchHit<Item>>` of
  FoundationModelsExtras with a search cursor after each hit, so `Page.cursor(afterShowing:)`
  works, and `Page.total`, the count of the matches. A text that is not a search cursor, and a
  cursor of another query, filter or list, throw `PageError.invalidCursor` (`INVALID_CURSOR`),
  the error of each list; `first` below 1 throws `PageError.pageSizeBelowOne`. It needs
  FoundationModelsExtras main 99f06b8 or later (`Page.init` with `total`).
- `SearchHit.row(noun:)`: the one row of the unified search (`SearchRow` of
  FoundationModelsExtras 376065e or later): the id, the noun, a title (the `name`, else the
  first line of the block that is not blank, else the id), the snippet text and the matched
  keys. Each noun gives the `rows` of its standard search page with it. The noun is the
  SINGULAR noun of the tool's noun table (`skill`, `session`, `mcp server`).
- `SearchHit.matchedKeys`: the metadata keys that made the item a match (each passed test of
  the query or the filter, and each short text that a word of the query finds).
  `SearchPage.total` and `SearchGroupPage.total`: the count of the matches of this page and of
  each page after it, a count and not a score. The retrieval tier orders each candidate before
  it cuts the page, so the count costs no second search.
- `list:` (`PageList` of FoundationModelsExtras) of `search` and `searchGroups`: the identity
  of the list. A cursor opens only the list that made it. A cursor of another list throws
  `SearchCursorMismatch`, which is a `CodedError` with the code and the message of
  `PageError.invalidCursor` (`INVALID_CURSOR`), the same as a list cursor.
- `defaultQuery:` of a searcher.
- `filter:` of `search` and `searchGroups`: a query that is only a test.
- `SearchQuery.unknownKeys(in:parents:canSeeTarget:)`: the unknown keys of a query in a list
  of items.
- `canSeeTarget:` (`TargetVisibility`) of `search`, `searchGroups`, `matches` and
  `unknownKeys`: a reference to a hidden target is the same as no reference.
  `SearchHit.metadata` has the references that the caller can show.
- `snippet: .sentence` of `search` and `searchGroups`: one sentence, with no count.
  `snippetLength:` stays.
- `keysFromParent`, `MetadataParent`, `parents:` and `update(parents:removing:)`: the items
  of one parent take the named keys from it. A change of the parent updates no item.
- `renderBody(from:)`: the prose of an item, for BM25 and the embedding.
- `signals:`: the set of the ranking signals.
- `waitForEmbeddings()`: starts the embed of the catalog and waits for it.
- `MetadataDiagnostic.embeddingTokenLimitUnknown` and `.parentMetadataMissing`. A `switch`
  with no `default` needs them.

### Changed

- `#tag` and `tags:` compare a tag by the one tag rule of FoundationModelsExtras
  (`TagKey`): letter case does not count (the full Unicode case folding, so `ß` is `ss`), and
  a space, a `-`, a `_` and other white space are one separator. Each other character stays.
  So `#bug-fix` finds `Bug Fix`, and `c++`, `c#` and `c` are three tags. This is the same for
  a tag of the item and a tag of its parent. Each other key keeps its compare. The stored
  format is the same.
- A start replays each journal record in place, and no longer copies the whole catalog for
  each record. At 100,000 items a start with a journal of 4,096 entries takes 2.24 s (before:
  10.0 s). A stored catalog writes a new snapshot when its journal holds more than 4,096 added
  or changed entries, or when the journal is larger than the snapshot (before: 64 MiB). The
  limit of entries is the largest measured journal with a start below the limit of 5 s
  (`Benchmarks/Results/2026-12-07-journal-replay`). The stored format is the same.
- A session item and its messages are one group of `searchGroups`.
- A cursor holds the matches or the groups that the pages before gave, in place of a count.
  A change of the catalog between two pages gives no match two times. A cursor text of an
  older version is a mismatch.
- The ranking. Trigram reads the short metadata, and BM25 and the embedding read the long
  text. A short text counts only when a word of the query finds it, and not for shared
  letters. The items that have each rare word of the query are first. Then the better rank
  of the two kinds gives the place. The long value is the mean over the lists that rank the
  item, and the cosine value alone is a floor, so a list can raise an item but never remove it
  or put it behind a weak keyword hit. Equal scores share one place; at the same value the item
  in more lists is first (`Benchmarks/Results/2026-12-08-fusion-fix`: each paraphrase target in
  the first 5, before 2 of 10; lexical 1.00).
- The stored format has version 3. A stored catalog of an older version is dropped, and the
  next update embeds it one time.
- A text or a query that is longer than the limit of the embedder has one vector for each
  part. The best pair of parts counts.
- An update and the first search do not wait for the embed. A search after an update has
  the new items.
- Live searchers with the same items share their work, and with the same embedder they
  share the embed.

### Deprecated

- `Weights`: use `signals:`.
- `renderIndexedText(from:)` and `renderEmbeddedText(from:)`: use `searchMetadata` and
  `renderBody(from:)`.
- The initializers of `SharedCatalogEmbedding`: live searchers share their embed.

### Removed

- `canSeeTarget:` of `search`, `searchGroups`, `searchPage`, `matches`, `unknownKeys` and
  `listPage`, the type `TargetVisibility` and `SearchMetadata.visible(to:)`: the per-caller
  filter of the targets of references. A search gives each reference. `visible:` stays: it is a
  grouping and paging filter, not a test of who may see an item.
- `MetadataIndex.rankedDocument(forID:)`.
- `MetadataSearcher.search(intent:limit:)` and the type `Match`, with `Match.score`,
  `Match.signals` and the initializer of `Match`. A search result has no score. Use
  `search(query:filter:limit:snippet:cursor:visible:canSeeTarget:)` or `searchGroups`: the
  order of the page is the order of the ranking, and a `SearchHit` has the id, the item, the
  metadata and the snippet.
