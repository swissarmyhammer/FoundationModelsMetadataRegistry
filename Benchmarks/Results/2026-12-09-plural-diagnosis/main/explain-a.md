# The misses of the rows A1, A2

Date: 2026-12-10T03:50:38Z
Embedder: `erjigit17/embeddinggemma-300m-ane-coreml`. Signals: bm25, cosine, trigram.
Queries explained (the sum over the conditions): 318; first hit not a target: 61. Each explanation has the order of the search: yes.

Columns: place in the fused order; id; rare-word key (isFirst); fused value; evidence; value of the short kind, of the long kind, of the meaning kind; each raw signal (its place in its own list); the BM25 terms that the item has (the BM25 score of each term alone); the short text of the trigram value. The rows end at the best target.

### no prefix | A1 plural of an id word | `commits`

Targets: `gitCommit`. Best target place: 4. The order is the order of the search: yes.
BM25 terms of the query: commits (idf 3.738).
Rare words (the key): commits.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitRebase | yes | 0.962 | 2.846 | 0.000 | 0.962 | 0.923 | 3.281 (1) | 0.000 (-) | 0.483 (6) | commits 3.281 | - |
| 2 | gitTag | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.567 (1) | - | - |
| 3 | gitBranch | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.539 (2) | - | - |
| 4 | **gitCommit** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.538 (3) | - | - |

### no prefix | A1 plural of an id word | `rebases`

Targets: `gitRebase`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicReadSheet | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.382 (1) | - | - |
| 2 | gitTag | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.366 (2) | - | - |
| 3 | **gitRebase** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.360 (3) | - | - |

### no prefix | A1 plural of an id word | `cherries`

Targets: `gitCherryPick`. Best target place: 6. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gardenPickTomatoes | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.468 (1) | - | - |
| 2 | gardenTestSoil | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.424 (2) | - | - |
| 3 | gardenSowSeeds | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.408 (3) | - | - |
| 4 | cookPickleCucumbers | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.403 (4) | - | - |
| 5 | gardenPruneBranch | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.387 (5) | - | - |
| 6 | **gitCherryPick** (target) | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.385 (6) | - | - |

### no prefix | A1 plural of an id word | `files`

Targets: `financeFileTaxes`, `fsCopyFile`, `fsDeleteFile`, `fsFindFile`, `fsMoveFile`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: files (idf 3.738).
Rare words (the key): files.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsListDirectory | yes | 0.984 | 2.935 | 0.000 | 0.984 | 0.968 | 3.432 (1) | 0.000 (-) | 0.558 (3) | files 3.432 | - |
| 2 | **fsMoveFile** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.576 (1) | - | - |

### no prefix | A1 plural of an id word | `lists`

Targets: `fsListDirectory`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.512 (1) | - | - |
| 2 | **fsListDirectory** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.475 (2) | - | - |

### no prefix | A1 plural of an id word | `folders`

Targets: `fsCompressFolder`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsCopyFile | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.625 (1) | - | - |
| 2 | **fsCompressFolder** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.612 (2) | - | - |

### no prefix | A1 plural of an id word | `changes`

Targets: `fsChangePermissions`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: changes (idf 3.227).
Rare words (the key): changes.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitCommit | yes | 0.984 | 2.951 | 0.000 | 0.984 | 0.984 | 2.833 (2) | 0.000 (-) | 0.469 (2) | changes 2.833 | - |
| 2 | gitStash | yes | 0.976 | 2.905 | 0.000 | 0.976 | 0.952 | 3.105 (1) | 0.000 (-) | 0.445 (4) | changes 3.105 | - |
| 3 | **fsChangePermissions** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.512 (1) | - | - |

### no prefix | A1 plural of an id word | `boils`

Targets: `cookBoilPasta`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | cookSimmerStock | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.474 (1) | - | - |
| 2 | **cookBoilPasta** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.459 (2) | - | - |

### no prefix | A1 plural of an id word | `pastas`

Targets: `cookBoilPasta`. Best target place: 6. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gardenPickTomatoes | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.484 (1) | - | - |
| 2 | gardenTurnCompost | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.446 (2) | - | - |
| 3 | gardenSowSeeds | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.436 (3) | - | - |
| 4 | gardenTestSoil | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.426 (4) | - | - |
| 5 | gardenSpreadMulch | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.413 (5) | - | - |
| 6 | **cookBoilPasta** (target) | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.412 (6) | - | - |

### no prefix | A1 plural of an id word | `beats`

Targets: `cookBeatEggs`. Best target place: 4. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicSetMetronome | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.547 (1) | - | - |
| 2 | musicMixTracks | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.446 (2) | - | - |
| 3 | musicReadSheet | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.441 (3) | - | - |
| 4 | **cookBeatEggs** (target) | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.432 (4) | - | - |

