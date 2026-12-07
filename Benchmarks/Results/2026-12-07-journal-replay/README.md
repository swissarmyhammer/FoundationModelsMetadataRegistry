# Scale benchmark run of 2026-12-07: the journal after the replay correction

This folder has the result of one run of the `ScaleBenchmark` executable after the
correction of the journal replay. It is the source of the journal limit of entries of
`CatalogPersistence` (plan.md, decision #10, "Files").

## The correction

A start replayed each journal record on a copy of the whole index, so a record cost in
proportion to the catalog. A profile of one start with 205 records at 100,000 items
(commit `504688b`) showed that approximately 66 % of the start copied the entries of the
index and destroyed the old index after each record. A record is now applied in place,
after each check that can fail.

## Command

The run used one of the three build slots of the machine:

```sh
swift run -c release --package-path Benchmarks ScaleBenchmark Benchmarks/Results/2026-12-07-journal-replay
```

## The load of the machine

Machine: 30 cores, 96 GiB. Load average (1, 5 and 15 minutes):

| When | 1 min | 5 min | 15 min |
|---|---:|---:|---:|
| start (10:47:10) | 15.6 | 16.2 | 20.8 |
| end (10:50:52) | 13.7 | 14.0 | 18.7 |

## The journal

Each update is one turn of a session: 19 new chunks and one changed chunk, so 20 entries
and one journal record. "Before" is the run of the profile (10:41, at a load of 20.6 to
14.4) with the code of `504688b`; its 4,096 row ran with `sample` attached.

| Journal entries | Records | Journal bytes | Start before | Start after |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 0.77 s | 0.73 s |
| 1,000 | 50 | 5.8 MB | 1.77 s | 1.18 s |
| 4,096 | 205 | 24.1 MB | 6.90 s | 2.24 s |
| 16,000 | 801 | 94.3 MB | 20.9 s | 7.41 s |

- A record now costs approximately 8 ms (8.9, 7.4 and 8.3 ms at 50, 205 and 801 records):
  a fixed cost for each record of 20 entries, not a cost of the catalog.
- The start still grows with the journal, so a limit protects the start limit of 5 s.
  4,096 entries is the largest measured journal with a start below 5 s (2.24 s, a margin
  of 55 %), and it is the limit. 16,000 entries (7.41 s) is above the start limit.
- Each cut writes a snapshot of the whole catalog (662 MiB at 100,000 items), so 4,096
  makes four times fewer cuts than 1,000.
- The limit holds for the measured replay cost: approximately 8 ms for each record of 20
  entries at 100,000 items. Measure it again when the size of a record or the replay
  changes.
