---
assignees:
- claude-code
position_column: todo
position_ordinal: '8380'
title: A search hit says which keys matched, and a search page gives the count of its hits
---
Asks of FoundationModelsACPAgent (2026-12-08), for the move of the transcript search onto SearchQuery (coordinator decision F4):
- (a) A match on short metadata only (for example the session name) gives a snippet with no marked word. Recommendation: each hit gives `matchedKeys: [String]`, the metadata keys whose short text or test made it pass, so a client shows "matched: name".
- (b) `search` gives no hit count, so a one-session request runs a second `searchGroups` to count. Recommendation: `SearchPage.total` and `SearchGroupPage.total` give the count of the items that pass the query and the filter (the search knows them before it cuts the page); it is not a score.
- (c) is already there: `SearchPage.unknownKeys` / `SearchGroupPage.unknownKeys`.
Wait for the coordinator or the 15 minute rule. Then ACPAgent drops its extra calls. #search-consistency