---
assignees:
- claude-code
position_column: done
position_ordinal: d780
title: The tool surface of 2026-12-08
---
Decision of the user (2026-12-08), TestudoApp `features/catalog-contract.md` (main 1e06c3fd), "How a tool is offered to a model".

The operations of this package: NONE. FoundationModelsMetadataRegistry is a library. It has no model tool and no GraphQL endpoint, so no operation of it gets a mark (GraphQL, tool, or both).

Work for this package: none on the surface. The `search` tool operations of the other nouns (skills, agents, sessions, files, shell, web and code) and their GraphQL `list(filter:)` fields use the shared parts of this package: the one query syntax (QUERY.md), `MetadataSearcher.search`/`searchGroups`, `SearchQuery.listPage`, `SearchQueryError` (INVALID_QUERY with start/end), `SearchCursorMismatch` (INVALID_CURSOR) and `SearchableSession`. These do not change with the decision. #search-consistency