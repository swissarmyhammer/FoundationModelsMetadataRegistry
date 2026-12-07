---
position_column: todo
position_ordinal: 8a80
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