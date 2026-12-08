---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9azxeg0rqn7zy2v6z9c0kb1
  text: 'Extras AGREED the form (its card ^qaw39hd): a public `Page.init(items:nextCursor:cursors:unknownKeys:)`, `cursors` required, a precondition that the counts are equal, `unknownKeys` default []. Extras sends the main id; this card starts after it lands.'
  timestamp: 2026-12-08T14:11:26.848232+00:00
- actor: claude-code
  id: 01m9b2q6t2zm8qdehv0q7fjz6v
  text: 'Extras main c92d66f (now cd1567f) has the public `Page.init(items:nextCursor:cursors:unknownKeys:)`: cursors required, one for each item, a precondition on the counts, unknownKeys default []. Unblocked. Start after Search 7 merges: move the Extras pin to cd1567f or later.'
  timestamp: 2026-12-08T15:00:28.098726+00:00
- actor: claude-code
  id: 01m9b9apqskjqc0n9z70r7b6hg
  text: |-
    ### commit — changed
    - evidence: main e747f4b feat: searchPage gives a search as the standard Page of Extras; d13c18c (review fix: no duplicate list-cursor test). 488 tests pass on Extras 5779b00 (needs Extras c92d66f or later for the public Page.init).
    - Form: `searchPage(query:filter:first:after:list:snippet:visible:canSeeTarget:) -> Page<SearchHit<Item>>`; `page.map(\.item)` gives Page<Item>. It takes first/after, not PageRequest, because PageRequest throws for a text that is not an Extras PageCursor. A text that is not a search cursor, or a cursor of another query/filter/list: SearchCursorMismatch (INVALID_CURSOR). first below 1: PageError.pageSizeBelowOne. A cursor after each hit, so cursor(afterShowing:) works.
    - Worktree removed (LOW DISK order).
  timestamp: 2026-12-08T16:55:58.457999+00:00
position_column: done
position_ordinal: dc80
title: 'searchPage: a search as the standard Page of Extras'
---
## What
Add `MetadataSearcher.searchPage(query:filter:request: PageRequest, list: PageList?, ...) -> Page<Item>`: the one form of the group-standard `search` field (`<Noun>Page`: items, nextCursor, unknownKeys). Asked by Marketplaces (its card zps1zz2).

## Design (the 15-minute rule; sent to the coordinator, Extras and Marketplaces at 08:15 CST)
- Extras makes `Page.init(items:nextCursor:cursors:unknownKeys:)` public, with one cursor after each item. This card waits for that Extras main id.
- The hits in order; `nextCursor = next?.description`; a search cursor after each hit, so `cursor(afterShowing:)` works; `unknownKeys` of the search page.
- A cursor text that does not parse, or a cursor of another query, filter, kind or list, throws `SearchCursorMismatch` (INVALID_CURSOR).
- `request.size` is the limit.

## Done when
- Tests: the pages together are the whole result; `cursor(afterShowing:)` resumes after the shown hit; a bad cursor text gives INVALID_CURSOR; unknownKeys.
- QUERY.md and CHANGELOG updated. The main id is sent to Marketplaces and the coordinator.