### no prefix | A1 plural of an id word | `stocks`

Targets: `cookSimmerStock`. Best target place: 7. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeIndexFund | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.499 (1) | - | - |
| 2 | financeFileTaxes | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.405 (2) | - | - |
| 3 | financeReconcile | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.395 (3) | - | - |
| 4 | fsCompressFolder | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.392 (4) | - | - |
| 5 | financeCreditScore | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.392 (5) | - | - |
| 6 | travelExchangeCurrency | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.384 (6) | - | - |
| 7 | **cookSimmerStock** (target) | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.380 (7) | - | - |

### no prefix | A1 plural of an id word | `ovens`

Targets: `cookPreheatOven`. Best target place: 5. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gardenPickTomatoes | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.400 (1) | - | - |
| 2 | gardenTestSoil | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.386 (2) | - | - |
| 3 | gardenSowSeeds | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.356 (3) | - | - |
| 4 | travelTrainTicket | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.354 (4) | - | - |
| 5 | **cookPreheatOven** (target) | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.352 (5) | - | - |

### no prefix | A1 plural of an id word | `spreads`

Targets: `gardenSpreadMulch`. Best target place: 4. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeSplitBill | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.438 (1) | - | - |
| 2 | cookWeighFlour | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.434 (2) | - | - |
| 3 | fsDiskUsage | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.424 (3) | - | - |
| 4 | **gardenSpreadMulch** (target) | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.416 (4) | - | - |

### no prefix | A1 plural of an id word | `tunes`

Targets: `musicTuneGuitar`. Best target place: 5. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.536 (1) | - | - |
| 2 | musicChordChart | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.502 (2) | - | - |
| 3 | musicMixTracks | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.481 (3) | - | - |
| 4 | musicRecordVocal | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.445 (4) | - | - |
| 5 | **musicTuneGuitar** (target) | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.437 (5) | - | - |

### no prefix | A1 plural of an id word | `scales`

Targets: `musicPracticeScale`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | cookWeighFlour | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.533 (1) | - | - |
| 2 | healthWeighIn | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.490 (2) | - | - |
| 3 | **musicPracticeScale** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.476 (3) | - | - |

### no prefix | A1 plural of an id word | `sets`

Targets: `musicSetMetronome`. Best target place: 6. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeSplitBill | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.383 (1) | - | - |
| 2 | musicMakePlaylist | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.369 (2) | - | - |
| 3 | fsCompressFolder | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.360 (3) | - | - |
| 4 | musicReadSheet | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.360 (4) | - | - |
| 5 | gardenTestSoil | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.358 (5) | - | - |
| 6 | **musicSetMetronome** (target) | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.355 (6) | - | - |

### no prefix | A1 plural of an id word | `reconciles`

Targets: `financeReconcile`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitMerge | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.410 (1) | - | - |
| 2 | gitRebase | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.408 (2) | - | - |
| 3 | **financeReconcile** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.401 (3) | - | - |

### no prefix | A1 plural of an id word | `transfers`

Targets: `financeTransferMoney`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsCopyFile | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.568 (1) | - | - |
| 2 | **financeTransferMoney** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.542 (2) | - | - |

### no prefix | A1 plural of an id word | `moneys`

Targets: `financeTransferMoney`. Best target place: 7. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeMonthlyBudget | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.479 (1) | - | - |
| 2 | travelExchangeCurrency | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.471 (2) | - | - |
| 3 | financeCreditScore | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.464 (3) | - | - |
| 4 | financeIndexFund | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.460 (4) | - | - |
| 5 | financeSplitBill | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.424 (5) | - | - |
| 6 | financeReconcile | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.416 (6) | - | - |
| 7 | **financeTransferMoney** (target) | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.413 (7) | - | - |

### no prefix | A1 plural of an id word | `books`

Targets: `travelBookFlight`. Best target place: 13. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicReadSheet | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.393 (1) | - | - |
| 2 | financeCreditScore | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.387 (2) | - | - |
| 3 | gardenTestSoil | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.381 (3) | - | - |
| 4 | fsCompressFolder | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.369 (4) | - | - |
| 5 | healthDoctorVisit | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.368 (5) | - | - |
| 6 | healthTrackSleep | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.366 (6) | - | - |
| 7 | healthRefillPrescription | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.362 (7) | - | - |
| 8 | financeSplitBill | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.360 (8) | - | - |
| 9 | fsCopyFile | no | 0.882 | 1.765 | 0.000 | 0.882 | 0.882 | 0.000 (-) | 0.000 (-) | 0.359 (9) | - | - |
| 10 | musicChordChart | no | 0.870 | 1.739 | 0.000 | 0.870 | 0.870 | 0.000 (-) | 0.000 (-) | 0.356 (10) | - | - |
| 11 | financeFileTaxes | no | 0.857 | 1.714 | 0.000 | 0.857 | 0.857 | 0.000 (-) | 0.000 (-) | 0.356 (11) | - | - |
| 12 | gardenPickTomatoes | no | 0.845 | 1.690 | 0.000 | 0.845 | 0.845 | 0.000 (-) | 0.000 (-) | 0.355 (12) | - | - |
| 13 | **travelBookFlight** (target) | no | 0.833 | 1.667 | 0.000 | 0.833 | 0.833 | 0.000 (-) | 0.000 (-) | 0.355 (13) | - | - |

