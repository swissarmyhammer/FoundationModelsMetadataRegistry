# The paraphrase rank: the candidates, measured (2026-12-09)

This folder has step 2 of card 01M9BEG0X2B4M0XHEMN8ADAWV4. It is a measurement only. The ranking
rule of `diag/8adawv4` is the rule of main. Each candidate is on its own branch.

Step 1 (`../2026-12-09-paraphrase-diagnosis`) found four causes. These are the candidates for causes
1 and 2. No other rule is measured here.

| Name | Branch (commit) | The change in `RetrievalScorer` |
|---|---|---|
| main | `diag/8adawv4` (434be4f) | none: the rule of main |
| 1a | `cand/8adawv4-1a` (7b12b5c) | the value of a trigram place is the place value times the Dice value |
| 1a-dice | `cand/8adawv4-1a-dice` (4d19eaa) | the value of a trigram place is the Dice value |
| 1b | `cand/8adawv4-1b` (9289b52) | the short kind is the mean over the trigram list and the cosine list that rank the item (`kinds = [short + meaning, words + meaning, meaning]`) |
| 2a | `cand/8adawv4-2a` (9974a3b) | the evidence counts each list one time (the cosine list one time, not two times) |
| 2b | `cand/8adawv4-2b` (1fb0690) | at the same value, the cosine (meaning) value decides, in place of the evidence |
| 1b+2a | `cand/8adawv4-1b-2a` (fa12fe9) | 1b and 2a together |

Each candidate commit also changes `RetrievalScorerReferenceTests` (its copy of the rule) in the same
way. 1b+2a is the combination: 1b is the best candidate of cause 1 that keeps the mixed catalog, and
2a is the only candidate of cause 2 that keeps each test (see "Recommendation").

## Commands

The embedder of the hosts, `erjigit17/embeddinggemma-300m-ane-coreml`, from the local cache (no
download). Each run is in a build slot. Each run is deterministic, and each ran one time.

```sh
# On each branch:
/tmp/sah-build swift test
/tmp/sah-build swift run -c release --package-path Benchmarks PrefixBenchmark \
  --output Benchmarks/Results/2026-12-09-paraphrase-candidates/<name> --signals bm25,trigram,cosine

# One time, on diag/8adawv4 (f23534d): each candidate is a variant of its own copy of the rule.
/tmp/sah-build swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml \
  > Benchmarks/Results/2026-12-09-paraphrase-candidates/mixed-catalog.md
```

| File | What |
|---|---|
| `<name>/prefix-report.md`, `<name>/prefix-report.json` | the prefix report of the candidate |
| `<name>/prefix-places.txt` | the place of each paraphrase and multi-step target, in each condition, and the items before it (the log of `PrefixBenchmark`) |
| `<name>/test-summary.txt` | the result of `swift test`: the three suites of the card, each failure, the total |
| `<name>/commit.txt` | the commit of the run |
| `mixed-catalog.md` | the mixed catalog with each candidate as a variant |

`PrefixBenchmark` now also logs the multi-step targets (commit 434be4f). The main row was run again
after this change.

### MixedCatalogBenchmark has its own copy of the rule

The copy did not have the evidence key. Commit 434be4f (and f23534d for 1b+2a) adds these variants:

- "main: as before, and the evidence at a tie": the rule of main (the long value is the mean of the
  lists that rank the item, or the cosine value; at the same value, the evidence of the registry,
  with the cosine list two times).
- "1a", "1a-dice", "1b", "2a", "2b", "1b+2a": main with the change of the candidate.

A difference from the registry: the copy gives each item its own place in a list. Equal scores do
not share one place. With a real embedder a cosine tie is rare, so this changes little here. The
copy can not measure the constant-embedding case of `NoLostHitTests`; the tests measure it.

## Result

Each cell is the mean reciprocal rank / the part of the targets in the first 5. The three cells
of a column are: no prefix | query prefix | both prefixes. A bold cell is worse than main.

### PrefixBenchmark (`--signals bm25,trigram,cosine`)

