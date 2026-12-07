# Scale benchmark run of 2026-12-07: the journal

This folder has the result of one run of the `ScaleBenchmark` executable at commit
`d6828f5` with its new journal section. It is the source of the journal limits of
`CatalogPersistence` (plan.md, decision #10, "Files").

## Command

The run used one of the three build slots of the machine:

```sh
swift run -c release --package-path Benchmarks ScaleBenchmark Benchmarks/Results/2026-12-07-journal
```

## The load of the machine

Machine: 30 cores, 96 GiB. Load average (1, 5 and 15 minutes):

| When | 1 min | 5 min | 15 min |
|---|---:|---:|---:|
| start (10:09:40) | 12.6 | 21.9 | 28.9 |
| end (10:14:10) | 52.4 | 41.7 | 36.0 |

The load went up during the run, so the later rows of the journal had more load.

## The journal

The store of the journal section had no journal limit. Each update is one turn of a
session: 19 new chunks and one changed chunk, so 20 entries and one journal record.

| Journal entries | Records | Journal bytes | Start |
|---:|---:|---:|---:|
| 0 | 0 | 0 | 0.71 s |
| 1,000 | 50 | 5.8 MB | 4.55 s |
| 4,096 | 205 | 24.1 MB | 10.0 s |
| 16,000 | 801 | 94.2 MB | 28.9 s |

- The old limit of 4,096 entries let a start take 10.0 s. The start limit is 5 s.
- 1,000 entries is the largest measured journal with a start below 5 s. It becomes the
  limit. Its margin is thin: 4.55 s is 9 % below the limit, under load.
- In this run the first save wrote the snapshot before the vectors, so the 0 row has a
  journal of approximately 300 MiB of vectors and no entries. That start took 0.71 s:
  the bytes of the journal do not make a start long. The cut at a size is thus a
  relation to the catalog (a journal larger than the snapshot), with no fixed number.
- One turn adds 117,551 bytes to the journal.
- A record costs 35 to 77 ms at a start. That is in proportion to the catalog, not to
  the record, and it is the next correction.
