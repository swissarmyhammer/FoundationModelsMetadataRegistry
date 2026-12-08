---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9b2e78q9etznz018j4r1b2j
  text: |-
    ### commit — changed
    - evidence: main d498023 feat: a search hit gives its matched keys, and a page gives its total. 482 tests pass (9 new in SearchHitFactsTests). Review working: 0 findings.
    - (a) `SearchHit.matchedKeys: [String]`, sorted: the keys of the passed tests of the query and the filter (not below a not, not `not:key`, not the default query), and the keys of the short texts that a word of the query finds (`id` for the id).
    - (b) `SearchPage.total` / `SearchGroupPage.total`: the count of the matches of this page and each page after it (on the first page, each match). Groups count matches, not groups.
    - next: ACPAgent drops its extra count call.
  timestamp: 2026-12-08T14:55:33.655230+00:00
position_column: done
position_ordinal: da80
title: A search hit says which keys matched, and a search page gives the count of its hits
---
Asks of FoundationModelsACPAgent (2026-12-08), for the move of the transcript search onto SearchQuery (coordinator decision F4):
- (a) A match on short metadata only (for example the session name) gives a snippet with no marked word. Recommendation: each hit gives `matchedKeys: [String]`, the metadata keys whose short text or test made it pass, so a client shows "matched: name".
- (b) `search` gives no hit count, so a one-session request runs a second `searchGroups` to count. Recommendation: `SearchPage.total` and `SearchGroupPage.total` give the count of the items that pass the query and the filter (the search knows them before it cuts the page); it is not a score.
- (c) is already there: `SearchPage.unknownKeys` / `SearchGroupPage.unknownKeys`.
Wait for the coordinator or the 15 minute rule. Then ACPAgent drops its extra calls. #search-consistency