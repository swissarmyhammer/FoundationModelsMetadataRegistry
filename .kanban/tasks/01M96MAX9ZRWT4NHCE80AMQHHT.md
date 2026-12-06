---
depends_on:
- 01M96MAWY6FJC99Y33MYYD7RTT
position_column: todo
position_ordinal: '8180'
title: 'Search 2: the one query parser'
---
## Context

Decision of the user (2026-12-06): search is general. FoundationModelsMetadataRegistry has the one query syntax and the one search, and it works the same for each noun. No noun has a query parser, a key list or a filter of its own. The purpose of a general metadata registry is that search does not work differently for each noun.

The metadata of an item is general: its YAML metadata (each key and value), `name`, `description`, `tags`, and the dates `created` and `updated`. A `key:value` term of a query matches the metadata key of the item, whatever the noun is. A noun adds nothing to the syntax: it only gives the metadata of its items to the registry.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md` (TestudoApp, newest `main`). Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no metadata work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

A public type `SearchQuery` and its parser. This is the only query parser of the family. Start from the session parser of Multitool (`Capabilities/Sessions/SessionSearchQueryParser.swift`) and its tests, and make each rule general. The parser has no list of keys of a noun and no argument for one.

| Term | Meaning |
|---|---|
| `word` | A plain word, in the ranking text. |
| `"two words"` | A phrase. A quote with no closing quote makes a phrase to the end. |
| `-word`, `-"two words"`, `-key:value` | An exclusion. A lone `-` is ignored. |
| `#<tag>` | The same as `tags:<tag>`. |
| `@<id>` | The item with this id, and the items whose `parent` is this id. |
| `<key>:<value>` | The items whose metadata `key` has the value. For a text it is a match without letter case; for a list, one value of the list. |
| `after:<date>`, `before:<date>` | A range on `updated`. `created:` and `updated:` take a date, or a range with `..`. The date form is `YYYY-MM-DD`; the day starts at midnight of the time zone of the parse. |
| `is:<key>` | The same as `<key>:true`. `not:<key>` is `<key>:false` or no such key. |

- The parser keeps each `key:value` term as a field term. The search decides later: a key that no item of the catalog has is a plain word again (so `http://x` and `error: text` still work).
- The keys are in any letter case. A term in quotes is a phrase, not a field term.
- `rankingText` is the plain words. A query with field terms and no words is valid.
- A wrong date is a typed error with the term and the reason.

## Tests

- Port each test of `SessionSearchQueryParser` of Multitool; change only what the table changes.
- Each row of the table.