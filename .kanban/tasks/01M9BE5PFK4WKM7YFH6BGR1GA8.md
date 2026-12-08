---
assignees:
- claude-code
position_column: todo
position_ordinal: '8980'
title: 'Ranker: BM25Corpus.score adds the terms in query order, not Set order'
---
## What
FoundationModelsRanker ddb39a1 `Sources/FoundationModelsRanker/BM25.swift:130-131` sums the distinct query terms in the order of a `Set`, which each process seeds at random. So HybridRanker (HybridRanker.swift:249-251), Ranker's `Searcher`, and CodeContext's code search (Ops/SearchCode.swift:381) can swap two near-equal items after a restart. Found by the flaky registry reference test (coordinator, 2026-12-08). Ranker has no session; the coordinator gave the fix to the registry.

## How
- Work in a worktree of FoundationModelsRanker (not another session's folder), after the registry long-value merge.
- `BM25Corpus.score`: add the distinct terms in the order of their first occurrence in `queryTokens`.
- Tests: the same tokens give the same bit pattern (compare `bitPattern`, not a tolerance); a test that states the order rule.
- Check the rest of Ranker for another sum or sort over a Set or a Dictionary; write what was found here.
- Full run, review, fast-forward push to Ranker main. Send the id to foundationmodelscodecontext-91 and the coordinator. Remove the worktree.