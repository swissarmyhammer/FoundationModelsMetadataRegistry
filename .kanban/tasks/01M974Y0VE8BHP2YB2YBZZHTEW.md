---
comments:
- actor: claude-code
  id: 01m98nfn49j7exh0ss9d3ndg6v
  text: |-
    ### Result — done
    - Measured (`Benchmarks/Results/2026-12-07-journal`, 100,000 items, load 12.6 at start, 52.4 at end, 30 cores): start with 0 / 1,000 / 4,096 / 16,000 journal entries = 0.71 / 4.55 / 10.0 / 28.9 s. 117,551 journal bytes for each turn of 20 items. Snapshot 662 MiB, 1.1 s.
    - The old limit of 4,096 entries broke the start limit of 5 s (10.0 s).
    - Decision of the coordinator (swissarmyhammer-92): entries 4,096 -> 1,000 (the largest measured journal with a start below 5 s; 4.55 s, a margin of 9 % under load). 64 MiB -> a cut when the journal is larger than the snapshot (the bytes do not make a start long: the 0 row had ~300 MiB of vectors in the journal and started in 0.71 s).
    - The limits are on `CatalogPersistence`; `@_spi(Measurement) init(folder:embeddingModelID:maximumJournalEntries:cutsAJournalLargerThanTheSnapshot:)` is for the benchmark only. Tests: `theJournalLimitOfEntriesIsTheMeasuredOne`, `aJournalAboveItsLimitOfEntriesIsCutByANewSnapshot`, `aJournalLargerThanTheSnapshotIsCutByANewSnapshot`. 424 tests pass.
    - Review: 2 rounds; 8 findings in ScaleBenchmark fixed; 1 left with no change (the named constant `JournalPlan.entryCounts` itself).
    - The turns of a normal hour have no source: no number for the hour.
    - Next: the replay cost of 35 to 77 ms for each record (new card).
  timestamp: 2026-12-07T16:30:40.265965+00:00
position_column: done
position_ordinal: ce80
title: The limits of the journal have a measured source
---
## Context

`CatalogStore` has `maximumJournalEntries = 4_096` and `maximumJournalBytes = 64 MiB`. Above one of them, a save writes a new snapshot of the full catalog. The numbers came with commit c94bb8e (2026-11-19). The code says only that the count of entries bounds the time of a load. No measurement, constraint or decision gives the two numbers, and the rule of `QUERY.md`, "Numbers", needs one.

A snapshot is written in full each time: 662 MiB for 100,000 items in the scale benchmark. It goes to a temporary file in pieces of 4 MiB (also a number with no source), and a rename puts it in place. It runs on a background queue.

## Measure

With the scale benchmark (100,000 items), on a quiet computer:

- The time of a load with a journal of 0, 1,000, 4,096 and 16,000 changed entries. The limit of the start is 5 s.
- The time and the bytes of one snapshot.
- The bytes that one hour of a usual session writes (one update of 20 items for each turn), for each limit.

## Done when

- The limit of entries comes from the measured time of a load and the 5 s limit of the start, or a relation to the size of the catalog replaces it.
- The code names the source, and a test holds it. No change of the code before the measurement. #search-consistency