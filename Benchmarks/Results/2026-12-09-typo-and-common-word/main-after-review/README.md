# main after the review (2026-12-09)

This folder has the run of the rule of main after the fixes of the independent review of the
benchmark code (card 01M9BEG0X2B4M0XHEMN8ADAWV4). The `Sources` of the registry are the rule of
main (c4bcd92) and the `@_spi(Measurement)` door `explainRetrieval`. The ranking rule did not
change. The benchmark code is commit 14b589f on `diag/8adawv4` (`commit.txt`). The folder has the
same files as `../main/`, and `test-summary.txt` (the registry suite).

## Commands

```sh
# From the registry folder. The remote Mac copies only the folder of the command, so the
# Benchmarks package builds there only with --package-path from the registry folder.
/tmp/sah-build-remote swift test --package-path Benchmarks      # benchmark-test-summary.txt
/tmp/sah-build-remote swift test                                # test-summary.txt
# PrefixBenchmark writes its result files, so it ran on this Mac:
/tmp/sah-build swift run -c release --package-path Benchmarks PrefixBenchmark \
  --output Benchmarks/Results/2026-12-09-typo-and-common-word/main-after-review \
  --signals bm25,trigram,cosine
/tmp/sah-build swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --host-embedder > mixed-catalog.md
```

The embedder is `erjigit17/embeddinggemma-300m-ane-coreml` from the local cache (no download).
`prefix-places.txt` has the lines of the log of `PrefixBenchmark` with a place.

PrefixBenchmark ran two times. The first run wrote no key for a `nil` value in the JSON. The
code then got an encoder that writes `null`, and the second run made the files here. The
markdown of the two runs is the same. MixedCatalogBenchmark ran one time on the remote Mac
(`runner@m3u1.local`, which has the embedder) and one time on this Mac. The remote output had
log lines in the table text (the remote Mac sends the log to the same stream), so the file here
is from this Mac. The tables of the two runs are the same.

## Tests

| Suite | Result |
|---|---|
| Benchmarks package | 93 tests in 9 suites pass (`benchmark-test-summary.txt`; `../main/`: 81) |
| Registry | 528 tests in 59 suites pass (`test-summary.txt`) |

## The copy of the rule and the registry

The form "main" of `MixedCatalogBenchmark` is now `MainRuleCopy` (`BenchmarkSupport`). It has
the find rule of `ShortTextMatch` (no last-letter exception) and one shared place for equal
scores. Its order is the order of `MetadataSearcher` for each of the 367 query texts, in each of
the 3 rounds, with no embedder and with the embedder (`mixed-catalog.md`, the list at the start).
`MainRuleCopyTests` holds the same check with no embedder, with an embedder of letter counts and
with a constant embedder. No difference is known.

## The batch of the query vectors (finding 9)

`../main/` embedded all query texts in one batch. The places of each line of
`../../2026-12-09-paraphrase-candidates/main/prefix-places.txt` are the same in `../main/`, and
the MRR of each row of that earlier report is the same. Now the program embeds the labeled
intents in one batch as before, and the derived queries in a second batch. It also writes the
largest difference of the cosine of a labeled intent and an item between the two forms: 0 in
each of the 3 conditions (`prefix-report.md`). Thus the one batch did not change the cosine
values on this Mac.

## The numbers that changed against `../main/`

### PrefixBenchmark

| Condition | Row | Ranking | `../main/` | here |
|---|---|---|---|---|
| no prefix | A1 plural of an id word | cosine | 0.811 / 0.89 | 0.820 / 0.90 |
| no prefix | A1 plural of an id word | search | 0.821 / 0.92 | 0.826 / 0.92 |
| query prefix | A1 plural of an id word | cosine | 0.890 / 0.95 | 0.893 / 0.95 |
| query prefix | A1 plural of an id word | search | 0.886 / 0.95 | 0.893 / 0.95 |
| query prefix and document prefix | A1 plural of an id word | cosine | 0.892 / 0.95 | 0.894 / 0.95 |
| query prefix and document prefix | A1 plural of an id word | search | 0.880 / 0.95 | 0.887 / 0.95 |

