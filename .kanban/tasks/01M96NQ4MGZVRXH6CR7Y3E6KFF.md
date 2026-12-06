---
position_column: todo
position_ordinal: '8580'
title: 'Search 6: the index is the cache; no caller keeps a cache or sets weights'
---
## Why

Decisions of the user, 2026-12-06: 'there should simply not be caches -- the index is the cache', and: the registry re-ranks with a prompt, so no caller has data for where to make a cut.

Callers wrote code around this package because it lacks general parts. Read each place and confirm the fact before you design.

## What

1. The index is the cache. A caller gives a catalog and gets the searcher of that catalog. Two callers with the same catalog and the same embedder get the same built index and the same catalog embed, from this package. No caller keeps a cache of an index, of an embed or of a searcher. Sources: `../FoundationModelsMultitool/Sources/FoundationModelsMultitool/Discovery/SearchIndexCache.swift` (it also has a made-up capacity of 8; this package has no such number without a source), `../TestudoApp` `State/SettingsSearch.swift:234` and `Spotlight/Intents/CommandEntity.swift:104` (a new searcher for each query), `../FoundationModelsKanban/Sources/FoundationModelsKanban/Search/EmbeddedTaskCatalog.swift`.
2. Each signal reads the kind of text that it is good on (decisions of the user, 2026-12-06: 'trigram search is in fact not good on long text -- so let's not. use trigram only over metadata fields, not the long text body', and 'bm25 and embedding are great on data -- long text -- and are pretty awful on short text metadata - ids, tags etc where in particular embedding is just a terrible idea').
   - Short metadata (the id, `name`, `tags`, the other names, short metadata values; not `description`): the trigram signal and the exact tests of the query syntax. No embedding of these, and no BM25 over them.
   - Long text (`description` and the body; for a message, its text): BM25 and the embedding. No trigram.
   - The embedded text of an item is its long text only: no id, no tags, no key names in it. Today the default `renderEmbeddedText(from:)` embeds the whole rendered block; `RuleMetadata` and `APISurface.Entry` already override it to embed prose only.
   - `description` is long text (decision of the user, 2026-12-06: 'description is long text - so we have the body and description as long text'). The long text of an item is its description and its body. BM25 and the embedding read both. The trigram signal does not read the description.
   - The fusion must work when an item has no long text (only the trigram list ranks it) and when it has no metadata. Say how, with no made-up weight.
   - Source of the trigram defect: over a long text the signal ranks by the size of the block (measured in `../FoundationModelsMultitool/Sources/FoundationModelsMultitool/RegistryBundle.swift:16-62`, card ^pwn02m4 there; make that measurement a test here).
   - Then no caller sets weights and no item type chooses its signals by hand: the item gives its fields (Search 1) and its long text. Say if `Weights` and the four render hooks stay public.
3. The cut. With the selection or the decision tier, the model makes the cut. With retrieval only, the result is an order and a page and makes no claim of relevance. This package gives no score threshold, and the documents say that a caller must not make one. A caller that needs only the relevant items uses a model tier.
4. Other names of an item are general metadata that the search uses (source: `../FoundationModelsMultitool/Sources/FoundationModelsMultitool/Discovery/VerbSynonyms.swift`, and the operation aliases of the catalog contract).

Send the coordinator the design before code. Split this task if the parts are large.

## Done when

- Each point has tests, and the documents say the rules.
- The coordinator has the commit id, to release the delete tasks of Multitool, Kanban and TestudoApp. #search-consistency