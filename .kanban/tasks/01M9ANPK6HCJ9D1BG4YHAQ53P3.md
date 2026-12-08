---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9azq63zecyzyvmn1qpq2w5k
  text: |-
    ### commit — changed
    - evidence: main 136be3b feat: a search cursor holds the identity of its list. 473 tests pass. Review: working 0 findings; file review findings fixed (encode failure asserts and logs; shared searcher helper; list paging round trip).
    - next: Kanban pins 136be3b.
  timestamp: 2026-12-08T14:08:01.663411+00:00
position_column: done
position_ordinal: d880
title: The search cursor holds the identity of its list
---
Order of the coordinator, 2026-12-08: `search`/`searchGroups` take `list: PageList? = nil` for each call, the fingerprint of `SearchCursor` includes `list.key`, and a mismatch is a `CodedError` with the code of `PageError.invalidCursor`. Kanban passes `PageList("searchTasks", parts: [boardKey])`. Send the id to Kanban. #search-consistency