| Rule | lexical | paraphrase | multi-step |
|---|---|---|---|
| cosine alone | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.950/1.00 \| 1.000/1.00 \| 0.950/1.00 | 1.000/0.95 \| 0.950/1.00 \| 1.000/1.00 |
| main | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.653/1.00 \| 0.683/1.00 \| 0.658/1.00 | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 |
| 1a | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.933/1.00 \| 1.000/1.00 \| 0.950/1.00 | 1.000/**0.95** \| **0.950**/1.00 \| 1.000/1.00 |
| 1a-dice | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.933/1.00 \| 1.000/1.00 \| 0.950/1.00 | 1.000/**0.95** \| **0.950**/1.00 \| 1.000/1.00 |
| 1b | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.933/1.00 \| 1.000/1.00 \| 0.950/1.00 | 1.000/1.00 \| **0.950**/1.00 \| 1.000/1.00 |
| 2a | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.653/1.00 \| 0.683/1.00 \| 0.658/1.00 | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 |
| 2b | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.925/1.00 \| 1.000/1.00 \| 0.933/1.00 | 1.000/1.00 \| **0.950**/1.00 \| 1.000/1.00 |
| 1b+2a | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.933/1.00 \| 1.000/1.00 \| 0.950/1.00 | 1.000/1.00 \| **0.950**/1.00 \| 1.000/1.00 |

The place of each paraphrase target (the order of the intents of step 1, `gitRevert` first):

| Rule | no prefix | query prefix | both prefixes |
|---|---|---|---|
| main | 5 3 2 2 2 1 1 2 1 1 | 2 3 2 2 2 1 1 2 1 1 | 4 3 2 2 2 1 1 2 1 1 |
| 1a, 1a-dice, 1b, 1b+2a | 3 1 1 1 1 1 1 1 1 1 | 1 1 1 1 1 1 1 1 1 1 | 2 1 1 1 1 1 1 1 1 1 |
| 2a | 5 3 2 2 2 1 1 2 1 1 | 2 3 2 2 2 1 1 2 1 1 | 4 3 2 2 2 1 1 2 1 1 |
| 2b | 4 1 1 1 1 1 1 1 1 1 | 1 1 1 1 1 1 1 1 1 1 | 3 1 1 1 1 1 1 1 1 1 |

With 1a, 1a-dice, 1b and 1b+2a, the only paraphrase target that is not first is `gitRevert`. Before
it are `gitStash` (cause 4, cosine itself) and, with no prefix, `fsDeleteFile` (cause 3, the BM25
word "without"). With 2b, `travelPackBag` (cause 1) is also before it.

The multi-step loss, from `prefix-places.txt`:

- Query prefix, each candidate but 2a: "find the old report and move it to the archive folder".
  `fsMoveFile` goes from place 1 to place 2, behind `fsCopyFile`, which is not a target. This is
  the order of cosine alone (cosine alone has 0.950 here). In main, the BM25 word "move" and the
  trigram text `fsMoveFile` put it first.
- No prefix, 1a and 1a-dice: the second target of the same intent, `fsFindFile`, goes from place 4
  to place 6 (out of the first 5). With 1b and 1b+2a it is at place 5 (in the first 5).

### MixedCatalogBenchmark, "all other queries"

From the table "The order key, with the trigram rule: the labeled catalog" of `mixed-catalog.md`.
"all words of the text" is 1.00/1.00 and "wrong orders" is 0 for each row.

| Rule | one half has a long text, no embedder | one half, embedder | each item has a long text, no embedder | each item, embedder | the cases (MRR), no embedder | the cases (MRR), embedder |
|---|---|---|---|---|---|---|
| main | 0.86/0.94 | 0.80/0.97 | 0.89/0.94 | 0.92/1.00 | 0.88 | 0.92 |
| 1a | **0.80/0.85** | **0.68/0.68** | **0.85/0.91** | **0.91/0.96** | 0.92 | 0.97 |
| 1a-dice | **0.80/0.85** | **0.68/0.68** | **0.85/0.91** | **0.91/0.96** | 0.92 | 0.97 |
| 1b | 0.86/0.94 | **0.79**/0.97 | 0.89/0.94 | **0.91/0.98** | 0.88 | 0.97 |
| 2a | 0.86/0.94 | 0.81/0.97 | 0.89/0.94 | 0.93/1.00 | 0.88 | 0.92 |
| 2b | 0.87/0.94 | 0.80/0.97 | **0.88**/0.94 | 0.92/1.00 | 0.94 | 0.97 |
| 1b+2a | 0.86/0.94 | 0.80/0.97 | 0.89/0.94 | **0.91/0.98** | 0.88 | 0.97 |