### no prefix | A1 plural of an id word | `renews`

Targets: `travelRenewPassport`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsMoveFile | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.372 (1) | - | - |
| 2 | **travelRenewPassport** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.352 (2) | - | - |

### no prefix | A1 plural of an id word | `packs`

Targets: `travelPackBag`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsCompressFolder | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.463 (1) | - | - |
| 2 | **travelPackBag** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.445 (2) | - | - |

### no prefix | A1 plural of an id word | `reserves`

Targets: `travelReserveHotel`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsCompressFolder | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.376 (1) | - | - |
| 2 | gitStash | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.357 (2) | - | - |
| 3 | **travelReserveHotel** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.350 (3) | - | - |

### no prefix | A1 plural of an id word | `bloods`

Targets: `healthBloodPressure`. Best target place: 8. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gardenTestSoil | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.375 (1) | - | - |
| 2 | financeCreditScore | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.355 (2) | - | - |
| 3 | gardenPickTomatoes | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.335 (3) | - | - |
| 4 | healthTrackSleep | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.333 (4) | - | - |
| 5 | healthDrinkWater | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.333 (5) | - | - |
| 6 | gardenWaterRoots | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.330 (6) | - | - |
| 7 | musicMixTracks | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.320 (7) | - | - |
| 8 | **healthBloodPressure** (target) | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.315 (8) | - | - |

### no prefix | A2 plural, lexical | `weighs myself on the bathroom scale`

Targets: `healthWeighIn`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: on (idf 2.271), the (idf 0.866), bathroom (idf 3.738), scale (idf 2.890).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicPracticeScale | no | 1.000 | 3.698 | 1.000 | 0.920 | 0.857 | 5.534 (2) | 0.157 (1) | 0.332 (11) | on 2.085, the 0.795, scale 2.654 | `musicPracticeScale` |
| 2 | **healthWeighIn** (target) | no | 1.000 | 3.000 | 0.000 | 1.000 | 1.000 | 8.993 (1) | 0.000 (-) | 0.775 (1) | on 2.295, bathroom 3.777, scale 2.921 | - |

### query prefix | A1 plural of an id word | `commits`

Targets: `gitCommit`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: commits (idf 3.738).
Rare words (the key): commits.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitRebase | yes | 0.955 | 2.818 | 0.000 | 0.955 | 0.909 | 3.281 (1) | 0.000 (-) | 0.379 (7) | commits 3.281 | - |
| 2 | **gitCommit** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.527 (1) | - | - |

### query prefix | A1 plural of an id word | `cherries`

Targets: `gitCherryPick`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gardenPickTomatoes | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.334 (1) | - | - |
| 2 | **gitCherryPick** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.312 (2) | - | - |

### query prefix | A1 plural of an id word | `files`

Targets: `financeFileTaxes`, `fsCopyFile`, `fsDeleteFile`, `fsFindFile`, `fsMoveFile`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: files (idf 3.738).
Rare words (the key): files.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsListDirectory | yes | 1.000 | 3.000 | 0.000 | 1.000 | 1.000 | 3.432 (1) | 0.000 (-) | 0.455 (1) | files 3.432 | - |
| 2 | **fsMoveFile** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.441 (2) | - | - |

### query prefix | A1 plural of an id word | `lists`

Targets: `fsListDirectory`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.452 (1) | - | - |
| 2 | **fsListDirectory** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.402 (2) | - | - |

### query prefix | A1 plural of an id word | `changes`

Targets: `fsChangePermissions`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: changes (idf 3.227).
Rare words (the key): changes.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitStash | yes | 0.984 | 2.935 | 0.000 | 0.984 | 0.968 | 3.105 (1) | 0.000 (-) | 0.359 (3) | changes 3.105 | - |
| 2 | gitCommit | yes | 0.968 | 2.888 | 0.000 | 0.968 | 0.952 | 2.833 (2) | 0.000 (-) | 0.348 (4) | changes 2.833 | - |
| 3 | **fsChangePermissions** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.411 (1) | - | - |

### query prefix | A1 plural of an id word | `boils`

Targets: `cookBoilPasta`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | cookSimmerStock | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.318 (1) | - | - |
| 2 | **cookBoilPasta** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.295 (2) | - | - |

