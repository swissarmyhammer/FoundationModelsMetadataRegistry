---
depends_on:
- 01M96MAWY6FJC99Y33MYYD7RTT
position_column: todo
position_ordinal: '8180'
title: 'Search 2: the general query parser'
---
## Context

Decision of the user (2026-12-06): the query syntax of a search and the fields `name`, `description` and `tags` are general concepts. They belong in FoundationModelsMetadataRegistry, not in the code of one noun. Today only the session search has a query syntax: Multitool parses it (`Capabilities/Sessions/SessionSearchQueryParser.swift`, `SessionSearchQuery.swift`), and ACPAgent filters the matches after the ranking (`Search/TranscriptSearchFilter.swift`). The registry has only `search(intent:limit:)` and reads each item as one opaque text (`SearchableMetadata.renderBlock()`). Skills, agents, rules and kanban tasks give the raw text to it.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md`. Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no declared field work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

A public type `SearchQuery` and its parser, moved from the session parser of Multitool with the same rules and its tests.

- `word`: a plain word, in the ranking text.
- `"two words"`: a phrase. A quote with no closing quote makes a phrase to the end.
- `-word`, `-"two words"`: an exclusion. A lone `-` is ignored.
- `#<tag>`: the items with the tag.
- `<key>:<value>`: a field token. The general keys are `name`, `description`, `tag`, `after`, `before` (`YYYY-MM-DD`, the day starts at midnight of the time zone of the parse). A caller gives the list of the keys of its domain (for example `agent`, `folder`, `from`, `is`, `layer`); the parser gives each one back as a domain token and does not interpret it. A key that is in neither list is a plain word.
- The keys are in any letter case. A token in quotes is a phrase, not a token.
- `rankingText` is the plain words. A query with tokens and no words is valid.
- A wrong value of a general token (for example a date) is a typed error with the token and the reason.

## Tests

- Port each test of `SessionSearchQueryParser` of Multitool that is for a general rule.
- A domain key list: a declared key is a domain token, a key that is not declared is a word. #search-consistency