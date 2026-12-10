# Scale benchmark: 100000 items

Date: 2026-12-10T17:31:25Z
Machine: 30 cores, 96 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 195.9 ms | 300 ms | pass |
| update of 20 items (max of 10) | 5.2 ms | 100 ms | pass |
| start from the stored catalog | 793.4 ms | 5000 ms | pass |
| search, median | 158.4 ms | | |
| update of 20 items, median | 4.9 ms | | |
| removal of 20 items | 2.4 ms | | |
| search with `not:archived`, a key of the item, median | 61.7 ms | | |
| search with `not:archived`, a key of the parent, median | 64.2 ms | | |
| save after an update of 20 items, median (background) | 123.5 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 4682 ms | | |
| first snapshot after the build (background) | 406 ms | | |
| first search after the start | 162.5 ms | | |
| resident memory after the start (fresh process) | 1747 MiB | | |
| resident memory after the build (build process) | 1606 MiB | | |
| stored catalog | 668 MiB | | |

## `canSeeTarget`

100000 items, each with a reference to one of 100 parents. Median of 10 searches. "Hides half" hides each parent with an even last digit.

| Search | `canSeeTarget` nil | sees all | hides half |
|---|---:|---:|---:|
| `text`, limit 10 | 2.2 ms | 2.3 ms | 2.4 ms |
| `text not:archived`, limit 10 | 61.7 ms | 67.9 ms | 59.6 ms |
| `text`, limit = catalog size | 96.9 ms | 104.0 ms | 102.7 ms |

## Journal

The store of this section has no journal limit and no cut at the size of the snapshot. Each update is one turn: 19 new chunks and one changed chunk. The start runs in a fresh process. Snapshot: 363 MiB. Save of one update (journal record), median: 133.2 ms.

| Journal entries | Updates | Journal bytes | Start | Items with a vector after the start |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 739 ms | 100000 |
| 1000 | 50 | 5844139 | 965 ms | 100950 |
| 4096 | 205 | 24146524 | 1689 ms | 103891 |
| 16000 | 801 | 94341122 | 4451 ms | 115199 |

Journal bytes for each update of 20 items: 117779.

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 158.4 ms | 100000 |
| `anhajo` | 149.1 ms | 100000 |
| `tecrefi` | 159.5 ms | 100000 |
| `exguindro orvine` | 163.8 ms | 100000 |
| `unan orexte` | 169.0 ms | 100000 |
| `isbriatin habrigu` | 156.3 ms | 100000 |
| `ingu stozo haexmi` | 154.5 ms | 100000 |
| `elzolozo unhakaat nezo` | 151.2 ms | 100000 |
| `hainzozo unan isel` | 153.8 ms | 100000 |
| `nerure uninnede vimika kaelor` | 154.2 ms | 100000 |
| `logu inatha zoatpa ha` | 163.9 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 162.3 ms | 100000 |
| `ishapla` | 148.2 ms | 100000 |
| `habriguJo failed` | 195.9 ms | 100000 |

Result: pass
