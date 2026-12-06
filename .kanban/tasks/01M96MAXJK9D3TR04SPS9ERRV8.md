---
comments:
- actor: claude-code
  id: 01m96rz31vepvkjgwwm52h0kxe
  text: |-
    ### review — findings
    - evidence: `review working` on the code of commit 3bb2ab5, 62 files, 18 findings. Fixed in the working tree: 8 weak cosine assertions that pass for `nil` (and 2 more of the same form), 2 force unwraps in ScaleBenchmark, 6 numbers with no name, 1 wrong parameter name in a doc comment, and the example comments that promise a score.
    - decision: the examples print no score, because a search result is an order and has no score. The comments now say this.
    - next: the full test run, the builds of Examples and Benchmarks, then the commit. The same commit makes the meaning of `@x`, `#x` and `key:value` independent of the catalog and adds `unknownKeys` to the pages.
  timestamp: 2026-12-06T22:53:02.907901+00:00
- actor: claude-code
  id: 01m96vgkh96b0cnynndkct127q
  text: |-
    ### implement, test, commit: done
    - evidence: 3bb2ab5 (the search), f7e1b93 (the fixes of the 18 review findings, and the new query rule), f762255 (the default query for one item, and the cursor text). `swift test` at dab9a82: 335 tests in 32 suites pass. `swift build --build-tests` of Examples and Benchmarks on `main`: exit 0.
    - not done: the review did not run again on f7e1b93 and f762255. The real-model integration tests did not run.
    - next: Search 5 and Search 6.
  timestamp: 2026-12-06T23:37:33.993594+00:00
depends_on:
- 01M96MAX9ZRWT4NHCE80AMQHHT
position_column: done
position_ordinal: c980
title: 'Search 3: the one search applies the query'
---
## Context

Decision of the user (2026-12-06): search is general. FoundationModelsMetadataRegistry has the one query syntax and the one search, and it works the same for each noun. No noun has a query parser, a key list or a filter of its own. The purpose of a general metadata registry is that search does not work differently for each noun.

The metadata of an item is general: its YAML metadata (each key and value), `name`, `description`, `tags`, and the dates `created` and `updated`. A `key:value` term of a query matches the metadata key of the item, whatever the noun is. A noun adds nothing to the syntax: it only gives the metadata of its items to the registry.

The contract is the section "The search" of `TestudoApp/features/catalog-contract.md` (TestudoApp, newest `main`). Read it before you start.

General rules: no caller breaks; `search(intent:limit:)` and an item with no metadata work as before. Make each test deterministic. Write file content in ASD-STE100 Simplified Technical English.

## What

`MetadataSearcher.search(query: SearchQuery, limit:, cursor:, visible:)`, beside `search(intent:limit:)`, which stays and has the same result as before.

- Each field term applies to the metadata of the items, inside the search and before the limit cuts the matches, so a page is full when enough items pass. No caller filters after the search.
- The expression tree of the query (and, or, not, groups) applies as a whole.
- A cross reference term `@x` matches an item when one of its references has the id `x` or the moniker `x` (no letter case for a moniker). When `x` names more than one item, the search matches each of them; say in the design if a caller needs to know that.
- The same expression can be used with no ranking text and with no index, as a test of one item: the board uses it for its change feed and its history. Give a function for that.
- A field term whose key no item of the catalog has becomes a plain word of the ranking text.
- A phrase and an exclusion compare the tokens of the indexed text (the tokenizer of the ranker; a phrase passes when its tokens are one after the other).
- A catalog can have a default query, as data, which applies when the query does not name its key. Example: `not:archived`, so the archived items show only for `is:archived`. This is the general form of a default; it is not code of a noun.
- `visible:` is an optional set or test of ids for access (what a viewer can see). Access is not a part of the query syntax.
- A query with no ranking text lists the items that pass by `updated`, newest first; items with no date come last, by id.
- The cost: metadata terms first, then phrases and exclusions only for an item that passed.
- Paging: a cursor for the next page, with a stable order.
- An option groups the matches by `parent`, with the number of hits and the best hits of each group, because a search of chunks gives its result for each parent item.

## Tests

- Each term alone and together, with a keyword-only searcher (no embedder), so the test is deterministic.
- The limit applies after the filter.
- The default query, and a query that names its key.
- The grouping by `parent`.
- `search(intent:limit:)` gives the same matches as before, for a fixed catalog.
## No scores (decision of the user, 2026-12-06)

'we should NOT return scores from metadata registry - it's just a temptation to put meaning into a value that is only useful for ranking'. The public result of a search is the items in their order, each with its snippet and ranges, and the cursor. A match has no public score, no signal values and no probability. Remove them from the public `Match` type (also the probability of the decision tier: the tier gives the items that it selects, in order). Scores stay internal; a test or a benchmark reads them through a test-only or diagnostic path that is not part of the result. List each caller in the workspace that reads a score today and send the list to the coordinator.
