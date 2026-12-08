---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9be6n3mxcz7f294fe5jwcf8
  text: 'Also in this commit: pass `total: page.total` to `Page.init(items:nextCursor:cursors:unknownKeys:total:)` (Extras main 99f06b8, `total: Int? = nil`); a registry search counts before the cut. Move the Extras pin to 99f06b8 or later. Unified search part 1, registry piece "total from searchPage".'
  timestamp: 2026-12-08T18:21:08.596430+00:00
- actor: claude-code
  id: 01m9bet6qmz7haz2d9eyqnr3x3
  text: |-
    ### commit — changed
    - evidence: main c9c88a9. searchPage throws PageError.invalidCursor (bad text, other query/filter/list) and gives Page.total. Extras pin 99f06b8. 491 tests pass; review 0 findings.
  timestamp: 2026-12-08T18:31:49.236927+00:00
position_column: done
position_ordinal: df80
title: searchPage throws PageError.invalidCursor, not SearchCursorMismatch
---
## What
Rules (2026-12-08): a tool error text must start with the code; SearchCursorMismatch has the code INVALID_CURSOR but its text does not, so Rules maps it to Extras `PageError.invalidCursor`. Make `searchPage` throw `PageError.invalidCursor` itself (the error of each list), so no package maps it. `search` and `searchGroups` keep SearchCursorMismatch.

## Done when
- searchPage: a text that is not a search cursor, and a cursor of another query, filter or list, throw `PageError.invalidCursor`.
- SearchPageListTests expect PageError.invalidCursor; doc and CHANGELOG say it.
- The main id goes to Rules and to each package that uses searchPage.