With no embedder, 1b, 2a and 1b+2a are the rule of main (with no cosine list, 1b changes nothing,
and the evidence of 2a has the same order). With no long text, an item has only its trigram place:
1a and 1a-dice lower it below an item with a cosine place, so the short items are lost
(0.68/0.68).

## Tests

`/tmp/sah-build swift test` on each branch (527 tests in 59 suites):

| Rule | NoLostHitTests | AgentSearchReproTests | RetrievalScorerReferenceTests | All |
|---|---|---|---|---|
| main | pass | pass | pass | pass |
| 1a | pass | pass | pass | pass |
| 1a-dice | pass | pass | pass | pass |
| 1b | pass | pass | pass | pass |
| 2a | pass | pass | pass | pass |
| 2b | **fail**: `aCosineTieDoesNotPutAnItemWithNoWordFirst` (`page.hits.first?.id == "later-agent"`) | pass | pass | **fail** (1 test) |
| 1b+2a | pass | pass | pass | pass |

Why 2b fails: with a constant embedding, each item has the same cosine value. Then the cosine key
does not decide, and the catalog order puts `first-agent` (no word of the query) before
`later-agent`. The evidence key of main puts the item with the BM25 list first. This is the case
that the evidence key came from (`2026-12-08-fusion-fix`).

The first run of 1a failed `RetrievalScorerReferenceTests` (39 issues, the large catalog): the
scorer computed `trigram * RRF.k / (RRF.k + rank)` and the reference `RRF.k / (RRF.k + rank) *
trigram`. The last bits can differ, and then two near-equal items change places. The commit 7b12b5c uses the
order of the reference; then each test passes. The results above are of 7b12b5c.

## Recommendation

No candidate meets each condition of the card: each candidate that raises the paraphrase rank also
lowers multi-step with the query prefix from 1.000 to 0.950 (one intent, to the value of cosine
alone).

If a person accepts that one loss, use **1b+2a**. The reasons:

1. Paraphrase goes from 0.653 / 0.683 / 0.658 to 0.933 / 1.000 / 0.950. With the query prefix and
   with both prefixes it is equal to cosine alone; with no prefix it is 0.017 below it. The one
   target that is not first (`gitRevert`) is behind causes 3 and 4, which no candidate of this card
   changes.
2. Lexical stays 1.000/1.00. Multi-step stays 1.000/1.00 with no prefix and with both prefixes.
3. Each test passes (NoLostHitTests, AgentSearchReproTests, RetrievalScorerReferenceTests, and the
   full suite).
4. The mixed catalog: with no embedder it is equal to main. With the embedder, one half 0.80/0.97
   (equal to main); each item 0.91/0.98 (main 0.92/1.00, a loss); the cases 0.97 (main 0.92, a gain).
5. 1b+2a and 1b have the same prefix result. 2a takes back the loss of 1b in the mixed catalog with
   one half (0.79 to 0.80).

Why not the others:

- 1a and 1a-dice: the same paraphrase result as 1b, but they lose the short items of the mixed
  catalog (0.80/0.97 to 0.68/0.68) and a multi-step target goes out of the first 5 with no prefix.
- 2b: a lower paraphrase result than 1b (0.925 / 1.000 / 0.933), and it fails NoLostHitTests (a
  documented case).
- 2a alone: no change of the paraphrase rank. It is safe but it does not do the work.

If a person does not accept the multi-step loss, keep the rule of main. This measurement does not
change the ranking.

## Ideas (not measured, not a candidate of this card)

- The evidence key costs the mixed catalog with one half of the items with a long text and the
  embedder: 0.88/0.97 with no tie key ("S2, I, long: the mean of the lists that rank it, or
  cosine", the same run) and 0.80/0.97 with the evidence key ("main"). The copy of the benchmark
  does not share places, so the evidence key there does not have its purpose (the constant
  embedding). Look at which probes it loses before a change.
- The multi-step loss is the order of cosine alone (`fsCopyFile` before `fsMoveFile`). A candidate
  that lowers the trigram value also lowers a right trigram match. A rule that keeps a trigram
  match of a whole query word ("move" in `fsMoveFile`) and lowers only a one-edit find (cause 1c of
  step 1: "back" finds `Pack`, "later" finds `Water`) can act on the wrong finds only.
- Cause 3 (`fsDeleteFile` on "without") stays with each candidate. It is the remaining difference
  from cosine alone with no prefix.
