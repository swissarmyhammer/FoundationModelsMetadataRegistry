---
comments:
- actor: claude-code
  id: 01m98qbk2zy06hsgkevv8ewk30
  text: |-
    ### Result — done
    - QUERY.md is the one definition; `SearchQuerySyntaxTests` reads its tables and its rules and fails on a row that the parser does not have (the document is read in the test) — ed3ab17.
    - One public text: `SearchQuery.syntaxSummary` (for a parameter guide) and `SearchQuery.syntaxGuide` — dab9a82.
    - README, ARCHITECTURE.md and plan.md point to QUERY.md. The README examples are tests: `ReadmeExampleTests`, `ReadmeQueryExampleTests`.
    - CHANGELOG ("Not released"): the new API, and "The stored format has version 3".
    - The tag line is removed: decision of the user (2026-12-07), relayed by the coordinator swissarmyhammer-92: no tag now; tags come as one step for all packages at the end.
    - No code change for this card; nothing to review.
  timestamp: 2026-12-07T17:03:24.255420+00:00
depends_on:
- 01M96MAXJK9D3TR04SPS9ERRV8
position_column: done
position_ordinal: d080
title: 'Search 4: documents and the version of the package'
---
## Context

Decision of the user (2026-12-06): search is general. FoundationModelsMetadataRegistry has the one query syntax and the one search, and it works the same for each noun. No noun has a query parser, a key list or a filter of its own. The purpose of a general metadata registry is that search does not work differently for each noun.

The metadata of an item is general: its YAML metadata (each key and value), `name`, `description`, `tags`, and the dates `created` and `updated`. A `key:value` term of a query matches the metadata key of the item, whatever the noun is. A noun adds nothing to the syntax: it only gives the metadata of its items to the registry.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md` (TestudoApp, newest `main`). Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no metadata work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

- The one place (decision of the user, 2026-12-06: 'let's have the one place where we maintain our filter language on metadata'): `QUERY.md` at the root of this package is the one definition of the query syntax; the coordinator wrote its first form. Keep it true to the parser: each row of its tables has a test, and a test fails when the document names a term that the parser does not have (read the document in the test, or generate the tables from one source; say which).
- One public text of the syntax, short enough for a parameter guide of a tool, that each package uses for its `query` and `filter` parameters (for example the `@Guide` of `search sessions` in FoundationModelsMultitool and the filter description of `GraphQL/SchemaDescription.swift` in FoundationModelsKanban). No package writes its own description of the syntax.
- README, ARCHITECTURE.md and plan.md point to `QUERY.md` and do not repeat the tables.

- README and plan.md: the metadata of an item, the query syntax with one table, the default query of a catalog, the grouping, and the sentence that no noun has a parser or a filter of its own.
- A changes entry: the new API, and that the persistence format has a new version.
- ~~A new version tag~~: removed (2026-12-07). Decision of the user, relayed by the coordinator: no tag now; the tags come as one step for all packages at the end.

## Tests

- The example of the README is a test that compiles and runs.