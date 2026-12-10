---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9fzx9kbqb12ghj53gf24m2v
  text: 'Research (profile, not bisect). Branch fix/q9mpt0d-search-time from fix/sjfdn90-hit-cursors (548a3bb), worktree wt-q9mpt0d. Profile: release ScaleBenchmark on remote m3u1, `sample` of my own child process for 12 s during the 14 searches (limit = catalog size, 100,000 matches each). Main thread 7,895 samples: 6,792 (86 %) in `SearchPlan.matchedKeys(of:)` -> `SearchMetadata.shortTextKeys(foundBy:id:)` -> `ShortTextMatch.score(of: id)` for EACH hit, serial on the actor; inside it `ShortTextMatch.isFound` makes `Tokenizer.charTrigrams` of each candidate again for EACH query word (4,269 samples), so the time grows with the count of words. The rank itself (positions + scorer) is ~256 samples. Cause commit: d498023 (2026-12-08, "a search hit gives its matched keys"), `matchedKeys: plan.matchedKeys(of: entry)` in `Ranked.hit` (MetadataSearcher+Query.swift) and `SearchPlan.matchedKeys` (Query/SearchPlan.swift). Second suspect for the limit-10 `text` search (1.7 -> 67.7 ms): 78b1a3b (trash default `not:trashed` in each filter), which makes `SearchPlan.positions` test each of 100,000 items serially; a second profile of that phase runs now.'
  timestamp: 2026-12-10T12:47:33.995079+00:00
- actor: claude-code
  id: 01m9g51gejtqjc8450815cbkwx
  text: |-
    Result. Fix commit b2756d3 on branch fix/q9mpt0d-search-time (from 548a3bb), not merged, not pushed.

    Causes (two profiles, `sample` of my own ScaleBenchmark child process on remote m3u1):
    1. d498023: `matchedKeys: plan.matchedKeys(of: entry)` in `Ranked.hit` (Sources/FoundationModelsMetadataRegistry/MetadataSearcher+Query.swift) -> `SearchPlan.matchedKeys` (Query/SearchPlan.swift) -> `SearchMetadata.shortTextKeys(foundBy:id:)` -> `ShortTextMatch.score(of: id)` for each hit, serial; `ShortTextMatch.isFound` (Catalog/ShortTextMatch.swift) made `Tokenizer.charTrigrams` of each candidate again for each query word. 86 % of the search samples at limit = catalog size.
    2. 78b1a3b: the default `not:trashed` in each filter, so `SearchPlan.positions(in:visible:)` tests each of 100,000 items serially (`SearchMetadataTester.has` -> case-insensitive compare of each reference). This is the `text` limit-10 regression (1.7 -> 67.7 ms).

    Fix (same order and values; no cache): `Ranked.hits(_:snippet:)` makes the hits of a page with `ParallelWork.map` (search and searchGroups); `positions` tests the items with `ParallelWork.map`; `isFound` makes the trigrams of each candidate one time. The callbacks `visible` and `canSeeTarget` (both already `@Sendable`) are now called from many threads at the same time. `positions` now takes `(@Sendable (String) -> Bool)?`.

    ScaleBenchmark, release, SAH_REMOTE_EXCLUSIVE on m5u1 (30 cores, the machine class of f02427f):
    | Measurement | f02427f (12-07) | 548a3bb (card) | b2756d3 | Limit |
    |---|---:|---:|---:|---:|
    | search max of 14 | 170.7 | 2469.5 | 245.7 (pass) | 300 |
    | search median | 88.2 | 2047.2 | 210.8 | |
    | `text` limit 10, canSeeTarget nil | 1.7 | 67.7 | 17.3 | |
    | `text` limit = catalog | 39.5 | 755.2 | 179.3 | |
    | `not:archived` own key, median | 48.9 | 105.4 | 22.7 | |
    | first search after start | 101.0 | 1067.2 | 215.6 | |
    | update of 20, max | 6.0 | 27.8 | 5.2 | 100 |
    | start | 944.7 | 993.8 | 719.8 | 5000 |
    Time no longer grows with the word count (1 word 206-210 ms, 4 words 205-220 ms). A normal (shared, loaded) m3u1 run of the same commit gave search max 496.3 ms (FAIL): with load, the parallel work has few free cores. Margin to the limit is 54 ms, and the median is still 2.4 times that of f02427f, because the matched keys of each hit still cost CPU. An exact further cut needs a precomputed token list of the id at index build, or a rule change for `matchedKeys`; not done here.

    Tests: root `swift test` 534 tests in 60 suites pass (remote, SWIFT_BACKTRACE set), 0 compiler warnings in .swift files; `swift test --package-path Benchmarks` 93 tests in 9 suites pass, including "The copy of the rule of main" (MainRuleCopyTests); RetrievalScorerReferenceTests, EmbeddingMonotonyTests, SearchHitFactsTests, ShortTextDirectionTests pass. New test: ShortTextDirectionTests.aLaterQueryWordFindsTwoWordsOfAValueWrittenTogether (guard of the isFound change; it passed before the change too, as a refactor guard).
  timestamp: 2026-12-10T14:17:14.962899+00:00