### query prefix | A1 plural of an id word | `beats`

Targets: `cookBeatEggs`. Best target place: 5. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicSetMetronome | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.417 (1) | - | - |
| 2 | musicMixTracks | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.366 (2) | - | - |
| 3 | musicMakePlaylist | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.332 (3) | - | - |
| 4 | musicRecordVocal | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.323 (4) | - | - |
| 5 | **cookBeatEggs** (target) | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.297 (5) | - | - |

### query prefix | A1 plural of an id word | `stocks`

Targets: `cookSimmerStock`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeIndexFund | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.398 (1) | - | - |
| 2 | **cookSimmerStock** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.320 (2) | - | - |

### query prefix | A1 plural of an id word | `spreads`

Targets: `gardenSpreadMulch`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeSplitBill | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.353 (1) | - | - |
| 2 | **gardenSpreadMulch** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.344 (2) | - | - |

### query prefix | A1 plural of an id word | `tunes`

Targets: `musicTuneGuitar`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.429 (1) | - | - |
| 2 | **musicTuneGuitar** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.407 (2) | - | - |

### query prefix | A1 plural of an id word | `scales`

Targets: `musicPracticeScale`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | cookWeighFlour | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.438 (1) | - | - |
| 2 | healthWeighIn | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.396 (2) | - | - |
| 3 | **musicPracticeScale** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.393 (3) | - | - |

### query prefix | A1 plural of an id word | `sets`

Targets: `musicSetMetronome`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.286 (1) | - | - |
| 2 | **musicSetMetronome** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.269 (2) | - | - |

### query prefix | A1 plural of an id word | `reconciles`

Targets: `financeReconcile`. Best target place: 11. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitStash | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.288 (1) | - | - |
| 2 | gitRebase | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.268 (2) | - | - |
| 3 | gitRevert | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.265 (3) | - | - |
| 4 | financeSplitBill | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.247 (4) | - | - |
| 5 | musicMixTracks | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.225 (5) | - | - |
| 6 | gitCommit | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.223 (6) | - | - |
| 7 | gitMerge | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.223 (7) | - | - |
| 8 | healthRefillPrescription | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.221 (8) | - | - |
| 9 | musicTuneGuitar | no | 0.882 | 1.765 | 0.000 | 0.882 | 0.882 | 0.000 (-) | 0.000 (-) | 0.216 (9) | - | - |
| 10 | gitCherryPick | no | 0.870 | 1.739 | 0.000 | 0.870 | 0.870 | 0.000 (-) | 0.000 (-) | 0.209 (10) | - | - |
| 11 | **financeReconcile** (target) | no | 0.857 | 1.714 | 0.000 | 0.857 | 0.857 | 0.000 (-) | 0.000 (-) | 0.200 (11) | - | - |

### query prefix | A1 plural of an id word | `moneys`

Targets: `financeTransferMoney`. Best target place: 9. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeMonthlyBudget | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.408 (1) | - | - |
| 2 | financeSplitBill | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.356 (2) | - | - |
| 3 | travelExchangeCurrency | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.345 (3) | - | - |
| 4 | financeCreditScore | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.323 (4) | - | - |
| 5 | financeReconcile | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.300 (5) | - | - |
| 6 | financeIndexFund | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.281 (6) | - | - |
| 7 | gitMerge | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.268 (7) | - | - |
| 8 | travelTrainTicket | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.265 (8) | - | - |
| 9 | **financeTransferMoney** (target) | no | 0.882 | 1.765 | 0.000 | 0.882 | 0.882 | 0.000 (-) | 0.000 (-) | 0.263 (9) | - | - |

### query prefix | A1 plural of an id word | `books`

