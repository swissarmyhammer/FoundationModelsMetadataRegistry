---
assignees:
- claude-code
position_column: todo
position_ordinal: '8880'
title: A journal replay costs in proportion to the record, not to the catalog
---
## Why

At 100,000 items one journal record of 20 entries adds 35 to 77 ms to a start (`Benchmarks/Results/2026-12-07-journal`): 0.71 s with no journal, 4.55 s with 50 records, 10.0 s with 205 records. A replay must cost in proportion to the record. The limit of 1,000 entries meets the start limit of 5 s by only 9 % under load.

## Cause (from the code)

`CatalogStore.apply(_:to:)` takes the index by value and does `var index = index` while `readJournal` still holds the old index. The first change of each record thus copies each array of the index (copy on write), with the vector matrix of approximately 300 MiB. `remove`, `store` and `setParts` work in place.

## What

- Confirm the cause with a profile of one start with 205 records.
- Apply a record in place (`inout`), with each check that can fail before the first change, so that a damaged record still leaves the last good state.
- Measure the four rows (0, 1,000, 4,096, 16,000 entries) again. If the start does not grow in a way that matters, the entry limit follows from the new measurement or goes away.

## Done when

- A start with 205 records costs approximately the same as with none, the new result is stored, and the limit and its source follow from it. A test holds that a damaged record leaves the last good state. #search-consistency