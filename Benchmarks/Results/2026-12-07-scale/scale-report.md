# Scale benchmark: 100000 items

Date: 2026-12-07T15:56:14Z
Machine: 30 cores, 96 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 170.7 ms | 300 ms | pass |
| update of 20 items (max of 10) | 6.0 ms | 100 ms | pass |
| start from the stored catalog | 944.7 ms | 5000 ms | pass |
| search, median | 88.2 ms | | |
| update of 20 items, median | 5.5 ms | | |
| removal of 20 items | 2.8 ms | | |
| search with `not:archived`, a key of the item, median | 48.9 ms | | |
| search with `not:archived`, a key of the parent, median | 51.7 ms | | |
| save after an update of 20 items, median (background) | 153.2 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 5257 ms | | |
| first snapshot after the build (background) | 1194 ms | | |
| first search after the start | 101.0 ms | | |
| resident memory after the start (fresh process) | 1450 MiB | | |
| resident memory after the build (build process) | 1580 MiB | | |
| stored catalog | 662 MiB | | |

## `canSeeTarget`

100000 items, each with a reference to one of 100 parents. Median of 10 searches. "Hides half" hides each parent with an even last digit.

| Search | `canSeeTarget` nil | sees all | hides half |
|---|---:|---:|---:|
| `text`, limit 10 | 1.7 ms | 1.7 ms | 1.7 ms |
| `text not:archived`, limit 10 | 49.7 ms | 57.1 ms | 43.2 ms |
| `text`, limit = catalog size | 39.5 ms | 44.5 ms | 43.4 ms |

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 87.2 ms | 100000 |
| `anhajo` | 83.1 ms | 100000 |
| `tecrefi` | 83.8 ms | 100000 |
| `exguindro orvine` | 82.5 ms | 100000 |
| `unan orexte` | 87.2 ms | 100000 |
| `isbriatin habrigu` | 90.8 ms | 100000 |
| `ingu stozo haexmi` | 81.2 ms | 100000 |
| `elzolozo unhakaat nezo` | 88.2 ms | 100000 |
| `hainzozo unan isel` | 89.0 ms | 100000 |
| `nerure uninnede vimika kaelor` | 87.5 ms | 100000 |
| `logu inatha zoatpa ha` | 114.1 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 95.7 ms | 100000 |
| `ishapla` | 96.4 ms | 100000 |
| `habriguJo failed` | 170.7 ms | 100000 |

Result: pass