Cause: the query "tracks" now has two targets, `healthTrackSleep` ("track") and `musicMixTracks`
("tracks"). `musicMixTracks` is at search place 1 in each condition, so the reciprocal rank of
"tracks" is 1. This is the only new line of `prefix-places.txt` (3 lines, one for each
condition). No other line of `prefix-places.txt` changed.

Other changes, with no new number:

- The JSON: the cosine rows of the catalog "no long text" have `null` for `meanReciprocalRank`
  and `recall` (`../main/` had numbers there, and its markdown had "-"). The key
  `partOfTargetsInFirst5` is now `recall`; `recallAt` gives its cut (5, or "domain size" for B1).
- The markdown has the MRR definition, the cosine difference of the batch, the id words that set
  A skips (`in`: fewer than 3 letters; `compress`, `permissions`, `eggs`, `cucumbers`, `seeds`,
  `roots`, `tomatoes`, `tracks`, `taxes`: end in `s`) and the table of set C.
- Set A2 has the same 10 queries: no lexical intent has a word of fewer than 3 letters or
  punctuation next to an id word.
- Set C: 3 cut queries make a whole id word of an item that is not a target:
  `commit my staged change` (fsChangePermissions), `record a vocal and then mix the track` and
  `music mix track` (healthTrackSleep). The rows keep them.

### MixedCatalogBenchmark: the rule of main

The table "The rule of main: the labeled catalog" (MRR / top 5; a probe is one query with one
target):

| Catalog | Embedder | Column | `../main/` ("main: as before, and the evidence at a tie") | here ("main") |
|---|---|---|---|---|
| one half of the items has a long text | no | common word | 0.55 / 0.75 | 0.54 / 0.75 |
| each item has a long text | no | typo | 0.61 / 0.75 | 0.63 / 0.75 |

Each other cell, the wrong orders and the cases (MRR 0.88 | 0.92; wrong orders 1 | 1) are the
same. Cause: the old form was not the rule of main in two points. It found a plural through the
last-letter exception (`commits` found `commit`), and equal scores had their own places. The
two changed cells are with no embedder, where equal trigram and BM25 scores are frequent. The
run does not separate the effect of each point.

Removed: the forms "main now: one trigram, A", the S2 forms and the candidates 1a, 1a-dice, 1b,
2a, 2b, 1b+2a, 1c, 1c+2a, 1c-dice and 1d. Their numbers stay in `../main/mixed-catalog.md`,
`../mixed-catalog.md` (40b8ddf) and `../../2026-12-09-paraphrase-candidates/mixed-catalog.md`
(0edc48d). The find rule "as before, but the query word with no last letter is found" (S2) is
removed from the tables "When a short field is found" and "Single cases". The other rows of these
two tables did not change.

### MixedCatalogBenchmark: the rules of 2026-12-06

These rules now use the shared places of the registry, and the value `RRF.k / (RRF.k + place)`
of a place (a constant factor of `1 / (RRF.k + place)`, which changes no order of these rules).
The cells below changed. Cause: equal scores now share one place, so an item at a tie gets the
value of the first item of the tie.

