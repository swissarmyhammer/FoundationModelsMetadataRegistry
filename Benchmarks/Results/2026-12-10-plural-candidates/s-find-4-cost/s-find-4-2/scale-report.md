# Scale benchmark: 100000 items

Date: 2026-12-10T17:41:39Z
Machine: 30 cores, 96 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 192.7 ms | 300 ms | pass |
| update of 20 items (max of 10) | 5.2 ms | 100 ms | pass |
| start from the stored catalog | 793.8 ms | 5000 ms | pass |
| search, median | 155.8 ms | | |
| update of 20 items, median | 4.8 ms | | |
| removal of 20 items | 2.4 ms | | |
| search with `not:archived`, a key of the item, median | 61.3 ms | | |
| search with `not:archived`, a key of the parent, median | 64.5 ms | | |
| save after an update of 20 items, median (background) | 121.0 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 4705 ms | | |
| first snapshot after the build (background) | 377 ms | | |
| first search after the start | 161.3 ms | | |
| resident memory after the start (fresh process) | 1740 MiB | | |
| resident memory after the build (build process) | 1606 MiB | | |
| stored catalog | 668 MiB | | |

## `canSeeTarget`

100000 items, each with a reference to one of 100 parents. Median of 10 searches. "Hides half" hides each parent with an even last digit.

| Search | `canSeeTarget` nil | sees all | hides half |
|---|---:|---:|---:|
| `text`, limit 10 | 2.3 ms | 2.1 ms | 2.1 ms |
| `text not:archived`, limit 10 | 61.3 ms | 67.7 ms | 58.0 ms |
| `text`, limit = catalog size | 95.4 ms | 102.8 ms | 102.6 ms |

## Journal

The store of this section has no journal limit and no cut at the size of the snapshot. Each update is one turn: 19 new chunks and one changed chunk. The start runs in a fresh process. Snapshot: 363 MiB. Save of one update (journal record), median: 133.1 ms.

| Journal entries | Updates | Journal bytes | Start | Items with a vector after the start |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 738 ms | 100000 |
| 1000 | 50 | 5844139 | 968 ms | 100950 |
| 4096 | 205 | 24146524 | 1681 ms | 103891 |
| 16000 | 801 | 94341122 | 4467 ms | 115199 |

Journal bytes for each update of 20 items: 117779.

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 155.8 ms | 100000 |
| `anhajo` | 151.2 ms | 100000 |
| `tecrefi` | 157.1 ms | 100000 |
| `exguindro orvine` | 154.3 ms | 100000 |
| `unan orexte` | 152.8 ms | 100000 |
| `isbriatin habrigu` | 149.6 ms | 100000 |
| `ingu stozo haexmi` | 149.6 ms | 100000 |
| `elzolozo unhakaat nezo` | 158.2 ms | 100000 |
| `hainzozo unan isel` | 150.4 ms | 100000 |
| `nerure uninnede vimika kaelor` | 157.7 ms | 100000 |
| `logu inatha zoatpa ha` | 160.0 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 159.5 ms | 100000 |
| `ishapla` | 146.6 ms | 100000 |
| `habriguJo failed` | 192.7 ms | 100000 |

Result: pass
