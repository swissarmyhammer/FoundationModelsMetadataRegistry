---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9ba272zdvfgy1ryv5rejbt2
  text: 'Final form sent to the coordinator (design only, no build until release). Root field of sah served by Multitool: `search(query!, first, nouns, after): SearchResult { sections, unknownKeys }`; `SearchSection { noun, rows, nextCursor, total, error }`; one shared `SearchRow { id, noun, title, snippet, matchedKeys }` in Extras; each noun''s search page adds `rows` and `total`. Registry part: `SearchHit.row(noun:)`, total on searchPage, public `SearchQuery.asksForTrash`. Multitool facts: main 03947284 (stitched schema in one process, root fields at the same time, an error nulls only its group, no shared item type).'
  timestamp: 2026-12-08T17:08:48.863690+00:00
- actor: claude-code
  id: 01m9ba6p42pqery07yrq571sn6
  text: |-
    Released by the coordinator in 4 parts (1 Extras types + registry row/total/asksForTrash; 2 each package's search page gives rows + total with its step 3; 3 Multitool root field after M5, card 01M9BA34NB12KJP74VZ6976387; 4 TestudoApp sections UI after step 5). Change: total is NULLABLE (Multitool: files and web search cannot count with no extra work).
    TestudoApp facts: settings (SettingsSearch.swift:234) and CommandEntity (:104) are in-process searchers; the toolbar box shows sessions from `sah` GraphQL SearchSessions plus a local ClientTranscriptIndex of other agents, merged by rank in TranscriptSearchFusion (TranscriptSearch.swift:457-490). Fixed section order today: "In This Folder", "Other Folders", "Other Agents" (TranscriptSearchView.swift:41-69). No "more" row: the next page loads at the last row; page size 20. In the new form "Other Agents" is its own section: no merge by rank.
  timestamp: 2026-12-08T17:11:15.330585+00:00
- actor: claude-code
  id: 01m9banhj3ekjwj2ppnhgj60bw
  text: 'Extras agreed part 1: SearchRow, SearchSection, SectionError, SearchResult as Swift structs + one SDL/Graphiti generator, first (after its current lane). The search page total is the shared nullable `Page.total`, on Extras branch page-total, later (golden window with ModelOperationName). Registry: `SearchHit.row(noun:)` waits for the types; searchPage total waits for Page.total; `SearchQuery.asksForTrash` can go now.'
  timestamp: 2026-12-08T17:19:22.179554+00:00
- actor: claude-code
  id: 01m9bcd8j2kqhm5a49mthbb1jy
  text: 'Registry part 1, step 1: main 7dcd617 `SearchQuery.asksForTrash` (public; the rule of the searcher refusal). 488 tests pass; review 0 findings. Left: `SearchHit.row(noun:)` (waits for Extras types), searchPage total (waits for Extras Page.total).'
  timestamp: 2026-12-08T17:49:47.970414+00:00
- actor: claude-code
  id: 01m9bm1shk4n9z1a6wtfm1cm8h
  text: 'Registry part 1 is complete: 7dcd617 `SearchQuery.asksForTrash`; c9c88a9 `searchPage` gives `Page.total` (and PageError.invalidCursor); 1acf5ae `SearchHit.row(noun:)` (Extras SearchRow 376065e). 500 tests pass; review 0 findings. Parts 2-4 belong to the packages (rows + total with their step 3; Multitool root field after M5; TestudoApp sections UI after step 5).'
  timestamp: 2026-12-08T20:03:20.755803+00:00
position_column: done
position_ordinal: e180
title: 'Design: one search over all nouns for the app (Spotlight sections)'
---
## What
Lead the design of the unified search of the app (user, via the coordinator, 2026-12-08: "like spotlight"): one section for each noun, the order inside a section, no score, a cursor for each section ("more"), no one mixed list.

## Facts (registry code)
- `searchGroups` is one catalog in one process; it groups by PARENT reference, one order and one cursor across groups. It is not the unified search.
- Each noun gives `searchPage` (e747f4b): Page<SearchHit<Item>> with a cursor of its own PageList.

## First design (sent to the coordinator)
The composer parses the query one time, calls each noun's standard `search` field with the same query and `first`, at the same time; sections in a fixed noun order; "more" = the noun's own field with `after`; unknownKeys = the keys that no section knows; an error of one noun stays in its section.

## Waiting
Facts from Multitool (composer, `sah`) and TestudoApp (the search field). Then the final form, and the cards for each package.