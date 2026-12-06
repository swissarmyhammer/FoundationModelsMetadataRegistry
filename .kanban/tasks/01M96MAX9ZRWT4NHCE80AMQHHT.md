---
comments:
- actor: claude-code
  id: 01m96pj4prfj0fmvapesvrj45w
  text: |-
    ### review — findings, all fixed
    - evidence: `review working` gave 4 findings (the letter case of the word operators, and 3 numbers with no name). All are fixed. The review did not run again after these fixes.
    - evidence: `swift test`, 297 tests in 28 suites pass.
    - next: Search 3
  timestamp: 2026-12-06T22:11:01.464653+00:00
depends_on:
- 01M96MAWY6FJC99Y33MYYD7RTT
position_column: done
position_ordinal: c880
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
| `@<moniker or id>` | A cross reference to any other noun: the items that refer to the item with this moniker or id. |
| `^<id>` | The item with this id; the same as `id:<id>`. |
| `a b`, `a && b`, `a \|\| b`, `!a`, `( )` | The booleans, general for each term: and (also a space), or, not, a group. Also the words `and`, `or`, `not`, if that breaks no plain word search; say your decision. |
| `<key>:<value>` | The items whose metadata `key` has the value. For a text it is a match without letter case; for a list, one value of the list. |
| `after:<date>`, `before:<date>` | A range on `updated`. `created:` and `updated:` take a date, or a range with `..`. The date form is `YYYY-MM-DD`; the day starts at midnight of the time zone of the parse. |
| `is:<key>` | The same as `<key>:true`. `not:<key>` is `<key>:false` or no such key. |

- One syntax (decisions of the user, 2026-12-06: one search syntax; tags and the id are general metadata; `@` is a cross reference to any other noun by its moniker or its id; the booleans are general; the `%column` of the task filter goes away, because a column is `@<column>`). The task filter grammar of FoundationModelsKanban (`Filter/FilterParser.swift`, `FilterExpr.swift`) and of the Rust `sah` tool (`swissarmyhammer/crates/swissarmyhammer-filter-expr`) are sources for the booleans; read them. There are NO old forms and no aliases of the syntax (decision of the user: 'we don't need any old forms, there is nothing to be compatible with'). `%column`, `~type` and `$project` are not in the parser: a column and a project are `@<moniker>`, and a type is `type:<value>`.
- `-term` and `!term` are the same exclusion.
- The parser gives an expression tree, not a flat list.
- The parser keeps each `key:value` term as a field term. The search decides later: a key that no item of the catalog has is a plain word again (so `http://x` and `error: text` still work).
- The keys are in any letter case. A term in quotes is a phrase, not a field term.
- `rankingText` is the plain words. A query with field terms and no words is valid.
- A wrong date is a typed error with the term and the reason.

## Tests

- Port each test of `SessionSearchQueryParser` of Multitool; change only what the table changes.
- Each row of the table.