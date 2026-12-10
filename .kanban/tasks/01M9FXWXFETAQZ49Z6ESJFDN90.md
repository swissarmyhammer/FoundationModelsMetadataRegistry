---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9fyh98sy4ycxpeca0w1ynht
  text: |-
    Research (worktree /Users/wballard/github/swissarmyhammer/wt-sjfdn90/FoundationModelsMetadataRegistry, branch fix/sjfdn90-hit-cursors):
    - The cursor text is base64(JSON) of SearchCursor. A `.given` cursor after hit i holds i keys, a `.remaining` cursor holds the ids of each match after it. The p cursors of a page thus hold Θ(p²) text (Θ(p×m) for selection/decision). No construction of the SAME text can cost less than O(p²), so searchPage keeps its cost and the doc comment states it.
    - Fix: `hitPage` takes `makesCursors: Bool`; `search` passes false (no cursor is built), `searchPage` passes true (same values as before).
    - New guard tests in SearchPageListTests (retrieval query "login" and listing query "not:archived"): the cursor after hit i == nextCursor of a page with first: i; its place is `.given` of the "i"+id keys of the first i hits; it opens the hits after hit i. All 3 (6 cases) passed on the main code before the change (characterization; the O(p²) part of `search` is not visible to a unit test, ScaleBenchmark is its gate).
  timestamp: 2026-12-10T12:23:31.865249+00:00
- actor: claude-code
  id: 01m9fzannwk5d5617pmdtfv7pq
  text: |-
    ### implement — stuck
    - evidence: commit 548a3bb on branch fix/sjfdn90-hit-cursors (not merged, not pushed). 2 files: Sources/FoundationModelsMetadataRegistry/MetadataSearcher+Query.swift, Tests/FoundationModelsMetadataRegistryTests/SearchPageListTests.swift.
    - `search` makes no per-hit cursor now (hitPage `makesCursors: false`). `searchPage` makes the same cursors as before. The cost cannot go below O(p²) for the same text, because the text of the p cursors holds Θ(p²) keys (Θ(p×m) for selection/decision). The doc comments of hitPage and searchPage state the cost.
    - Tests: 3 new tests (6 cases) in SearchPageListTests, green before and after the change. Full suite (SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all, /tmp/sah-build-remote swift test): exit 0, 533 tests in 60 suites passed, no compiler warning.
    - ScaleBenchmark (release, --package-path Benchmarks, remote): exit 1. search max of 14 = 2469.5 ms against the 300 ms limit: FAIL (before the fix: the first search ran more than 8 min). update of 20 max = 27.8 ms against 100 ms: pass. start = 993.8 ms against 5000 ms: pass.
    - Gap: the gate "ScaleBenchmark passes all its limits" is NOT met. The O(p²) cursor cost is gone. A second regression since f02427f remains: `text` with limit 10 takes 67.7 ms (1.7 ms on 12-07), and the time grows with the count of query words. That regression is recorded as card ^q9mpt0d. It is outside the scope of this card's fix, so I did not bisect it.
    - next: a person decides whether ^q9mpt0d is the remaining gate of this card, or whether this card goes to review with its own fix only.
  timestamp: 2026-12-10T12:37:23.772675+00:00
- actor: claude-code
  id: 01m9fzh1gfngwd6b5m62why2ah
  text: |-
    ### review — findings
    - evidence: `review sha main..fix/sjfdn90-hit-cursors` — engine 0 findings (7 attempted, 0 failed); independent check 3 findings — MetadataSearcher+Query.swift:82 (and :142), SearchPageListTests.swift:45, card gate (ScaleBenchmark + full suite not recorded)
    - verified: search passes makesCursors: false, searchPage true; next cursor (page(of:limit:)) and searchGroups unchanged; kept/offset mapping gives the same hit-cursor pairs as the old zip; no other caller of cursors(after:of:)
    - next: fix the two doc statements, add the selection/decision and later-page cursor tests, run ScaleBenchmark and the suite
  timestamp: 2026-12-10T12:40:52.495720+00:00
- actor: claude-code
  id: 01m9fzryacp4v3g0bcsa6gqdeh
  text: 'Gate decision (the user, 2026-12-10): the gate of this card is its own cause. The gate is met when the full suite passes and the first search of ScaleBenchmark no longer runs for minutes (recorded: before the fix > 8 min, after the fix the slowest search was 2469.5 ms). The rest of the ScaleBenchmark gap (the 300 ms search limit) is card ^q9mpt0d. ScaleBenchmark is not run again for this card.'
  timestamp: 2026-12-10T12:45:11.372577+00:00
