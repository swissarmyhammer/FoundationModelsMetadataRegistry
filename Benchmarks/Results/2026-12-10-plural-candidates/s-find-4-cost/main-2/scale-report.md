# Scale benchmark: 100000 items

Date: 2026-12-10T17:33:58Z
Machine: 30 cores, 96 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 196.5 ms | 300 ms | pass |
| update of 20 items (max of 10) | 5.6 ms | 100 ms | pass |
| start from the stored catalog | 795.3 ms | 5000 ms | pass |
| search, median | 152.0 ms | | |
| update of 20 items, median | 5.1 ms | | |
| removal of 20 items | 2.6 ms | | |
| search with `not:archived`, a key of the item, median | 61.6 ms | | |
| search with `not:archived`, a key of the parent, median | 64.9 ms | | |
| save after an update of 20 items, median (background) | 123.9 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 4659 ms | | |
| first snapshot after the build (background) | 331 ms | | |
| first search after the start | 159.6 ms | | |
| resident memory after the start (fresh process) | 1755 MiB | | |
| resident memory after the build (build process) | 1606 MiB | | |
| stored catalog | 668 MiB | | |

## `canSeeTarget`

100000 items, each with a reference to one of 100 parents. Median of 10 searches. "Hides half" hides each parent with an even last digit.

| Search | `canSeeTarget` nil | sees all | hides half |
|---|---:|---:|---:|
| `text`, limit 10 | 2.3 ms | 2.2 ms | 2.2 ms |
| `text not:archived`, limit 10 | 62.0 ms | 67.1 ms | 57.9 ms |
| `text`, limit = catalog size | 98.6 ms | 104.9 ms | 103.6 ms |

## Journal

The store of this section has no journal limit and no cut at the size of the snapshot. Each update is one turn: 19 new chunks and one changed chunk. The start runs in a fresh process. Snapshot: 363 MiB. Save of one update (journal record), median: 133.0 ms.

| Journal entries | Updates | Journal bytes | Start | Items with a vector after the start |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 729 ms | 100000 |
| 1000 | 50 | 5844139 | 971 ms | 100950 |
| 4096 | 205 | 24146524 | 1718 ms | 103891 |
| 16000 | 801 | 94341122 | 4472 ms | 115199 |

Journal bytes for each update of 20 items: 117779.

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 153.3 ms | 100000 |
| `anhajo` | 152.0 ms | 100000 |
| `tecrefi` | 151.5 ms | 100000 |
| `exguindro orvine` | 151.2 ms | 100000 |
| `unan orexte` | 149.7 ms | 100000 |
| `isbriatin habrigu` | 148.9 ms | 100000 |
| `ingu stozo haexmi` | 156.8 ms | 100000 |
| `elzolozo unhakaat nezo` | 156.9 ms | 100000 |
| `hainzozo unan isel` | 148.6 ms | 100000 |
| `nerure uninnede vimika kaelor` | 150.9 ms | 100000 |
| `logu inatha zoatpa ha` | 158.5 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 157.5 ms | 100000 |
| `ishapla` | 151.2 ms | 100000 |
| `habriguJo failed` | 196.5 ms | 100000 |

Result: pass
