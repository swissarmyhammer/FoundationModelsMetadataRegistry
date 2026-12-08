---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9annrbx9n0q801vgdzzhf2z
  text: |-
    ### commit — changed
    - evidence: on main at 1c5f597 (0c48075 feat, 1c5f597 uses Trash.searchCorrective of Extras 418e1fd). 459 tests pass. Review: 0 findings. The coordinator said merge when green (2026-12-08).
    - next: done. Rules gets the init and the error channel.
  timestamp: 2026-12-08T11:12:29.053090+00:00
position_column: done
position_ordinal: d480
title: A search that asks for the Trash is refused with the shared corrective
---
Decision of the coordinator (swissarmyhammer-92, 2026-12-07), from the design of Extras (doc 201f780, answer 11): the Trash is a list, not a search; a package gives only live items to the index.

- `nouns: String? = nil` on each MetadataSearcher initializer that is not deprecated: the plural of the catalog.
- With a plural, `search`/`searchGroups` whose query or filter asks for the Trash (each term on `trashed` except a plain `not:trashed`) throws `SearchQueryError` with `.trashIsAList(corrective:)` = `Trash.searchCorrective(nouns:)` of Extras.
- With no plural: `SearchPage.namesTrash` / `SearchGroupPage.namesTrash`.
- A list filter (`matches`) is never refused. QUERY.md, CHANGELOG. No change of the stored format.
- Branch `search-refuses-trash`. Open: the Extras id of `Trash.searchCorrective(nouns:)` (a local copy of its text until then); the merge order (after Kanban moves, or at once). #search-consistency