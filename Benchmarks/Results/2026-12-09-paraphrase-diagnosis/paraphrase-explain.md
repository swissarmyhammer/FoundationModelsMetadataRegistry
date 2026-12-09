# Paraphrase diagnosis: raw output

Date: 2026-12-09T17:17:38Z
Embedder: `erjigit17/embeddinggemma-300m-ane-coreml`, no prefix. Signals: bm25, trigram, cosine.
Catalog: 62 items (`BenchmarkSupport`).

Columns: place in the fused order; id; rare-word key (isFirst); fused value; evidence; value of the
short kind, of the long kind, of the meaning kind; each raw signal (its place in its own list); the
BM25 terms that the item has (the BM25 score of each term alone); the short text of the trigram value.

## take back my last save in version control without rewriting history

Ranking text: `take back my last save in version control without rewriting history`. Target: `gitRevert`, place 5, cosine place 2. The order is the order of the search: yes.
BM25 terms of the query: in (idf 1.5404), version (idf 3.7377), without (idf 3.7377).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | travelPackBag | no | 1.0000 | 2.0811 | 1.0000 | 0.5405 | 0.5405 | 0.0000 (-) | 0.1026 (1) | 0.2041 (52) | - | `travelPackBag` |
| 2 | gitStash | no | 1.0000 | 2.0000 | 0.0000 | 1.0000 | 1.0000 | 0.0000 (-) | 0.0000 (-) | 0.5795 (1) | - | - |
| 3 | fsDeleteFile | no | 0.9839 | 2.9355 | 0.0000 | 0.9839 | 0.9677 | 3.9774 (1) | 0.0000 (-) | 0.4661 (3) | without 3.9774 | - |
| 4 | musicMakePlaylist | no | 0.9836 | 2.3472 | 0.9836 | 0.6818 | 0.6818 | 0.0000 (-) | 0.0732 (2) | 0.2705 (29) | - | `musicMakePlaylist` |
| 5 | **gitRevert** (target) | no | 0.9836 | 1.9672 | 0.0000 | 0.9836 | 0.9836 | 0.0000 (-) | 0.0000 (-) | 0.5067 (2) | - | - |

## put my half-done edits away for later

Ranking text: `put my half-done edits away for later`. Target: `gitStash`, place 3, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: for (idf 2.1282).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | healthDrinkWater | no | 1.0000 | 2.1111 | 1.0000 | 0.5556 | 0.5556 | 0.0000 (-) | 0.0784 (1) | 0.2284 (49) | - | `healthDrinkWater` |
| 2 | gardenWaterRoots | no | 1.0000 | 2.0256 | 1.0000 | 0.5128 | 0.5128 | 0.0000 (-) | 0.0784 (1) | 0.1990 (58) | - | `gardenWaterRoots` |
| 3 | **gitStash** (target) | no | 1.0000 | 2.0000 | 0.0000 | 1.0000 | 1.0000 | 0.0000 (-) | 0.0000 (-) | 0.4723 (1) | - | - |

## which directories take up the most storage

Ranking text: `which directories take up the most storage`. Target: `fsDiskUsage`, place 2, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: up (idf 3.7377), the (idf 0.8660).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.0000 | 2.2766 | 1.0000 | 0.6383 | 0.6383 | 0.0000 (-) | 0.0714 (1) | 0.2150 (35) | - | `musicMakePlaylist` |
| 2 | **fsDiskUsage** (target) | no | 1.0000 | 2.0000 | 0.0000 | 1.0000 | 1.0000 | 0.0000 (-) | 0.0000 (-) | 0.7755 (1) | - | - |

## squeeze a whole directory down to one small bundle for emailing

Ranking text: `squeeze a whole directory down to one small bundle for emailing`. Target: `fsCompressFolder`, place 2, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: a (idf 0.4418), whole (idf 3.7377), directory (idf 3.7377), to (idf 1.8918), one (idf 3.7377), for (idf 2.1282).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsListDirectory | no | 1.0000 | 3.8884 | 1.0000 | 0.9680 | 0.9524 | 3.8372 (2) | 0.2133 (1) | 0.3926 (4) | a 0.4056, directory 3.4315 | `fsListDirectory` |
| 2 | **fsCompressFolder** (target) | no | 1.0000 | 2.7692 | 0.0000 | 0.8846 | 1.0000 | 0.6338 (19) | 0.0000 (-) | 0.5469 (1) | a 0.6338 | - |

## how do I make spaghetti noodles soft

Ranking text: `how do I make spaghetti noodles soft`. Target: `cookBoilPasta`, place 2, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: how (idf 3.2268), do (idf 3.7377), make (idf 3.2268).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | no | 1.0000 | 3.5221 | 1.0000 | 0.8764 | 0.7692 | 3.2609 (2) | 0.1569 (1) | 0.3025 (19) | make 3.2609 | `musicMakePlaylist` |
| 2 | **cookBoilPasta** (target) | no | 1.0000 | 2.0000 | 0.0000 | 1.0000 | 1.0000 | 0.0000 (-) | 0.0000 (-) | 0.6420 (1) | - | - |

## cut off the withered limb on my apple sapling

Ranking text: `cut off the withered limb on my apple sapling`. Target: `gardenPruneBranch`, place 1, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: the (idf 0.8660), on (idf 2.2713).
Rare words (the key): none.

The target is at place 1.

## my acoustic sounds sour, fix it so the notes ring true

Ranking text: `my acoustic sounds sour, fix it so the notes ring true`. Target: `musicTuneGuitar`, place 1, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: it (idf 2.6391), so (idf 3.7377), the (idf 0.8660), notes (idf 3.7377).
Rare words (the key): none.

The target is at place 1.

## move cash from everyday spending to my rainy day fund

Ranking text: `move cash from everyday spending to my rainy day fund`. Target: `financeTransferMoney`, place 2, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: move (idf 3.7377), cash (idf 3.7377), from (idf 2.4384), to (idf 1.8918), day (idf 3.7377), fund (idf 3.7377).
Rare words (the key): none.

| Place | Id | Key | Value | Evidence | Short | Long | Meaning | BM25 (place) | Trigram (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| 1 | fsMoveFile | no | 1.0000 | 3.6667 | 1.0000 | 0.9167 | 0.8333 | 5.4162 (1) | 0.1017 (1) | 0.3842 (13) | move 3.5960, to 1.8202 | `fsMoveFile` |
| 2 | **financeTransferMoney** (target) | no | 1.0000 | 2.0000 | 0.0000 | 1.0000 | 1.0000 | 0.0000 (-) | 0.0000 (-) | 0.5462 (1) | - | - |

## I need a new travel document before going abroad

Ranking text: `I need a new travel document before going abroad`. Target: `travelRenewPassport`, place 1, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: a (idf 0.4418), new (idf 3.2268), before (idf 2.6391).
Rare words (the key): none.

The target is at place 1.

## remind me to stay hydrated

Ranking text: `remind me to stay hydrated`. Target: `healthDrinkWater`, place 1, cosine place 1. The order is the order of the search: yes.
BM25 terms of the query: to (idf 1.8918).
Rare words (the key): none.

The target is at place 1.

Each explanation has the order of the search: yes.
Load average (1 / 5 / 15 min): start 36.5 / 47.9 / 42.9, end 27.6 / 44.3 / 41.8.