Targets: `travelBookFlight`. Best target place: 34. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeCreditScore | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.297 (1) | - | - |
| 2 | musicChordChart | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.294 (2) | - | - |
| 3 | healthDoctorVisit | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.289 (3) | - | - |
| 4 | gardenTestSoil | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.287 (4) | - | - |
| 5 | musicMakePlaylist | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.280 (5) | - | - |
| 6 | financeSplitBill | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.272 (6) | - | - |
| 7 | gardenPickTomatoes | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.272 (7) | - | - |
| 8 | healthTrackSleep | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.269 (8) | - | - |
| 9 | travelTrainTicket | no | 0.882 | 1.765 | 0.000 | 0.882 | 0.882 | 0.000 (-) | 0.000 (-) | 0.263 (9) | - | - |
| 10 | gardenPruneBranch | no | 0.870 | 1.739 | 0.000 | 0.870 | 0.870 | 0.000 (-) | 0.000 (-) | 0.260 (10) | - | - |
| 11 | fsFindFile | no | 0.857 | 1.714 | 0.000 | 0.857 | 0.857 | 0.000 (-) | 0.000 (-) | 0.259 (11) | - | - |
| 12 | financeMonthlyBudget | no | 0.845 | 1.690 | 0.000 | 0.845 | 0.845 | 0.000 (-) | 0.000 (-) | 0.254 (12) | - | - |
| 13 | healthRefillPrescription | no | 0.833 | 1.667 | 0.000 | 0.833 | 0.833 | 0.000 (-) | 0.000 (-) | 0.253 (13) | - | - |
| 14 | financeFileTaxes | no | 0.822 | 1.644 | 0.000 | 0.822 | 0.822 | 0.000 (-) | 0.000 (-) | 0.252 (14) | - | - |
| 15 | fsDiskUsage | no | 0.811 | 1.622 | 0.000 | 0.811 | 0.811 | 0.000 (-) | 0.000 (-) | 0.252 (15) | - | - |
| 16 | travelRenewPassport | no | 0.800 | 1.600 | 0.000 | 0.800 | 0.800 | 0.000 (-) | 0.000 (-) | 0.249 (16) | - | - |
| 17 | fsCompressFolder | no | 0.789 | 1.579 | 0.000 | 0.789 | 0.789 | 0.000 (-) | 0.000 (-) | 0.247 (17) | - | - |
| 18 | musicReadSheet | no | 0.779 | 1.558 | 0.000 | 0.779 | 0.779 | 0.000 (-) | 0.000 (-) | 0.247 (18) | - | - |
| 19 | gitStash | no | 0.769 | 1.538 | 0.000 | 0.769 | 0.769 | 0.000 (-) | 0.000 (-) | 0.246 (19) | - | - |
| 20 | gitBranch | no | 0.759 | 1.519 | 0.000 | 0.759 | 0.759 | 0.000 (-) | 0.000 (-) | 0.245 (20) | - | - |
| 21 | financeIndexFund | no | 0.750 | 1.500 | 0.000 | 0.750 | 0.750 | 0.000 (-) | 0.000 (-) | 0.244 (21) | - | - |
| 22 | fsChangePermissions | no | 0.741 | 1.481 | 0.000 | 0.741 | 0.741 | 0.000 (-) | 0.000 (-) | 0.244 (22) | - | - |
| 23 | fsListDirectory | no | 0.732 | 1.463 | 0.000 | 0.732 | 0.732 | 0.000 (-) | 0.000 (-) | 0.242 (23) | - | - |
| 24 | musicMixTracks | no | 0.723 | 1.446 | 0.000 | 0.723 | 0.723 | 0.000 (-) | 0.000 (-) | 0.240 (24) | - | - |
| 25 | gardenSpreadMulch | no | 0.714 | 1.429 | 0.000 | 0.714 | 0.714 | 0.000 (-) | 0.000 (-) | 0.238 (25) | - | - |
| 26 | gitCherryPick | no | 0.706 | 1.412 | 0.000 | 0.706 | 0.706 | 0.000 (-) | 0.000 (-) | 0.236 (26) | - | - |
| 27 | fsMoveFile | no | 0.698 | 1.395 | 0.000 | 0.698 | 0.698 | 0.000 (-) | 0.000 (-) | 0.236 (27) | - | - |
| 28 | fsCopyFile | no | 0.690 | 1.379 | 0.000 | 0.690 | 0.690 | 0.000 (-) | 0.000 (-) | 0.235 (28) | - | - |
| 29 | travelExchangeCurrency | no | 0.682 | 1.364 | 0.000 | 0.682 | 0.682 | 0.000 (-) | 0.000 (-) | 0.234 (29) | - | - |
| 30 | financeReconcile | no | 0.674 | 1.348 | 0.000 | 0.674 | 0.674 | 0.000 (-) | 0.000 (-) | 0.232 (30) | - | - |
| 31 | gitMerge | no | 0.667 | 1.333 | 0.000 | 0.667 | 0.667 | 0.000 (-) | 0.000 (-) | 0.232 (31) | - | - |
| 32 | fsSymbolicLink | no | 0.659 | 1.319 | 0.000 | 0.659 | 0.659 | 0.000 (-) | 0.000 (-) | 0.231 (32) | - | - |
| 33 | gardenTurnCompost | no | 0.652 | 1.304 | 0.000 | 0.652 | 0.652 | 0.000 (-) | 0.000 (-) | 0.220 (33) | - | - |
| 34 | **travelBookFlight** (target) | no | 0.645 | 1.290 | 0.000 | 0.645 | 0.645 | 0.000 (-) | 0.000 (-) | 0.219 (34) | - | - |

### query prefix | A1 plural of an id word | `reserves`

