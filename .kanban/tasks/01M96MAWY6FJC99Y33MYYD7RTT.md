---
position_column: todo
position_ordinal: '80'
title: 'Search 1: an item declares its general fields'
---
## Context

Decision of the user (2026-12-06): the query syntax of a search and the fields `name`, `description` and `tags` are general concepts. They belong in FoundationModelsMetadataRegistry, not in the code of one noun. Today only the session search has a query syntax: Multitool parses it (`Capabilities/Sessions/SessionSearchQueryParser.swift`, `SessionSearchQuery.swift`), and ACPAgent filters the matches after the ranking (`Search/TranscriptSearchFilter.swift`). The registry has only `search(intent:limit:)` and reads each item as one opaque text (`SearchableMetadata.renderBlock()`). Skills, agents, rules and kanban tasks give the raw text to it.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md`. Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no declared field work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

`SearchableMetadata` gets one new requirement with a default, so no domain breaks: the general fields of the item.

- `name: String?`, `description: String?`, `tags: [String]`, `date: Date?` (the date that `after:` and `before:` read), and `facets: [String: [String]]` for the fields of one domain (for example `layer`, `agent`, `folder`, `kind`).
- The default is no field. An item with no field is searched as today, through its block.
- The index stores the fields beside the item. The persistence format gets a new version; a stored catalog of the old version loads with no fields or is built again, by the existing rule for an old format.
- The fields are data for the filter and for the field tokens of task Search 3. They do not change `renderBlock()`, `renderIndexedText(from:)` or `renderEmbeddedText(from:)`.

## Design first

This changes the rule of plan.md section 4 that the package never interprets an item. Write the new rule in plan.md: the block stays opaque, and the declared fields are the only structure that the package reads.

## Tests

- An item with fields and one with none in one catalog.
- A stored catalog keeps the fields over a reload.
- A change of only a field updates the item with no new embed. #search-consistency