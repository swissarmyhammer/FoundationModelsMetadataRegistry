# Scale benchmark: 100000 items

Date: 2026-12-07T16:50:52Z
Machine: 30 cores, 96 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 148.8 ms | 300 ms | pass |
| update of 20 items (max of 10) | 5.7 ms | 100 ms | pass |
| start from the stored catalog | 790.2 ms | 5000 ms | pass |
| search, median | 82.3 ms | | |
| update of 20 items, median | 5.3 ms | | |
| removal of 20 items | 3.2 ms | | |
| search with `not:archived`, a key of the item, median | 47.7 ms | | |
| search with `not:archived`, a key of the parent, median | 50.5 ms | | |
| save after an update of 20 items, median (background) | 144.9 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 4898 ms | | |
| first snapshot after the build (background) | 367 ms | | |
| first search after the start | 90.6 ms | | |
| resident memory after the start (fresh process) | 1728 MiB | | |
| resident memory after the build (build process) | 1590 MiB | | |
| stored catalog | 668 MiB | | |

## `canSeeTarget`

100000 items, each with a reference to one of 100 parents. Median of 10 searches. "Hides half" hides each parent with an even last digit.

| Search | `canSeeTarget` nil | sees all | hides half |
|---|---:|---:|---:|
| `text`, limit 10 | 1.6 ms | 1.6 ms | 1.6 ms |
| `text not:archived`, limit 10 | 48.1 ms | 52.6 ms | 41.7 ms |
| `text`, limit = catalog size | 39.3 ms | 45.3 ms | 43.6 ms |

## Journal

The store of this section has no journal limit and no cut at the size of the snapshot. Each update is one turn: 19 new chunks and one changed chunk. The start runs in a fresh process. Snapshot: 363 MiB. Save of one update (journal record), median: 158.1 ms.

| Journal entries | Updates | Journal bytes | Start | Items with a vector after the start |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 733 ms | 100000 |
| 1000 | 50 | 5844139 | 1178 ms | 100950 |
| 4096 | 205 | 24146524 | 2241 ms | 103891 |
| 16000 | 801 | 94334276 | 7410 ms | 115199 |

Journal bytes for each update of 20 items: 117771.

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 84.3 ms | 100000 |
| `anhajo` | 81.1 ms | 100000 |
| `tecrefi` | 78.3 ms | 100000 |
| `exguindro orvine` | 79.4 ms | 100000 |
| `unan orexte` | 86.5 ms | 100000 |
| `isbriatin habrigu` | 82.3 ms | 100000 |
| `ingu stozo haexmi` | 80.7 ms | 100000 |
| `elzolozo unhakaat nezo` | 82.1 ms | 100000 |
| `hainzozo unan isel` | 85.3 ms | 100000 |
| `nerure uninnede vimika kaelor` | 78.7 ms | 100000 |
| `logu inatha zoatpa ha` | 106.2 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 84.6 ms | 100000 |
| `ishapla` | 80.1 ms | 100000 |
| `habriguJo failed` | 148.8 ms | 100000 |

Result: pass