| Table | Rule | Column | main/ | main-after-review/ |
|---|---|---|---|---|
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | name, long | 1.00 / 1.00 | 0.99 / 1.00 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | typo, long | 0.67 / 0.78 | 0.68 / 0.78 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | common word, short | 0.10 / 0.10 | 0.10 / 0.09 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | all words of the text | 0.96 / 1.00 | 0.95 / 0.99 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | typo | 0.43 / 0.53 | 0.44 / 0.53 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | common word | 0.39 / 0.44 | 0.39 / 0.43 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the lists | wrong orders | 31 | 32 |
| one half of the items has a long text: BM25 and trigram, no embedder | mean of the possible lists | paraphrase, long | 0.14 / 0.10 | 0.13 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | mean of the possible lists | typo, long | 0.61 / 0.70 | 0.62 / 0.70 |
| one half of the items has a long text: BM25 and trigram, no embedder | mean of the possible lists | typo | 0.63 / 0.75 | 0.64 / 0.75 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | name, long | 1.00 / 1.00 | 0.99 / 1.00 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | typo, long | 0.67 / 0.78 | 0.68 / 0.78 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | common word, short | 0.10 / 0.10 | 0.10 / 0.09 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | all words of the text | 0.96 / 1.00 | 0.95 / 0.99 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | typo | 0.43 / 0.53 | 0.44 / 0.53 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | common word | 0.39 / 0.44 | 0.39 / 0.43 |
| one half of the items has a long text: BM25 and trigram, no embedder | sum of the kinds | wrong orders | 31 | 32 |
| one half of the items has a long text: BM25 and trigram, no embedder | mean of the possible kinds | paraphrase, long | 0.14 / 0.10 | 0.13 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | mean of the possible kinds | typo, long | 0.61 / 0.70 | 0.62 / 0.70 |
| one half of the items has a long text: BM25 and trigram, no embedder | mean of the possible kinds | typo | 0.63 / 0.75 | 0.64 / 0.75 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind | paraphrase, short | 0.11 / 0.20 | 0.09 / 0.20 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind | multiStep, short | 0.55 / 0.95 | 0.54 / 0.95 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind | typo, short | 0.51 / 0.80 | 0.50 / 0.80 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind | common word, short | 0.46 / 0.76 | 0.45 / 0.76 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind | all words of the text | 0.95 / 1.00 | 0.94 / 0.99 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | paraphrase, short | 0.10 / 0.10 | 0.08 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | paraphrase, long | 0.16 / 0.10 | 0.15 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | multiStep, short | 0.43 / 0.95 | 0.42 / 0.90 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | typo, short | 0.45 / 0.75 | 0.44 / 0.72 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | common word, short | 0.40 / 0.72 | 0.40 / 0.71 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | common word, long | 0.70 / 0.75 | 0.69 / 0.74 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | typo | 0.55 / 0.75 | 0.55 / 0.74 |
| one half of the items has a long text: BM25 and trigram, no embedder | best kind, more words at a tie | common word | 0.55 / 0.74 | 0.55 / 0.72 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind | paraphrase, short | 0.11 / 0.20 | 0.09 / 0.20 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind | multiStep, short | 0.55 / 0.95 | 0.54 / 0.95 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind | typo, short | 0.51 / 0.80 | 0.50 / 0.80 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind | common word, short | 0.46 / 0.76 | 0.45 / 0.76 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | paraphrase, short | 0.10 / 0.10 | 0.08 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | paraphrase, long | 0.16 / 0.10 | 0.15 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | multiStep, short | 0.43 / 0.95 | 0.42 / 0.90 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | typo, short | 0.45 / 0.75 | 0.44 / 0.72 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | common word, short | 0.40 / 0.72 | 0.40 / 0.71 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | common word, long | 0.70 / 0.75 | 0.69 / 0.74 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | typo | 0.55 / 0.75 | 0.55 / 0.74 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, more words at a tie | common word | 0.55 / 0.74 | 0.55 / 0.72 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | paraphrase, short | 0.10 / 0.10 | 0.08 / 0.10 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | multiStep, short | 0.41 / 0.95 | 0.41 / 0.90 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | misspelled name, long | 0.97 / 1.00 | 0.98 / 1.00 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | typo, short | 0.43 / 0.75 | 0.42 / 0.75 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | typo, long | 0.66 / 0.75 | 0.68 / 0.75 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | common word, short | 0.36 / 0.72 | 0.35 / 0.71 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | typo | 0.54 / 0.75 | 0.55 / 0.75 |
| one half of the items has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | common word | 0.53 / 0.74 | 0.52 / 0.73 |
| one half of the items has a long text: BM25 and trigram, no embedder | more words first, then best kind | multiStep, short | 0.31 / 0.55 | 0.30 / 0.55 |
| one half of the items has a long text: BM25 and trigram, no embedder | more words first, then best kind | typo | 0.50 / 0.57 | 0.49 / 0.57 |
| one half of the items has a long text: BM25, embedding and trigram | sum of the lists | paraphrase, long | 0.27 / 0.40 | 0.29 / 0.40 |
| one half of the items has a long text: BM25, embedding and trigram | mean of the possible lists | paraphrase, long | 0.17 / 0.20 | 0.16 / 0.10 |
| one half of the items has a long text: BM25, embedding and trigram | mean of the possible lists | typo, long | 0.64 / 0.75 | 0.64 / 0.72 |
| one half of the items has a long text: BM25, embedding and trigram | mean of the possible lists | common word, long | 0.65 / 0.76 | 0.65 / 0.74 |
| one half of the items has a long text: BM25, embedding and trigram | mean of the possible lists | typo | 0.65 / 0.78 | 0.64 / 0.76 |
| one half of the items has a long text: BM25, embedding and trigram | mean of the possible lists | common word | 0.65 / 0.78 | 0.65 / 0.77 |
| one half of the items has a long text: BM25, embedding and trigram | sum of the kinds | paraphrase, long | 0.23 / 0.40 | 0.28 / 0.40 |
| one half of the items has a long text: BM25, embedding and trigram | sum of the kinds | misspelled name, long | 0.97 / 1.00 | 0.94 / 1.00 |
| one half of the items has a long text: BM25, embedding and trigram | sum of the kinds | one word of the text, long | 0.89 / 0.98 | 0.88 / 0.97 |
| one half of the items has a long text: BM25, embedding and trigram | sum of the kinds | all other queries | 0.52 / 0.52 | 0.51 / 0.52 |
| one half of the items has a long text: BM25, embedding and trigram | sum of the kinds | all words of the text | 0.88 / 0.97 | 0.88 / 0.96 |
| one half of the items has a long text: BM25, embedding and trigram | mean of the possible kinds | paraphrase, short | 0.19 / 0.30 | 0.20 / 0.30 |
| one half of the items has a long text: BM25, embedding and trigram | best kind | paraphrase, short | 0.16 / 0.30 | 0.17 / 0.30 |
| one half of the items has a long text: BM25, embedding and trigram | best kind | one word of the text, long | 0.94 / 1.00 | 0.93 / 0.98 |
| one half of the items has a long text: BM25, embedding and trigram | best kind | common word, long | 0.68 / 0.81 | 0.69 / 0.82 |
| one half of the items has a long text: BM25, embedding and trigram | best kind | all words of the text | 0.94 / 1.00 | 0.94 / 0.99 |
| one half of the items has a long text: BM25, embedding and trigram | best kind, more words at a tie | common word, long | 0.71 / 0.81 | 0.71 / 0.82 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind | paraphrase, short | 0.16 / 0.30 | 0.17 / 0.30 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind | common word, long | 0.68 / 0.81 | 0.69 / 0.82 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind, more words at a tie | common word, long | 0.71 / 0.81 | 0.71 / 0.82 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind, the other kind at a tie | paraphrase, long | 0.22 / 0.40 | 0.23 / 0.50 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind, the other kind at a tie | common word, long | 0.71 / 0.81 | 0.72 / 0.85 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind, the other kind at a tie | all other queries | 0.90 / 0.95 | 0.90 / 0.96 |
| one half of the items has a long text: BM25, embedding and trigram | each word first, then best kind, the other kind at a tie | common word | 0.63 / 0.81 | 0.63 / 0.82 |
| one half of the items has a long text: BM25, embedding and trigram | best kind, short value by Dice | multiStep, long | 0.79 / 0.90 | 0.78 / 0.90 |
| one half of the items has a long text: BM25, embedding and trigram | best kind, short value by Dice | misspelled name, long | 0.93 / 0.98 | 0.94 / 0.98 |
| one half of the items has a long text: BM25, embedding and trigram | best kind, short value by Dice | typo, long | 0.70 / 0.80 | 0.71 / 0.80 |
| one half of the items has a long text: BM25, embedding and trigram | best kind, short value by Dice | wrong orders | 5 | 6 |
| each item has a long text: BM25 and trigram, no embedder | sum of the lists | name, long | 0.99 / 1.00 | 0.98 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | sum of the lists | misspelled name, long | 0.93 / 1.00 | 0.94 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | sum of the lists | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| each item has a long text: BM25 and trigram, no embedder | sum of the lists | typo, long | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | sum of the lists | all words of the text | 0.96 / 1.00 | 0.95 / 0.99 |
| each item has a long text: BM25 and trigram, no embedder | sum of the lists | typo | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible lists | name, long | 0.99 / 1.00 | 0.98 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible lists | misspelled name, long | 0.93 / 1.00 | 0.94 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible lists | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible lists | typo, long | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible lists | all words of the text | 0.96 / 1.00 | 0.95 / 0.99 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible lists | typo | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | sum of the kinds | name, long | 0.99 / 1.00 | 0.98 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | sum of the kinds | misspelled name, long | 0.93 / 1.00 | 0.94 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | sum of the kinds | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| each item has a long text: BM25 and trigram, no embedder | sum of the kinds | typo, long | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | sum of the kinds | all words of the text | 0.96 / 1.00 | 0.95 / 0.99 |
| each item has a long text: BM25 and trigram, no embedder | sum of the kinds | typo | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible kinds | name, long | 0.99 / 1.00 | 0.98 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible kinds | misspelled name, long | 0.93 / 1.00 | 0.94 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible kinds | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible kinds | typo, long | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible kinds | all words of the text | 0.96 / 1.00 | 0.95 / 0.99 |
| each item has a long text: BM25 and trigram, no embedder | mean of the possible kinds | typo | 0.61 / 0.70 | 0.62 / 0.70 |
| each item has a long text: BM25 and trigram, no embedder | best kind | paraphrase, long | 0.10 / 0.20 | 0.11 / 0.20 |
| each item has a long text: BM25 and trigram, no embedder | best kind | one word of the text, long | 0.94 / 1.00 | 0.94 / 0.98 |
| each item has a long text: BM25 and trigram, no embedder | best kind | all words of the text | 0.95 / 1.00 | 0.94 / 0.99 |
| each item has a long text: BM25 and trigram, no embedder | each word first, then best kind | paraphrase, long | 0.10 / 0.20 | 0.11 / 0.20 |
| each item has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | misspelled name, long | 0.94 / 1.00 | 0.95 / 1.00 |
| each item has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | typo, long | 0.62 / 0.78 | 0.64 / 0.78 |
| each item has a long text: BM25 and trigram, no embedder | each word first, then best kind, the other kind at a tie | typo | 0.62 / 0.78 | 0.64 / 0.78 |
| each item has a long text: BM25, embedding and trigram | sum of the lists | misspelled name, long | 0.91 / 0.98 | 0.91 / 0.97 |
| each item has a long text: BM25, embedding and trigram | sum of the lists | all other queries | 0.88 / 0.95 | 0.88 / 0.94 |
| each item has a long text: BM25, embedding and trigram | mean of the possible lists | misspelled name, long | 0.91 / 0.98 | 0.91 / 0.97 |
| each item has a long text: BM25, embedding and trigram | mean of the possible lists | all other queries | 0.88 / 0.95 | 0.88 / 0.94 |
| each item has a long text: BM25, embedding and trigram | sum of the kinds | misspelled name, long | 0.93 / 1.00 | 0.92 / 0.98 |
| each item has a long text: BM25, embedding and trigram | sum of the kinds | all other queries | 0.89 / 0.95 | 0.88 / 0.95 |
| each item has a long text: BM25, embedding and trigram | mean of the possible kinds | misspelled name, long | 0.93 / 1.00 | 0.92 / 0.98 |
| each item has a long text: BM25, embedding and trigram | mean of the possible kinds | all other queries | 0.89 / 0.95 | 0.88 / 0.95 |
| each item has a long text: BM25, embedding and trigram | best kind | one word of the text, long | 0.92 / 1.00 | 0.91 / 0.98 |
| each item has a long text: BM25, embedding and trigram | best kind | all words of the text | 0.93 / 1.00 | 0.93 / 0.99 |
| each item has a long text: BM25, embedding and trigram | more words first, then best kind | common word, long | 0.63 / 0.75 | 0.63 / 0.74 |
| each item has a long text: BM25, embedding and trigram | more words first, then best kind | common word | 0.63 / 0.75 | 0.63 / 0.74 |
| each item has a long text: BM25, embedding and trigram | best kind, short value by Dice | typo, long | 0.62 / 0.72 | 0.63 / 0.72 |
| each item has a long text: BM25, embedding and trigram | best kind, short value by Dice | typo | 0.62 / 0.72 | 0.63 / 0.72 |
