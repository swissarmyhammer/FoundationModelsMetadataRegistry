---
depends_on:
- 01M96MAX9ZRWT4NHCE80AMQHHT
position_column: todo
position_ordinal: '8280'
title: 'Search 3: the search applies the query and the filter'
---
## Context

Decision of the user (2026-12-06): the query syntax of a search and the fields `name`, `description` and `tags` are general concepts. They belong in FoundationModelsMetadataRegistry, not in the code of one noun. Today only the session search has a query syntax: Multitool parses it (`Capabilities/Sessions/SessionSearchQueryParser.swift`, `SessionSearchQuery.swift`), and ACPAgent filters the matches after the ranking (`Search/TranscriptSearchFilter.swift`). The registry has only `search(intent:limit:)` and reads each item as one opaque text (`SearchableMetadata.renderBlock()`). Skills, agents, rules and kanban tasks give the raw text to it.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md`. Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no declared field work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

`MetadataSearcher.search(query: SearchQuery, limit:, filter:)`, beside `search(intent:limit:)`, which stays and has the same result as before.

- The general tokens apply inside the search, before the limit cuts the matches, so the caller does not over-read: `#tag` and `tag:` on `tags`, `name:` and `description:` on those fields, `after:` and `before:` on `date`, a phrase and an exclusion on the tokens of the indexed text (the tokenizer of the ranker; a phrase passes when its tokens are one after the other).
- A facet filter: the caller gives `[key: values]` for its domain tokens, and an item passes when its `facets` have one of the values.
- A caller filter closure stays possible for a rule that the facets cannot say (for example what a viewer can see).
- A query with no ranking text lists the items that pass the filters by `date`, newest first; items with no date come last in the order of their id.
- The cost: cheap filters first (tags, facets, dates), then phrases and exclusions only for an item that passed.
- Paging: the search gives a cursor for the next page, with a stable order.

## Tests

- Each general token alone and together, with a keyword-only searcher (no embedder), so the test is deterministic.
- The limit applies after the filter: a catalog where the first matches do not pass the filter still fills the page.
- `search(intent:limit:)` gives the same matches as before this task, for a fixed catalog. #search-consistency