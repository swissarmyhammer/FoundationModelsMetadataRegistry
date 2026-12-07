# Scale benchmark: 100000 items

Date: 2026-12-07T16:14:10Z
Machine: 30 cores, 96 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 146.1 ms | 300 ms | pass |
| update of 20 items (max of 10) | 5.5 ms | 100 ms | pass |
| start from the stored catalog | 866.8 ms | 5000 ms | pass |
| search, median | 80.9 ms | | |
| update of 20 items, median | 5.1 ms | | |
| removal of 20 items | 2.8 ms | | |
| search with `not:archived`, a key of the item, median | 47.9 ms | | |
| search with `not:archived`, a key of the parent, median | 50.8 ms | | |
| save after an update of 20 items, median (background) | 144.2 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 5149 ms | | |
| first snapshot after the build (background) | 1136 ms | | |
| first search after the start | 88.2 ms | | |
| resident memory after the start (fresh process) | 1452 MiB | | |
| resident memory after the build (build process) | 1592 MiB | | |
| stored catalog | 662 MiB | | |

## `canSeeTarget`

100000 items, each with a reference to one of 100 parents. Median of 10 searches. "Hides half" hides each parent with an even last digit.

| Search | `canSeeTarget` nil | sees all | hides half |
|---|---:|---:|---:|
| `text`, limit 10 | 1.8 ms | 1.8 ms | 1.7 ms |
| `text not:archived`, limit 10 | 48.3 ms | 53.3 ms | 43.2 ms |
| `text`, limit = catalog size | 39.4 ms | 44.7 ms | 43.5 ms |

## Journal

The store of this section has no journal limit. Each update is one turn: 19 new chunks and one changed chunk. The start runs in a fresh process. Snapshot: 363 MiB. Save of one update (journal record), median: 190.7 ms.

| Journal entries | Updates | Journal bytes | Start | Items after the start |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 710 ms | 100000 |
| 1000 | 50 | 5843018 | 4550 ms | 100950 |
| 4096 | 205 | 24055803 | 10018 ms | 103891 |
| 16000 | 801 | 94157976 | 28852 ms | 115199 |

Journal bytes for each update of 20 items: 117551.

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 83.0 ms | 100000 |
| `anhajo` | 79.7 ms | 100000 |
| `tecrefi` | 77.3 ms | 100000 |
| `exguindro orvine` | 77.6 ms | 100000 |
| `unan orexte` | 80.3 ms | 100000 |
| `isbriatin habrigu` | 85.6 ms | 100000 |
| `ingu stozo haexmi` | 78.1 ms | 100000 |
| `elzolozo unhakaat nezo` | 80.8 ms | 100000 |
| `hainzozo unan isel` | 82.3 ms | 100000 |
| `nerure uninnede vimika kaelor` | 80.9 ms | 100000 |
| `logu inatha zoatpa ha` | 108.1 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 83.9 ms | 100000 |
| `ishapla` | 74.3 ms | 100000 |
| `habriguJo failed` | 146.1 ms | 100000 |

Result: pass