Targets: `travelReserveHotel`. Best target place: 6. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitStash | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.314 (1) | - | - |
| 2 | financeIndexFund | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.298 (2) | - | - |
| 3 | financeMonthlyBudget | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.255 (3) | - | - |
| 4 | healthRefillPrescription | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.254 (4) | - | - |
| 5 | musicReadSheet | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.244 (5) | - | - |
| 6 | **travelReserveHotel** (target) | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.243 (6) | - | - |

### query prefix | A2 plural, lexical | `create a new branches`

Targets: `gitBranch`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: create (idf 3.227), a (idf 0.442), new (idf 3.227).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | travelRenewPassport | no | 1.000 | 3.036 | 1.000 | 0.699 | 0.638 | 0.470 (20) | 0.105 (1) | 0.182 (35) | a 0.470 | `travelRenewPassport` |
| 2 | **gitBranch** (target) | no | 1.000 | 3.000 | 0.000 | 1.000 | 1.000 | 6.968 (1) | 0.000 (-) | 0.736 (1) | create 3.261, a 0.446, new 3.261 | - |

### query prefix | A2 plural, lexical | `weighs myself on the bathroom scale`

Targets: `healthWeighIn`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: on (idf 2.271), the (idf 0.866), bathroom (idf 3.738), scale (idf 2.890).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicPracticeScale | no | 1.000 | 3.698 | 1.000 | 0.920 | 0.857 | 5.534 (2) | 0.157 (1) | 0.241 (11) | on 2.085, the 0.795, scale 2.654 | `musicPracticeScale` |
| 2 | **healthWeighIn** (target) | no | 1.000 | 3.000 | 0.000 | 1.000 | 1.000 | 8.993 (1) | 0.000 (-) | 0.716 (1) | on 2.295, bathroom 3.777, scale 2.921 | - |

### query prefix and document prefix | A1 plural of an id word | `commits`

Targets: `gitCommit`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: commits (idf 3.738).
Rare words (the key): commits.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitRebase | yes | 0.955 | 2.818 | 0.000 | 0.955 | 0.909 | 3.281 (1) | 0.000 (-) | 0.416 (7) | commits 3.281 | - |
| 2 | **gitCommit** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.536 (1) | - | - |

### query prefix and document prefix | A1 plural of an id word | `files`

Targets: `financeFileTaxes`, `fsCopyFile`, `fsDeleteFile`, `fsFindFile`, `fsMoveFile`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: files (idf 3.738).
Rare words (the key): files.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsListDirectory | yes | 0.976 | 2.905 | 0.000 | 0.976 | 0.952 | 3.432 (1) | 0.000 (-) | 0.431 (4) | files 3.432 | - |
| 2 | **fsMoveFile** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.444 (1) | - | - |

### query prefix and document prefix | A1 plural of an id word | `lists`

Targets: `fsListDirectory`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.413 (1) | - | - |
| 2 | **fsListDirectory** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.392 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `folders`

Targets: `fsCompressFolder`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsDiskUsage | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.474 (1) | - | - |
| 2 | fsCopyFile | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.469 (2) | - | - |
| 3 | **fsCompressFolder** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.447 (3) | - | - |

### query prefix and document prefix | A1 plural of an id word | `changes`

Targets: `fsChangePermissions`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: changes (idf 3.227).
Rare words (the key): changes.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitStash | yes | 0.984 | 2.935 | 0.000 | 0.984 | 0.968 | 3.105 (1) | 0.000 (-) | 0.376 (3) | changes 3.105 | - |
| 2 | gitCommit | yes | 0.968 | 2.888 | 0.000 | 0.968 | 0.952 | 2.833 (2) | 0.000 (-) | 0.350 (4) | changes 2.833 | - |
| 3 | **fsChangePermissions** (target) | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.412 (1) | - | - |

### query prefix and document prefix | A1 plural of an id word | `disks`

Targets: `fsDiskUsage`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsFindFile | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.394 (1) | - | - |
| 2 | **fsDiskUsage** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.362 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `boils`

Targets: `cookBoilPasta`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | cookSimmerStock | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.325 (1) | - | - |
| 2 | **cookBoilPasta** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.284 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `beats`

Targets: `cookBeatEggs`. Best target place: 4. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicSetMetronome | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.419 (1) | - | - |
| 2 | musicMixTracks | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.354 (2) | - | - |
| 3 | musicRecordVocal | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.296 (3) | - | - |
| 4 | **cookBeatEggs** (target) | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.291 (4) | - | - |

### query prefix and document prefix | A1 plural of an id word | `stocks`

Targets: `cookSimmerStock`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeIndexFund | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.336 (1) | - | - |
| 2 | **cookSimmerStock** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.284 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `spreads`

Targets: `gardenSpreadMulch`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeSplitBill | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.352 (1) | - | - |
| 2 | **gardenSpreadMulch** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.331 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `scales`

