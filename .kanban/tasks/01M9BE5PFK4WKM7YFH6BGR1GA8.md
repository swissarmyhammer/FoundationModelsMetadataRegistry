---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9bexkceyx59m19nswqwdc77
  text: |-
    Worktree /Users/wballard/github/swissarmyhammer/Ranker-bm25-order (branch bm25-query-order from ddb39a1). BM25.swift: distinct terms in first-occurrence order. Two bit-pattern tests in BM25Tests. Search of the rest of Ranker: RRF.fuse sums in list order (RRF.swift:38-40); HybridRanker sorts with an ascending-index tie (HybridRanker.swift:194, :300, :310, :374); Set/Dictionary uses elsewhere are set membership, integer counts (trigram Dice) or eviction sets: no other order-dependent float sum or sort.
    Follow-up for the registry when its Ranker pin moves to this fix: the comment in RetrievalScorerReferenceTests.reference about BM25Corpus Set order becomes false; rewrite it (one score call can then take all bm25Tokens).
  timestamp: 2026-12-08T18:33:40.494134+00:00
- actor: claude-code
  id: 01m9bf9ps6vg1cfzvvg9n3z7ft
  text: |-
    ### commit — changed
    - evidence: FoundationModelsRanker main 0bb616b (fast-forward from ddb39a1). 256 tests pass. Review (agent with shell): PASS; its finding (the old test let the Set order pass in ~87% of processes) is fixed: 8 terms whose orders change the bits in ~99.5% of cases, plus a check that the reversed order gives other bits.
    - Other order-dependent sums or sorts in Ranker: none (RRF list order; index tie-breaks).
    - Worktree removed. Sent to foundationmodelscodecontext-91 and the coordinator.
  timestamp: 2026-12-08T18:40:17.190819+00:00
position_column: done
position_ordinal: e080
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