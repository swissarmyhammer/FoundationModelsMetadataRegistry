---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m99ge8tbsc33sdjskjt2e6qn
  text: |-
    ### Built on branch `list-filter-helper`
    - `SearchQueryError: CodedError` (`SearchQueryError.code = "INVALID_QUERY"`, `message` = `errorDescription`).
    - `SearchQuery.listPage(of:filter:order:request:list:parts:timeZone:parent:canSeeTarget:) throws -> Page<Item>`.
    - The list identity uses a private TODO helper with the Extras format (`filter=<trimmed>`), until `PageList(_:filter:parts:)` is on Extras main.
    - 447 tests pass (one run after the copied module cache was removed; the first run failed on a path-bound module cache of the `cp -c -R` copy, not on the code).
  timestamp: 2026-12-08T00:21:46.443441+00:00
- actor: claude-code
  id: 01m99gh1yvv24v2qexz869ypt9
  text: |-
    ### Pushed: branch `list-filter-helper` at 1d610fb (not on main)
    - Review `review sha 1d610fb`: 0 findings from the diff reviewers; the tool rules could not read the files (they read the parent checkout, where the files are not), so the parent runs `review working` again after the merge.
    - Open before the merge: change the private `pageList` helper into `PageList(_:filter:parts:)` of Extras when its id comes.
  timestamp: 2026-12-08T00:23:17.723149+00:00
- actor: claude-code
  id: 01m99gwqedhj2d5vas6tywpw2b
  text: |-
    ### Result — on main 1d610fb
    - `SearchQueryError: CodedError`, `SearchQueryError.code = "INVALID_QUERY"`, message = `errorDescription`.
    - `SearchQuery.listPage(of:filter:order:request:list:parts:timeZone:parent:canSeeTarget:) throws -> Page<Item>`; the Trash default applies; nil and blank filter are one list.
    - The `PageList` part uses a local helper in the agreed format (`filter=<trimmed>`) until Extras gives `PageList(_:filter:parts:)`; then one small change.
    - 447 tests pass (worktree run on base b6efcb8). Review: `review sha b6efcb8..1d610fb` in the main checkout, 0 findings.
    - Open: switch to the Extras init when its id comes.
  timestamp: 2026-12-08T00:29:40.173673+00:00
- actor: claude-code
  id: 01m99vz8trh4pp128r4kh62rdy
  text: |-
    ### commit — changed
    - evidence: bd9d6ba refactor: the list filter uses PageList(_:filter:parts:) of Extras 418e1fd. The local helper is gone. `swift test`: 447 tests in 47 suites passed. `review working`: 0 findings.
    - next: done.
  timestamp: 2026-12-08T03:43:17.848432+00:00
position_column: done
position_ordinal: d380
title: One query error code and one list-filter helper for each package
---
Order of the coordinator (swissarmyhammer-92), 2026-12-07: each list of each catalog takes a `filter`, and Rules (be7d46b) wrote its own form; Agents, Marketplaces, ACPAgent and Multitool were about to write it again.

- (a) `SearchQueryError` is a `CodedError` of FoundationModelsExtras with ONE code `SearchQueryError.code = "INVALID_QUERY"` and its message.
- (b) ONE helper `SearchQuery.listPage(of:filter:order:request:list:parts:timeZone:parent:canSeeTarget:)`: it parses the filter (a bad one throws (a)), keeps each item that passes `matches(item, defaultQuery: nil, …)` (the Trash default applies), adds the filter to the `PageList` identity in the format agreed with Extras (`"filter=<text trimmed at the ends>"`, no part for nil or blank), and pages with `ListPaging.page`.
- Branch `list-filter-helper`; both only add API. QUERY.md, CHANGELOG, tests. #search-consistency