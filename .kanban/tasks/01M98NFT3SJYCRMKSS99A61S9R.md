---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m98pxbhenphhhgsfmwbk1ztm
  text: |-
    ### Result — done
    - Profile (one start, 205 records, 504688b): ~66 % of the load thread copied the `entries` array of the index (copy on write in `MetadataIndex.store`) and destroyed the old index after each record. Token work of the records: 779 of 3,349 samples.
    - Correction: `CatalogStore.apply(_:to:)` takes the index `inout`; each check that can fail comes before the first change. Test `aRecordWithAnItemThatDoesNotDecodeChangesNothing`. 425 tests pass. No format change.
    - Measured (`Benchmarks/Results/2026-12-07-journal-replay`, load 15.6 -> 13.7 on 30 cores): start 0.73 / 1.18 / 2.24 / 7.41 s at 0 / 1,000 / 4,096 / 16,000 entries; ~8 ms for each record of 20 entries.
    - Decision of the coordinator (swissarmyhammer-92): limit 4,096 entries (largest measured journal below 5 s; margin 55 %; four times fewer cuts of 662 MiB than 1,000). The code, the test, README.md and the result README say that the value holds for the measured replay cost and must be measured again when the record size or the replay changes.
    - Review: clean (0 findings) on the replay change and on the limit change.
  timestamp: 2026-12-07T16:55:37.774844+00:00
position_column: done
position_ordinal: cf80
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