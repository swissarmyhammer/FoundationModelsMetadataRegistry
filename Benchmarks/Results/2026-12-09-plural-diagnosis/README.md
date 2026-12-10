# Plural diagnosis (card 01M9EANVKNS5TMAX3QH43PW642, step 1)

This folder has the diagnosis of set A of the permanent benchmark: A1 (the plural of an id
word, 96 queries) and A2 (a lexical intent with one id word in the plural, 10 queries). Set A
is the weakest query kind of main (66e631a). The ranking rule did not change.

## Commands

```sh
# From the registry folder, on this Mac (PrefixBenchmark writes its result files).
/tmp/sah-build swift run -c release --package-path Benchmarks PrefixBenchmark \
  --output Benchmarks/Results/2026-12-09-plural-diagnosis/main \
  --signals bm25,trigram,cosine \
  --explain Benchmarks/Results/2026-12-09-plural-diagnosis/main/explain-a.md
```

`--explain <file>` is new on this branch. For each query of the rows of `--explain-rows`
(default `A1,A2`) whose first hit is not a target, it writes the facts of
`MetadataSearcher.explainRetrieval(query:)` (the `@_spi(Measurement)` door) for each item
before the best target. The table is `ExplanationTable` (`BenchmarkSupport`), which
`ParaphraseExplain` now uses too. The program checks that each explanation has the order of
the search: yes for each of the 61 misses.

The embedder is `erjigit17/embeddinggemma-300m-ane-coreml` from the local cache (no download).

## The run is the same as main-after-review

- `main/prefix-report.md`: each cell of each table is the same as
  `../2026-12-09-typo-and-common-word/main-after-review/prefix-report.md`.
- `main/prefix-places.txt` (the log lines with a place, 2718 lines) is the same file as
  `main-after-review/prefix-places.txt`.

Thus the diagnosis reads the same ranks as the table of main.

## The misses

A miss is a query whose first hit is not a target. Over the 3 prefix conditions, set A has
318 queries (106 in each condition) and 61 misses: 57 in A1, 4 in A2.

| Condition | A1 misses | A2 misses |
|---|---:|---:|
| no prefix | 24 | 1 |
| query prefix | 16 | 2 |
| query prefix and document prefix | 17 | 1 |
| **Sum** | **57** | **4** |

### The misses by cause

| Cause | Misses | Queries (condition: N = no prefix, Q = query prefix, QD = both) |
|---|---:|---|
| 1. No lexical find of the target. The order is the cosine order. | 48 (A1) | `rebases` N; `cherries` N Q; `lists` N Q QD; `folders` N QD; `boils` N Q QD; `pastas` N; `beats` N Q QD; `stocks` N Q QD; `ovens` N; `spreads` N Q QD; `tunes` N Q; `scales` N Q QD; `sets` N Q QD; `reconciles` N Q QD; `transfers` N; `moneys` N Q QD; `books` N Q QD; `renews` N; `packs` N; `reserves` N Q QD; `bloods` N; `disks` QD; `scores` QD |
| 2. Another item has the plural in its long text. It has the rare-word key, and the target does not. | 9 (A1) | `commits` N Q QD; `files` N Q QD; `changes` N Q QD |
| 3. The plural is in no text, so the query has no rare-word key. An item with a trigram find of another query word is at the same value as the target and has more evidence. | 4 (A2) | `weighs myself on the bathroom scale` N Q QD; `create a new branches` Q |

#### Cause 1: no lexical find of the target (48 misses)

In each of the 48 misses, the target has no BM25 score and no trigram score
(`explain-a.md`, the columns "BM25" and "Trigram" of the target row are `0.000 (-)`). The
search place of the target is its cosine place. Each item before it is also a cosine-only
item. Two facts make this:

