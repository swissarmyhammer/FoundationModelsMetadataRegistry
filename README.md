# FoundationModelsMetadataRegistry

[![CI](https://github.com/swissarmyhammer/FoundationModelsMetadataRegistry/actions/workflows/ci.yml/badge.svg)](https://github.com/swissarmyhammer/FoundationModelsMetadataRegistry/actions/workflows/ci.yml)

Hybrid metadata search for Foundation Models sessions. The searcher fuses BM25,
character-trigram, and cosine signals by their ranks. An optional
selection tier lets an on-device LLM select catalog ids — never re-typed text.
The package targets macOS 27+ and Swift 6.4 (Apple's on-device Foundation Models).

```swift
import Foundation
import FoundationModelsMetadataRegistry

struct GitCommand: SearchableMetadata {
    let id: String
    let block: String
    func renderBlock() -> String { block }
}

let commands = [
    GitCommand(id: "commit", block: "Record staged changes as a new snapshot in the repository history."),
    GitCommand(id: "push", block: "Upload local branch history to a remote server."),
    GitCommand(id: "pull", block: "Download and merge remote branch history."),
    GitCommand(id: "branch", block: "List, create, or delete lines of independent development."),
    GitCommand(id: "stash", block: "Temporarily set aside uncommitted edits to switch tasks."),
]

let searcher = MetadataSearcher(items: commands, mode: .retrieval)
let query = try SearchQuery(parsing: "commit changes to git", timeZone: .current)
let page = try await searcher.search(query: query, limit: 3, snippetLength: nil)

for hit in page.hits {
    print(hit.id)
}
```

This path does not need an embedder, a model, or a session. Each signal reads the
text that it is good on. Character trigrams read the short metadata: the id, the
name, the tags. BM25 reads the long text: the description and the body. The items that
have each rare word of the query are first. Then the better one of the two ranks gives the
place of the item. Thus `commit` gets the first rank
although its own block never says the word `commit`. See "Short metadata and long
text" in `QUERY.md`. Give an `embedder:` to get a cosine
signal. A `PooledEmbedder` from `FoundationModelsExtras` is a `PooledEmbedding`,
and searchers that name one model share one pooled copy of it:

```swift
import FoundationModelsExtras

let semantic = MetadataSearcher(
    items: commands,
    embedder: PooledEmbedder(ref: "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ"),
)
```

The initializer is synchronous. It embeds nothing, and `PooledEmbedder(ref:)`
loads nothing. The first search starts the load of the model
and the embed of the catalog, and answers at once from the keyword signals. Call
`await semantic.waitForEmbeddings()` before a search that needs the vectors. An
`update` also returns before the embed, and each search after it finds the new items.
Add a `SelectionConfig` to let an LLM select verbatim ids
from catalogs too large for one prompt.

Add a `DecisionConfig` to rank the whole catalog with a decision model. The
model gives the probability of "yes" for one yes-or-no question about each
catalog item, also for an item that the retrieval tier does not find. The
questions go to one decision session in batches of at most `batchSize`. The
matches are the items with a probability of 0.5 or more, sorted by that
probability. `PooledDecisionModel` is in the `FoundationModelsDecisionPooled`
product of the FoundationModelsDecision package. This package does not link
that product, so add it to your own package:

```swift
import FoundationModelsDecisionPooled

let decided = MetadataSearcher(
    items: commands,
    mode: .decision,
    decision: DecisionConfig(model: PooledDecisionModel(ref: "mlx-community/Qwen3-4B-4bit")),
)
```

`DecisionConfig(model:batchSize:minimumProbability:question:)` has the defaults
`batchSize: 64` and `minimumProbability: 0.5`. A `.decision` search without a
`DecisionConfig` throws `DecisionTierUnavailable`.

## Metadata and queries

Search is general: no noun has a query parser or a filter of its own. An item gives its
metadata (the name, the description, the tags, the dates, each other YAML key, and the
cross references) with `searchMetadata`, and the search does the rest:

```swift
struct Message: SearchableMetadata {
  let id: String
  let text: String
  let session: String
  let archived: Bool

  func renderBlock() -> String { text }

  var searchMetadata: SearchMetadata {
    SearchMetadata(
      ["tags": ["chat"], "archived": .bool(archived)],
      references: [
        MetadataReference(noun: "session", id: session, role: MetadataReference.Role.parent)
      ])
  }
}

let messages = MetadataSearcher(
  items: [
    Message(id: "m1", text: "The login page is slow.", session: "s1", archived: false),
    Message(id: "m2", text: "Login works again.", session: "s1", archived: false),
    Message(id: "m3", text: "An old login note.", session: "s2", archived: true),
  ],
  mode: .retrieval,
  defaultQuery: try SearchQuery(parsing: "not:archived", timeZone: .current))

let login = try SearchQuery(parsing: "login #chat", timeZone: .current)
let groups = try await messages.searchGroups(
  query: login, limit: 10, hitsPerGroup: 3, snippetLength: 80)
// One group: the session s1, with m1 and m2.

let archived = try SearchQuery(parsing: "login is:archived", timeZone: .current)
let old = try await messages.search(query: archived, limit: 10, snippetLength: nil)
// One match: m3. The query names the key of the default query.
```

- [`QUERY.md`](QUERY.md) is the one definition of the query syntax.
- A catalog can have a default query. Each of its terms applies until a query names its key.
- `searchGroups` groups the matches by their parent: the reference with the role `parent`.
- An item can take named keys from its parent (`keysFromParent`). Give the metadata of the
  parents with `parents:` and `update(parents:removing:)`. It is not stored, so give it at
  each start.
- `SearchQuery.syntaxSummary` is the text for the query parameter of a tool, and
  `SearchQuery.syntaxGuide` is the full guide. `SearchQuery.syntaxText(keys:dateKeys:)` is
  the text for the `filter` of one list, limited to the keys of its items. Do not write your
  own description.
- A result is an order with no score. Do not make a threshold of your own.

## Large catalogs, updates and persistence

The searcher supports catalogs of about 100,000 items of up to 2,000 characters.
At that size, in the stored run, a `.retrieval` search over the whole catalog took at
most 171 ms (limit 300 ms), an update of 20 items at most 6 ms (limit 100 ms), and a
start from the stored catalog 0.94 s (limit 5 s). Other builds used the machine (a load
of 26 to 31 on 30 cores), so the times of a quiet machine are shorter. See
[`Benchmarks/Results/2026-12-07-scale/`](Benchmarks/Results/2026-12-07-scale/).
The ranking is the same at each size.

`update(upserting:removing:)` adds, replaces and removes some items by id, and
does not build the other items again. An item that did not change costs nothing,
and an item whose embedded text did not change keeps its vector:

```swift
await searcher.update(upserting: [newItem, changedItem], removing: ["old-id"])
```

`update(items:)` replaces the whole catalog, and keeps each item that did not
change.

An update returns before the embed. Until the embed is done, a search finds the new
items with the keyword signals. `waitForEmbeddings()` returns when the vectors are
there.

Searchers with the same catalog share their work, and no caller keeps a cache. A new
searcher uses the tokens of a live searcher with the same items. With the same embedder
(an equal `embeddingIdentity`), it also uses its vectors, and waits for an embed that
runs. The share is only between searchers that are alive: the package holds weak
references, and it is not a store. So keep one searcher and call `update(items:)`, and
do not make a new searcher for each query.

Give a `CatalogPersistence` to keep the catalog and its vectors in a folder. The
items must be `Codable`. At its start, the searcher reads the stored catalog with
no embed, and after each change it saves on a background queue:

```swift
struct Chunk: SearchableMetadata, Codable {
    let id: String
    let text: String
    func renderBlock() -> String { text }
}

let stored = await MetadataSearcher<Chunk>(
    persistence: CatalogPersistence(folder: folder, embeddingModelID: "embeddinggemma-300m"),
    mode: .retrieval,
    embedder: embedder,
)
await stored.waitForSaves()  // before the process ends
```

`items()` and `ids()` give the catalog in catalog order, also the stored catalog
right after the start, so the caller can upsert only what changed and remove what
is gone.

A stored catalog of another embedding model id, of an old format, or that is
damaged, is dropped with a `.storedCatalogDropped` diagnostic, and the next
update builds it again. A crash keeps the last state that was written.

A save appends the changes to a journal. When the journal holds more than 4,096 added
or changed entries, or is larger than the snapshot, a save writes a new snapshot of the
whole catalog. At a start the searcher replays the journal: at 100,000 items a journal
of 4,096 entries starts in 2.24 s, against a start limit of 5 s. The limit holds for the
measured replay cost (approximately 8 ms for each record of 20 entries) and must be
measured again when the size of a record or the replay changes. See
[`Benchmarks/Results/2026-12-07-journal-replay/`](Benchmarks/Results/2026-12-07-journal-replay/).

## Install

Add the package to `Package.swift`:

```swift
.package(url: "https://github.com/swissarmyhammer/FoundationModelsMetadataRegistry", branch: "main")
```

## Documentation

Five runnable examples show each tier — keyword-only, semantic (cosine),
LLM-driven selection, a 1,000-item catalog, and hot reload — in the separate
[`Examples/`](Examples/) package. The examples use two MLX models from the
Hugging Face hub. The semantic and hot-reload examples embed with
`mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ` (about 0.3 GB). The librarian,
1,000-item and hot-reload examples select with `mlx-community/Qwen3-4B-4bit`
(about 2.3 GB). The first run of an example downloads its models into the
Hugging Face cache; a later run loads them from the cache. Run one with:

```sh
swift run --package-path Examples SemanticSearch
```

The separate [`Benchmarks/`](Benchmarks/) package compares the retrieval,
selection and decision tiers on a labeled catalog. A run loads real models, and
the first run downloads them into the Hugging Face cache. Run it with:

```sh
swift run -c release --package-path Benchmarks RankingBenchmark --output <dir>
```

The run writes `report.json` and `report.md` to `<dir>`.

The cost gate at 100,000 items (search, update of 20 items, start from the
stored catalog, memory) needs no model. It exits with a failure when a limit is
not met:

```sh
swift run -c release --package-path Benchmarks ScaleBenchmark <dir>
```

The full design (architecture, diagnostics, the
hot-reload contract) is in [`plan.md`](plan.md).

## License

This repository does not contain a license file.
