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
position_column: doing
position_ordinal: '80'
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