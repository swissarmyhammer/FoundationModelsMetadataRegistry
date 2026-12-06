---
assignees:
- claude-code
depends_on:
- 01M96MAXJK9D3TR04SPS9ERRV8
position_column: todo
position_ordinal: '8680'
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