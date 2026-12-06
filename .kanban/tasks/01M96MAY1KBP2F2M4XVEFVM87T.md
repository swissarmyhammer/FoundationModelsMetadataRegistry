---
depends_on:
- 01M96MAXJK9D3TR04SPS9ERRV8
position_column: todo
position_ordinal: '8380'
title: 'Search 4: documents and the version of the package'
---
## Context

Decision of the user (2026-12-06): search is general. FoundationModelsMetadataRegistry has the one query syntax and the one search, and it works the same for each noun. No noun has a query parser, a key list or a filter of its own. The purpose of a general metadata registry is that search does not work differently for each noun.

The metadata of an item is general: its YAML metadata (each key and value), `name`, `description`, `tags`, and the dates `created` and `updated`. A `key:value` term of a query matches the metadata key of the item, whatever the noun is. A noun adds nothing to the syntax: it only gives the metadata of its items to the registry.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md` (TestudoApp, newest `main`). Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no metadata work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

- README and plan.md: the metadata of an item, the query syntax with one table, the default query of a catalog, the grouping, and the sentence that no noun has a parser or a filter of its own.
- A changes entry: the new API, and that the persistence format has a new version.
- A new version tag, with the approval of the user of the session.

## Tests

- The example of the README is a test that compiles and runs.