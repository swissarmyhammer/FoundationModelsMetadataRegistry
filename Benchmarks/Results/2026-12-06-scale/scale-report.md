# Scale benchmark: 100000 items

Date: 2026-12-07T01:02:47Z
Machine: 18 cores, 128 GiB
Corpus: 100000 chunks of 500 to 2,000 characters (average 1256), vectors of 768 dimensions from a stub embedder.

| Measurement | Value | Limit | Result |
|---|---:|---:|---|
| search, limit = catalog size (max of 14 queries) | 108.9 ms | 300 ms | pass |
| update of 20 items (max of 10) | 8.5 ms | 100 ms | pass |
| start from the stored catalog | 1138.3 ms | 5000 ms | pass |
| search, median | 100.3 ms | | |
| update of 20 items, median | 6.5 ms | | |
| removal of 20 items | 3.5 ms | | |
| save after an update of 20 items, median (background) | 169.3 ms | | |
| build, embed and merge of the whole catalog (stub embedder) | 13111 ms | | |
| first snapshot after the build (background) | 557 ms | | |
| first search after the start | 104.8 ms | | |
| resident memory after the start (fresh process) | 1457 MiB | | |
| resident memory after the build (build process) | 1590 MiB | | |
| stored catalog | 662 MiB | | |

## Searches

| Query | Time | Matches |
|---|---:|---:|
| `orancre` | 104.1 ms | 100000 |
| `anhajo` | 101.5 ms | 100000 |
| `tecrefi` | 98.9 ms | 100000 |
| `exguindro orvine` | 95.4 ms | 100000 |
| `unan orexte` | 101.1 ms | 100000 |
| `isbriatin habrigu` | 98.1 ms | 100000 |
| `ingu stozo haexmi` | 95.6 ms | 100000 |
| `elzolozo unhakaat nezo` | 98.6 ms | 100000 |
| `hainzozo unan isel` | 100.3 ms | 100000 |
| `nerure uninnede vimika kaelor` | 103.0 ms | 100000 |
| `logu inatha zoatpa ha` | 105.3 ms | 100000 |
| `plaiste unhavi inatgu stokagu` | 108.9 ms | 100000 |
| `ishapla` | 92.9 ms | 100000 |
| `habriguJo failed` | 99.7 ms | 100000 |

Result: pass