Targets: `musicPracticeScale`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | cookWeighFlour | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.400 (1) | - | - |
| 2 | **musicPracticeScale** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.388 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `sets`

Targets: `musicSetMetronome`. Best target place: 3. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.257 (1) | - | - |
| 2 | financeSplitBill | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.226 (2) | - | - |
| 3 | **musicSetMetronome** (target) | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.225 (3) | - | - |

### query prefix and document prefix | A1 plural of an id word | `reconciles`

Targets: `financeReconcile`. Best target place: 20. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | gitStash | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.288 (1) | - | - |
| 2 | gitRevert | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.287 (2) | - | - |
| 3 | gitRebase | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.271 (3) | - | - |
| 4 | musicTuneGuitar | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.253 (4) | - | - |
| 5 | gitMerge | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.246 (5) | - | - |
| 6 | gitCherryPick | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.245 (6) | - | - |
| 7 | gitCommit | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.245 (7) | - | - |
| 8 | financeSplitBill | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.239 (8) | - | - |
| 9 | musicReadSheet | no | 0.882 | 1.765 | 0.000 | 0.882 | 0.882 | 0.000 (-) | 0.000 (-) | 0.229 (9) | - | - |
| 10 | healthRefillPrescription | no | 0.870 | 1.739 | 0.000 | 0.870 | 0.870 | 0.000 (-) | 0.000 (-) | 0.219 (10) | - | - |
| 11 | musicMixTracks | no | 0.857 | 1.714 | 0.000 | 0.857 | 0.857 | 0.000 (-) | 0.000 (-) | 0.218 (11) | - | - |
| 12 | gitTag | no | 0.845 | 1.690 | 0.000 | 0.845 | 0.845 | 0.000 (-) | 0.000 (-) | 0.217 (12) | - | - |
| 13 | fsSymbolicLink | no | 0.833 | 1.667 | 0.000 | 0.833 | 0.833 | 0.000 (-) | 0.000 (-) | 0.212 (13) | - | - |
| 14 | gitBranch | no | 0.822 | 1.644 | 0.000 | 0.822 | 0.822 | 0.000 (-) | 0.000 (-) | 0.209 (14) | - | - |
| 15 | fsMoveFile | no | 0.811 | 1.622 | 0.000 | 0.811 | 0.811 | 0.000 (-) | 0.000 (-) | 0.205 (15) | - | - |
| 16 | musicChordChart | no | 0.800 | 1.600 | 0.000 | 0.800 | 0.800 | 0.000 (-) | 0.000 (-) | 0.205 (16) | - | - |
| 17 | fsDeleteFile | no | 0.789 | 1.579 | 0.000 | 0.789 | 0.789 | 0.000 (-) | 0.000 (-) | 0.200 (17) | - | - |
| 18 | gardenPruneBranch | no | 0.779 | 1.558 | 0.000 | 0.779 | 0.779 | 0.000 (-) | 0.000 (-) | 0.192 (18) | - | - |
| 19 | musicMakePlaylist | no | 0.769 | 1.538 | 0.000 | 0.769 | 0.769 | 0.000 (-) | 0.000 (-) | 0.188 (19) | - | - |
| 20 | **financeReconcile** (target) | no | 0.759 | 1.519 | 0.000 | 0.759 | 0.759 | 0.000 (-) | 0.000 (-) | 0.187 (20) | - | - |

### query prefix and document prefix | A1 plural of an id word | `moneys`

Targets: `financeTransferMoney`. Best target place: 7. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeMonthlyBudget | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.373 (1) | - | - |
| 2 | financeSplitBill | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.353 (2) | - | - |
| 3 | travelExchangeCurrency | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.342 (3) | - | - |
| 4 | financeIndexFund | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.311 (4) | - | - |
| 5 | financeCreditScore | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.301 (5) | - | - |
| 6 | financeReconcile | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.299 (6) | - | - |
| 7 | **financeTransferMoney** (target) | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.283 (7) | - | - |

### query prefix and document prefix | A1 plural of an id word | `scores`

Targets: `financeCreditScore`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicReadSheet | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.369 (1) | - | - |
| 2 | **financeCreditScore** (target) | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.363 (2) | - | - |

### query prefix and document prefix | A1 plural of an id word | `books`

