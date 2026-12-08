---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m98qbpkmyhvve8r0gq6w27vy
  text: |-
    ### Blocked (2026-12-07) — waits for FoundationModelsACPAgent
    - The removal breaks FoundationModelsACPAgent (origin/main 1fb6df02): `TranscriptSearchIndex.swift:402-404` (`matches(for:)` returns `[Match<TranscriptSearchItem>]` from `searcher.search(intent:limit:)`) and `TranscriptSearchCandidate.swift:26-29` (`Match.score`, `Match.signals`).
    - Kanban, Skills and Multitool have no caller of the old API now (the `score` of Multitool `SessionsGraphSearch.swift` is of its own `SessionSearchMatch`).
    - The move of ACPAgent is part of its step 3. The coordinator (swissarmyhammer-92) says when it is on its `main`; then this card starts. Search again for new callers before the removal.
  timestamp: 2026-12-07T17:03:27.860238+00:00
- actor: claude-code
  id: 01m99dw1v8eh8sn45ynxyvsjnd
  text: |-
    ### Waits for two packages (2026-12-07)
    - The removal is ready on branch `search-7-remove-old-search` (92448b7): 432 tests pass, review 0 findings. The benchmarks still need one build on the branch before the merge.
    - ACPAgent: its lane F (card zjbkcwk) writes the port with no removed API; it sends the id when step 3 is on its main.
    - Multitool: card 01M99DVPYYJ6H6BG244V2A7BGD removes `SessionSearchMatch.score` and `ExternalSessionSearchResult.score` (branch `search-no-score`); it sends the id when that is on its main.
    - Merge when both ids have come.
  timestamp: 2026-12-07T23:36:52.328202+00:00
- actor: claude-code
  id: 01m99n78xs3p1hscz4sw4damaz
  text: 'Multitool done: card 01M99DVPYYJ6H6BG244V2A7BGD is on Multitool main 01a24f9d (the `score` fields are gone). Search 7 now waits only for ACPAgent step 3.'
  timestamp: 2026-12-08T01:45:20.057691+00:00
- actor: claude-code
  id: 01m9b3sxh8p2z5ffg3n952d2g7
  text: |-
    ### commit — changed
    - evidence: main c4c2a82 feat!: remove search(intent:limit:) and the scores of a match. 482 tests pass; the release build of the benchmarks is green with no warning. Review (main..HEAD): 0 findings.
    - Callers checked: no origin/main of a sibling calls the registry search(intent:limit:), Match, Match.score or Match.signals (ACPAgent 7f9fff13, Kanban 719fc3e, Skills 539ca26, Multitool e857860e, and each other). The coordinator also checked the working trees. The only hits are SelectionTier.search(intent:limit:) of Ranker, which stays.
    - No MetadataDiagnostic case added: no `default` was asked for.
  timestamp: 2026-12-08T15:19:25.480685+00:00
depends_on:
- 01M96MAXJK9D3TR04SPS9ERRV8
position_column: done
position_ordinal: db80
title: 'Search 7: remove the old search and the scores of a match'
---
## What

Remove `MetadataSearcher.search(intent:limit:)`, `Match.score`, `Match.signals`, the public initializer of `Match`, and `Match` itself from the public API. They are deprecated since Search 3. A search result has no score (decision of the user, 2026-12-06).

Do this only when each caller uses `search(query:limit:snippetLength:cursor:visible:)`. The siblings follow `main`, so an early removal breaks their build.

The callers at 2026-12-06:

- FoundationModelsACPAgent: `TranscriptSearchCandidate.swift:28-29`, `TranscriptSearchIndex+External.swift:78`, `TranscriptSearchIndex+Search.swift:172,338`, `TranscriptSearchTests.swift:520,545`
- FoundationModelsKanban: `TaskSearch.swift:87-88,119-120`
- FoundationModelsSkills: `SkillSearchAgent.swift:188`
- FoundationModelsMultitool: the test `OperationSearchTests.swift:114`

Search for new callers before the removal.

Also add a `MetadataDiagnostic` case for a model tier that failed, if ACPAgent then has a `default` in its switch (`TranscriptSearchIndex+Catalog.swift:108`). Until then it is only a log record.

## Tests

- The tests of this package read the scores through the internal `matches(intent:limit:)`. They stay.
- Each sibling package builds with the new commit. #search-consistency