- actor: claude-code
  id: 01m9g51j5g4axmxmtj5m7gkxfs
  text: |-
    ### implement — changed
    - evidence: b2756d3 — 4 files: Sources/FoundationModelsMetadataRegistry/MetadataSearcher+Query.swift, Sources/FoundationModelsMetadataRegistry/Query/SearchPlan.swift, Sources/FoundationModelsMetadataRegistry/Catalog/ShortTextMatch.swift, Tests/FoundationModelsMetadataRegistryTests/ShortTextDirectionTests.swift; ScaleBenchmark pass (exclusive m5u1, max 245.7 ms); 534 + 93 tests pass
    - next: /review of branch fix/q9mpt0d-search-time
  timestamp: 2026-12-10T14:17:16.720616+00:00
position_column: doing
position_ordinal: '8280'
title: 'ScaleBenchmark search 2469.5 ms (limit 300 ms) after the cursor fix: a second regression since f02427f'
---
Found by the ^sjfdn90 agent on 2026-12-10. Branch fix/sjfdn90-hit-cursors (548a3bb) removed the O(p²) cursors from `search`. ScaleBenchmark (release, remote m3u1/m5u1 through /tmp/sah-build-remote) still FAILS the search limit:

| Measurement | 2026-12-07 (f02427f) | 548a3bb | Limit |
|---|---:|---:|---:|
| search, limit = catalog size, max of 14 | 170.7 ms | 2469.5 ms | 300 ms |
| search, median | 88.2 ms | 2047.2 ms | |
| `text`, limit 10 (canSeeTarget nil) | 1.7 ms | 67.7 ms | |
| `text`, limit = catalog size | 39.5 ms | 755.2 ms | |
| `not:archived` key of the item, median | 48.9 ms | 105.4 ms | |
| first search after the start | 101.0 ms | 1067.2 ms | |
| update of 20 items, max | 6.0 ms | 27.8 ms | 100 ms (pass) |
| start | 944.7 ms | 993.8 ms | 5000 ms (pass) |

The time grows with the count of query words: 1 word ~1.1 s, 2 words ~1.5 s, 3-4 words ~2.0-2.5 s (on 2026-12-07 each was ~85 ms). A search with limit 10 is also 40 times slower, so the cause is not only a per-hit cost.

Candidate commits (Sources, f02427f..main, not yet bisected): d498023 (matched keys of each hit, page total), e71698c (last plain word is a word start), c4bcd92 (the end of a typed text is complete), 56a631c/a452868 (explainRetrieval, rare words), 38ebfe1 (a list can raise an item), 1acf5ae, bbf7ee5.

Do: find the cause (bisect with ScaleBenchmark, or a profile of one search), fix it. Gate: ScaleBenchmark passes all its limits; full suite passes. #bug #performance