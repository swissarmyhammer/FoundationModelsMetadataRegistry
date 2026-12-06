---
depends_on:
- 01M96MAXJK9D3TR04SPS9ERRV8
position_column: todo
position_ordinal: '8380'
title: 'Search 4: documents and the version of the package'
---
## Context

Decision of the user (2026-12-06): the query syntax of a search and the fields `name`, `description` and `tags` are general concepts. They belong in FoundationModelsMetadataRegistry, not in the code of one noun. Today only the session search has a query syntax: Multitool parses it (`Capabilities/Sessions/SessionSearchQueryParser.swift`, `SessionSearchQuery.swift`), and ACPAgent filters the matches after the ranking (`Search/TranscriptSearchFilter.swift`). The registry has only `search(intent:limit:)` and reads each item as one opaque text (`SearchableMetadata.renderBlock()`). Skills, agents, rules and kanban tasks give the raw text to it.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md`. Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no declared field work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

- README and plan.md: the general fields, the query syntax with one table, the filter, and how a domain declares its keys and facets.
- A changes entry: the new API, and that the persistence format has a new version.
- A new version tag, with the approval of the user of the session.

## Tests

- The example of the README is a test that compiles and runs. #search-consistency