- **The short-text find.** The singular is a word of the id of the target (`pastas` →
  `cookBoilPasta`). `ShortTextMatch` finds a text word that is the query word, that contains
  the query word, or that is one edit from it. A text word that is INSIDE the query word is
  not found (the rule that stops `commit` from finding the value `MIT`). The singular is inside
  the plural (`pasta` is inside `pastas`), so the id is not found, although it is one edit
  from the query word.
- **BM25.** The plural is in no long text (the BM25 terms of the query: "none"). BM25 has no
  stemming, so a long text with the singular gets no score.

With no lexical signal, the query word is not in the lexicon, so `rareWordIDs` gives `nil`
and no item has the key.

#### Cause 2: the rare-word key goes to another item (9 misses)

| Query | The item first (key) | Its long text | The target | The target's place (N / Q / QD) |
|---|---|---|---|---|
| `commits` | `gitRebase` | "Replay your local **commits** on top ..." | `gitCommit` | 4 / 2 / 2 |
| `files` | `fsListDirectory` | "List the **files** in a directory ..." | `fsCopyFile` and 4 more | 2 / 2 / 2 |
| `changes` | `gitStash`, `gitCommit` | "Stash uncommitted **changes** ...", "Record the staged **changes** ..." | `fsChangePermissions` | 3 / 3 / 3 |

The plural is in fewer than one half of the long texts, so it is a rare word. Only the items
with the plural itself have the key, and the key puts them before each other item. The
target has the singular only (in its id and in its long text: "Change the read and write
permissions", "Copy a file"), and it has no lexical find (cause 1). Its cosine place is 1 in
7 of these 9 misses (`explain-a.md`).

#### Cause 3: the query has no rare-word key (4 misses, A2)

| Query | Condition | The item first | Why it is at value 1 | The target |
|---|---|---|---|---|
| `weighs myself on the bathroom scale` | N, Q, QD | `musicPracticeScale` | trigram place 1: "scale" finds the id | `healthWeighIn`: BM25 place 1, cosine place 1 |
| `create a new branches` | Q | `travelRenewPassport` | trigram place 1: "new" is inside the id word `renew` | `gitBranch`: BM25 place 1, cosine place 1 |

The plural (`weighs`, `branches`) and the word `myself` are in no text of the catalog, so
`rareWordIDs` gives `nil` (one query word that is not in the lexicon turns off the key for the
whole query). Each of the two items is at the value 1. The item first has a trigram value too,
so it has more evidence (3.698 or 3.036 against 3.000). The target has no trigram find:
`weigh` is inside `weighs` and `branch` is inside `branches` (cause 1, the short-text find).

### What a plural rule can change

For each of the 61 misses, the table below gives the singular that the S stemmer of Harman
gives (see below) and whether it is an id word of a target.

| The S-stem of the plural | Misses |
|---|---:|
| is an id word of a target (`commits` → `commit`, `cherries` → `cherry`, `changes` → `change`, `weighs` → `weigh`, ...) | 60 |
| is not (`branches` → `branche`: the rule "-es → -e") | 1 |

So a rule with the S stemmer can act on 60 of the 61 misses. It cannot act on
`create a new branches`: the rule "-es → -e" gives `branche`, which is not `branch`.

Source of the S stemmer: Harman, "How effective is suffixing?", JASIS 42(1), 7-15, 1991; the
same table is in Harman, "Automatic Indexing", NIST IR 4873, 1992, Table 3. The rules:

1. A word that ends in "ies", but not "eies" or "aies": "ies" → "y".
2. A word that ends in "es", but not "aes", "ees" or "oes": "es" → "e".
3. A word that ends in "s", but not "us" or "ss": "s" → no letter.

Only the first rule that applies is used, and only for a word of three or more characters
(NIST IR 4873).

## Files

| File | Content |
|---|---|
| `main/prefix-report.md`, `main/prefix-report.json` | The full table of main (the same as main-after-review) |
| `main/prefix-places.txt` | The log lines with a place (the same as main-after-review) |
| `main/explain-a.md` | The facts of each item before the best target, for each of the 61 misses |
