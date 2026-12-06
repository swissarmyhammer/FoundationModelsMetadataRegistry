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
2. The trigram signal is wrong for a long text: it ranks by the size of the block (measured in `../FoundationModelsMultitool/Sources/FoundationModelsMultitool/RegistryBundle.swift:16-62`, card ^pwn02m4 there). Correct the signal here for each noun, so that no caller sets weights. Then say if `Weights` stays public.
3. The cut. With the selection or the decision tier, the model makes the cut. With retrieval only, the result is an order and a page and makes no claim of relevance. This package gives no score threshold, and the documents say that a caller must not make one. A caller that needs only the relevant items uses a model tier.
4. Other names of an item are general metadata that the search uses (source: `../FoundationModelsMultitool/Sources/FoundationModelsMultitool/Discovery/VerbSynonyms.swift`, and the operation aliases of the catalog contract).

Send the coordinator the design before code. Split this task if the parts are large.

## Done when

- Each point has tests, and the documents say the rules.
- The coordinator has the commit id, to release the delete tasks of Multitool, Kanban and TestudoApp. #search-consistency