Targets: `travelBookFlight`. Best target place: 19. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeCreditScore | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.244 (1) | - | - |
| 2 | musicReadSheet | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.239 (2) | - | - |
| 3 | fsFindFile | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.231 (3) | - | - |
| 4 | fsDiskUsage | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.230 (4) | - | - |
| 5 | healthDoctorVisit | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.230 (5) | - | - |
| 6 | financeIndexFund | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.229 (6) | - | - |
| 7 | musicMakePlaylist | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.229 (7) | - | - |
| 8 | musicChordChart | no | 0.896 | 1.791 | 0.000 | 0.896 | 0.896 | 0.000 (-) | 0.000 (-) | 0.225 (8) | - | - |
| 9 | financeSplitBill | no | 0.882 | 1.765 | 0.000 | 0.882 | 0.882 | 0.000 (-) | 0.000 (-) | 0.224 (9) | - | - |
| 10 | healthTrackSleep | no | 0.870 | 1.739 | 0.000 | 0.870 | 0.870 | 0.000 (-) | 0.000 (-) | 0.222 (10) | - | - |
| 11 | fsCopyFile | no | 0.857 | 1.714 | 0.000 | 0.857 | 0.857 | 0.000 (-) | 0.000 (-) | 0.216 (11) | - | - |
| 12 | fsListDirectory | no | 0.845 | 1.690 | 0.000 | 0.845 | 0.845 | 0.000 (-) | 0.000 (-) | 0.215 (12) | - | - |
| 13 | gardenPickTomatoes | no | 0.833 | 1.667 | 0.000 | 0.833 | 0.833 | 0.000 (-) | 0.000 (-) | 0.214 (13) | - | - |
| 14 | cookPickleCucumbers | no | 0.822 | 1.644 | 0.000 | 0.822 | 0.822 | 0.000 (-) | 0.000 (-) | 0.214 (14) | - | - |
| 15 | gardenTestSoil | no | 0.811 | 1.622 | 0.000 | 0.811 | 0.811 | 0.000 (-) | 0.000 (-) | 0.213 (15) | - | - |
| 16 | travelTrainTicket | no | 0.800 | 1.600 | 0.000 | 0.800 | 0.800 | 0.000 (-) | 0.000 (-) | 0.212 (16) | - | - |
| 17 | gitCherryPick | no | 0.789 | 1.579 | 0.000 | 0.789 | 0.789 | 0.000 (-) | 0.000 (-) | 0.211 (17) | - | - |
| 18 | fsMoveFile | no | 0.779 | 1.558 | 0.000 | 0.779 | 0.779 | 0.000 (-) | 0.000 (-) | 0.209 (18) | - | - |
| 19 | **travelBookFlight** (target) | no | 0.769 | 1.538 | 0.000 | 0.769 | 0.769 | 0.000 (-) | 0.000 (-) | 0.209 (19) | - | - |

### query prefix and document prefix | A1 plural of an id word | `reserves`

Targets: `travelReserveHotel`. Best target place: 7. The order is the order of the search: yes.
BM25 terms of the query: none.
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | financeIndexFund | no | 1.000 | 2.000 | 0.000 | 1.000 | 1.000 | 0.000 (-) | 0.000 (-) | 0.323 (1) | - | - |
| 2 | gitStash | no | 0.984 | 1.967 | 0.000 | 0.984 | 0.984 | 0.000 (-) | 0.000 (-) | 0.314 (2) | - | - |
| 3 | musicReadSheet | no | 0.968 | 1.935 | 0.000 | 0.968 | 0.968 | 0.000 (-) | 0.000 (-) | 0.301 (3) | - | - |
| 4 | healthRefillPrescription | no | 0.952 | 1.905 | 0.000 | 0.952 | 0.952 | 0.000 (-) | 0.000 (-) | 0.273 (4) | - | - |
| 5 | fsCompressFolder | no | 0.938 | 1.875 | 0.000 | 0.938 | 0.938 | 0.000 (-) | 0.000 (-) | 0.267 (5) | - | - |
| 6 | financeMonthlyBudget | no | 0.923 | 1.846 | 0.000 | 0.923 | 0.923 | 0.000 (-) | 0.000 (-) | 0.267 (6) | - | - |
| 7 | **travelReserveHotel** (target) | no | 0.909 | 1.818 | 0.000 | 0.909 | 0.909 | 0.000 (-) | 0.000 (-) | 0.265 (7) | - | - |

### query prefix and document prefix | A2 plural, lexical | `weighs myself on the bathroom scale`

Targets: `healthWeighIn`. Best target place: 2. The order is the order of the search: yes.
BM25 terms of the query: on (idf 2.271), the (idf 0.866), bathroom (idf 3.738), scale (idf 2.890).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicPracticeScale | no | 1.000 | 3.627 | 1.000 | 0.903 | 0.822 | 5.534 (2) | 0.157 (1) | 0.175 (14) | on 2.085, the 0.795, scale 2.654 | `musicPracticeScale` |
| 2 | **healthWeighIn** (target) | no | 1.000 | 3.000 | 0.000 | 1.000 | 1.000 | 8.993 (1) | 0.000 (-) | 0.644 (1) | on 2.295, bathroom 3.777, scale 2.921 | - |
