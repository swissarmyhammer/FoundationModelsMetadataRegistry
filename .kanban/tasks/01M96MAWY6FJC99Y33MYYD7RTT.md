---
comments:
- actor: claude-code
  id: 01m96p2y5tmg6w2c1vx23wdfcq
  text: |-
    ### review — findings, all fixed
    - evidence: `review working` gave 3 findings about 2 duplications (the digest helper in `RenderedTextDigests.swift`, the entry mapping in `CatalogStore.swift`). Both are fixed. The review did not run again after these two refactors.
    - evidence: `swift test`, 262 tests in 27 suites pass, with no warning in the files of this package.
    - note: the requirement has the name `searchMetadata`, because Skills has a public property `metadata` of another type. The coordinator accepted this.
    - next: Search 2
  timestamp: 2026-12-06T22:02:43.258280+00:00
position_column: done
position_ordinal: c780
title: 'Search 1: an item gives its metadata'
---
## Context

Decision of the user (2026-12-06): search is general. FoundationModelsMetadataRegistry has the one query syntax and the one search, and it works the same for each noun. No noun has a query parser, a key list or a filter of its own. The purpose of a general metadata registry is that search does not work differently for each noun.

The metadata of an item is general: its YAML metadata (each key and value), `name`, `description`, `tags`, and the dates `created` and `updated`. A `key:value` term of a query matches the metadata key of the item, whatever the noun is. A noun adds nothing to the syntax: it only gives the metadata of its items to the registry.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md` (TestudoApp, newest `main`). Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no metadata work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

`SearchableMetadata` gets one new requirement with a default, so no domain breaks: `metadata`, the general metadata of the item.

- It is a map from a key to one or more values (text, number, true or false, date), as the YAML metadata of a file has it. A domain gives the frontmatter of its item as it is, plus the facts that it has as data (for example the layer or the folder).
- Four keys have a fixed meaning for each noun: `name`, `description`, `tags` (a list), and the dates `created` and `updated`. A domain maps its own names to them (for example the `title` of a session is its `name`).
- The cross references of the item (decisions of the user, 2026-12-06: one search syntax; tags and the id are general metadata; `@` is a cross reference to any other noun by its moniker or its id; the booleans are general; the `%column` of the task filter goes away, because a column is `@<column>`): a list, each with the noun, the id and the moniker of the other item, and an optional role (for example `column`, `assignee`, `project`, `parent`, `marketplace`). `parent` is the reference to the item that this item is a part of (a message of a session). The id of the item itself is general metadata too.
- The default is no metadata. An item with none is searched as today, through its block.
- The index stores the metadata beside the item. The persistence format gets a new version; a stored catalog of the old version is built again or loads with no metadata, by the existing rule for an old format.
- The metadata does not change `renderBlock()`, `renderIndexedText(from:)` or `renderEmbeddedText(from:)`.

## Design first

This changes the rule of plan.md section 4 that the package never interprets an item. Write the new rule in plan.md: the block stays opaque text, and the metadata is the structure that the package reads, the same for each noun.

## Tests

- An item with metadata and one with none in one catalog.
- A stored catalog keeps the metadata over a reload.
- A change of only the metadata updates the item with no new embed.