- actor: claude-code
  id: 01m9g0k7xb776fzsvfy0mb7va2
  text: |-
    ### implement — changed
    - evidence: commit b7c01c7 on branch fix/sjfdn90-hit-cursors (on 548a3bb; not merged, not pushed). 2 files: Sources/FoundationModelsMetadataRegistry/MetadataSearcher+Query.swift (searchPage and hitPage docs: O(p × (g + p)) for retrieval/listing, g = keys of the `after` cursor; O(p × m) for selection/decision, m = remaining matches), Tests/FoundationModelsMetadataRegistryTests/SearchPageListTests.swift (2 new tests: later page opened by `after`, 2 cases; selection tier `.remaining` with ScriptedLanguageModel, 1 case).
    - SearchPageListTests: 13 tests passed on the branch, and 13 passed with main's MetadataSearcher+Query.swift (values unchanged).
    - Full suite (SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all /tmp/sah-build-remote swift test): exit 0, 535 tests in 60 suites passed, 0 compiler warnings. ScaleBenchmark not run (gate decision above).
    - Findings 1, 2, 3 checked.
    - next: review
  timestamp: 2026-12-10T12:59:33.163234+00:00
position_column: done
position_ordinal: e580
title: 'search builds a cursor for each hit: O(N²) with limit N (ScaleBenchmark first search > 8 min)'
---
Found by the 43pw642 step-2 agent on 2026-12-10: on main, the first search of ScaleBenchmark (100,000 items, limit .max / itemCount) ran more than 8 minutes on one core. On 2026-12-07 the slowest search was 170.7 ms (gate 300 ms).

Cause: e747f4b (2026-12-08, searchPage as Extras Page) put `ranked.cursors(after: page, of: units)` into the shared `hitPage` (MetadataSearcher+Query.swift:148). Plain `search` also calls `hitPage`, and it throws the cursors away. Each cursor of a .retrieval/.listing tier holds the keys of ALL units before it (`cursor(afterFirst:)`, :410), so a page of p hits costs O(p²); with p = 100,000 that is 5×10⁹ keys. A .selection/.decision cursor holds all REMAINING ids: O(p×N).

Fix:
1. `search` must not build the per-hit cursors (only `searchPage` needs them).
2. `searchPage`: state the cost of the per-hit cursors, or build them with a cost that does not grow as p². Its page size is the client's `first`.
Gate: ScaleBenchmark passes all its limits (as on 2026-12-07); full suite passes. #bug #performance

## Review Findings (2026-12-10 06:37)

> Scope: `review sha main..fix/sjfdn90-hit-cursors` — reviewed the diffs only — lines this change added or modified. 2 file(s) reviewed, 0 not reviewed.

## Review Findings (2026-12-10 06:45)

> Scope: independent reviewer check of 548a3bb (`main..fix/sjfdn90-hit-cursors`) against the intent of the card.

- [x] `Sources/FoundationModelsMetadataRegistry/MetadataSearcher+Query.swift:82` — The cost statement is not correct for a page after the first one. In the retrieval or the listing tier, each cursor after a hit holds `given + units.prefix(count)` (`cursor(afterFirst:)`): the keys of each page before this page AND the keys of the hits of this page up to the hit. Thus the cost is O(p × (g + p)), with g the count of keys of the `after` cursor, not O(p²). Correct the text "the keys of the hits before it" in the `searchPage` doc, and the same text in the `hitPage` doc (`MetadataSearcher+Query.swift:142`, "holds the key of each hit up to it"), so that each names the keys of the pages before too.
- [x] `Tests/FoundationModelsMetadataRegistryTests/SearchPageListTests.swift:45` — The new tests check the cursor after each hit only for the retrieval tier (`login`) and the listing tier (`not:archived`), and only on a first page (empty `given`). The card requires the cursors to stay the same in each tier. Add a test of the cursor after each hit for the selection or the decision tier (`SearchCursor.Place.remaining`, with the model-tier fakes of `QuerySearchModelTierTests` / `DecisionTierTests`), and a test of the cursor after each hit on a page that an `after` cursor opens (non-empty `given`).
- [x] Card gate — ScaleBenchmark passes all its limits (as on 2026-12-07) and the full suite passes: there is no recorded evidence of this on the card. Run it and record the result. (Resolved by the user's gate decision of 2026-12-10, see the comment: the gate is this card's own cause; the full suite passes, the first ScaleBenchmark search is no longer minutes; the rest is ^q9mpt0d.)