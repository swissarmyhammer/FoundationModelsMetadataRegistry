---
assignees:
- claude-code
position_column: todo
position_ordinal: '8280'
title: The search cursor holds the identity of its list
---
Order of the coordinator, 2026-12-08: `search`/`searchGroups` take `list: PageList? = nil` for each call, the fingerprint of `SearchCursor` includes `list.key`, and a mismatch is a `CodedError` with the code of `PageError.invalidCursor`. Kanban passes `PageList("searchTasks", parts: [boardKey])`. Send the id to Kanban. #search-consistency