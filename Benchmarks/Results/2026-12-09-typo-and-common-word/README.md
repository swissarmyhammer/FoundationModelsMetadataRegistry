# The typo set, the common-word probes, the sets A, B and C, and candidate 1d (2026-12-09)

This folder has the measurement of card 01M9BEG0X2B4M0XHEMN8ADAWV4 for candidate 1d. The rule of
`diag/8adawv4` is the rule of main. Each rule ran with the benchmark code of `diag/8adawv4`
(b517fd4) and the `Sources` of its branch, with no commit (`<rule>/commit.txt`).

| Name | Branch (commit) | The short value of a trigram find |
|---|---|---|
| main | `diag/8adawv4` (b517fd4) | the value of its place in the trigram list |
| 1c-dice | `feat/8adawv4-1c-dice` (645923d) | the place value when a word of the query is a whole word of the short text; else the Dice value |
| 1d | `cand/8adawv4-1d` (507aa6b) | the place value when a RARE word of the query is a whole word of the short text, or when a word of the query that the lexicon does not have finds the text; else the Dice value |

## The query sets (`Benchmarks/Sources/BenchmarkSupport/BenchmarkProbes.swift`)

No random number makes a query. Each rule is written in the code and tested
(`BenchmarkProbesTests`).

- Typo set: each lexical, paraphrase and multi-step intent. In the longest word (the first one at
  the same length), the middle letter (index `count / 2`) becomes the next letter of the alphabet
  (`z` becomes `a`). Source of the edit: a wrong letter is one of the four errors of Damerau, the
  source of the one-edit rule of `ShortTextMatch`. The card asked for paraphrase and multi-step;
  the lexical rows are added.
- Common-word probes: each lexical, paraphrase and multi-step intent with one common word at its
  end. The common words are `a` and `in`. `a` is the only word that at least one half of the 62
  blocks have (40 of 62): the line of the scorer (a word is rare when fewer than one half of the
  long texts have it). `the` is in 26 of 62 blocks, so it is a RARE word in this catalog. `in`
  was named by the independent review: it is a word of the ids `travelOnlineCheckIn` and
  `healthWeighIn`, and 13 of the 62 blocks have it. No other id of the catalog has `a` or `the`.
- A1: for each item, each id word after the first (the domain) with at least 3 letters (the
  trigram length) gives its regular plural as the query (a word that ends in `s` gives none). The
  targets are the items whose id has the word. 96 queries, each one time.
- A2: each lexical intent with the first word of its target id in the plural. The labels stay.
- B: the catalog variant "domain value": each item also has the metadata value
  `domain: <BenchmarkDomain.rawValue>`. B1: each domain value alone; the targets are the items of
  the domain; the recall is at the size of the domain. B2: each intent on this catalog; the log
  (`prefix-places.txt`) has the place on the plain catalog as "plain N". B3: the domain value and
  the rarest word of the long text of the item (the rule of `MixedCatalogBenchmark`).
- C: each lexical and multi-step intent and each item name, with its last word cut to each length
  from 3 to its length less one. The rows are by the count of letters cut. The same queries also
  ran on the catalog variant "no long text" (`renderBody` gives `nil`), which has no BM25 and no
  vector: its cosine cell is "-".

`MixedCatalogBenchmark` has the typo set and the common-word probes as the columns "typo" and
"common word" (the same form fits: each is a query with a target). "all other queries" and
"wrong orders" have the same probes as before. The sets A, B and C are not in it: the card asked
for them in `PrefixBenchmark` (the real scorer), and set B needs a metadata value, which the copy
of the rule does not have.

## Commands

```sh
# Each rule (the Sources of its branch on diag/8adawv4 b517fd4, no commit):
/tmp/sah-build swift run -c release --package-path Benchmarks PrefixBenchmark \
  --output Benchmarks/Results/2026-12-09-typo-and-common-word/<rule> --signals bm25,trigram,cosine
# One time, with the variant 1d in the copy of the rule:
/tmp/sah-build swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml > mixed-catalog.md
```

The embedder is `erjigit17/embeddinggemma-300m-ane-coreml` from the local cache (no download).
Each run ran one time.

| File | What |
|---|---|
| `<rule>/prefix-report.md`, `.json` | the prefix report |
| `<rule>/prefix-places.txt` | the place of each target of each logged query, and the items before it |
| `<rule>/commit.txt` | the commit of the run |
| `main/mixed-catalog.md` | `MixedCatalogBenchmark` of step 1 (main and the variants of before) |
| `mixed-catalog.md` | `MixedCatalogBenchmark` with the variant 1d |
| `main/benchmark-test-summary.txt` | `swift test` of the Benchmarks package (81 tests) |
| `1d/test-summary.txt` | `swift test` of the registry on 1d |
| `new-tests.txt` | the new product tests of 1d, run on main and on 1c-dice |

## Step 1: the numbers of main

Each cell is the mean reciprocal rank of the first target / the part of the targets in the first
5 (B1: in the first "domain size"). The three cells are: no prefix | query prefix | query prefix
and document prefix.

| Row | Queries | main | cosine alone |
|---|---:|---|---|
| typo, lexical | 10 | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 0.950/1.00 \| 1.000/1.00 \| 1.000/1.00 |
| typo, paraphrase | 10 | 0.658/1.00 \| 0.675/1.00 \| 0.658/1.00 | 0.950/1.00 \| 0.950/1.00 \| 0.950/1.00 |
| typo, multiStep | 10 | 1.000/0.95 \| 1.000/0.95 \| 1.000/0.95 | 0.950/0.95 \| 0.950/0.95 \| 1.000/0.95 |
| common word, lexical | 20 | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 |
| common word, paraphrase | 20 | 0.628/1.00 \| 0.662/1.00 \| 0.650/1.00 | 0.900/1.00 \| 0.975/1.00 \| 0.950/1.00 |
| common word, multiStep | 20 | 1.000/1.00 \| 1.000/1.00 \| 1.000/1.00 | 1.000/0.97 \| 0.950/1.00 \| 1.000/1.00 |

The mixed catalog of main (`main/mixed-catalog.md`, the form "main: as before, and the evidence
at a tie"; MRR / top 5):

| Catalog | Embedder | typo | common word |
|---|---|---|---|
| one half of the items has a long text | no | 0.56 / 0.75 | 0.55 / 0.75 |
| one half of the items has a long text | yes | 0.61 / 0.86 | 0.60 / 0.87 |
| each item has a long text | no | 0.61 / 0.75 | 0.63 / 0.75 |
| each item has a long text | yes | 0.77 / 0.97 | 0.77 / 1.00 |

The rows of the sets A, B and C of main are in the full table below.

## Step 3: the full table

A bold cell is worse than main (the MRR at 3 decimals, or the recall at 2 decimals).

| Row | Catalog | Queries | Rule | no prefix | query prefix | query prefix and document prefix |
|---|---|---:|---|---|---|---|
| lexical | plain | 10 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| lexical | plain | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| lexical | plain | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| lexical | plain | 10 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| paraphrase | plain | 10 | cosine alone | 0.950/1.00 | 1.000/1.00 | 0.950/1.00 |
| paraphrase | plain | 10 | main | 0.653/1.00 | 0.683/1.00 | 0.658/1.00 |
| paraphrase | plain | 10 | 1c-dice | 0.783/1.00 | 0.850/1.00 | 0.800/1.00 |
| paraphrase | plain | 10 | 1d | 0.653/1.00 | 0.683/1.00 | 0.658/1.00 |
| multiStep | plain | 10 | cosine alone | 1.000/0.95 | 0.950/1.00 | 1.000/1.00 |
| multiStep | plain | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| multiStep | plain | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| multiStep | plain | 10 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| typo, lexical | plain | 10 | cosine alone | 0.950/1.00 | 1.000/1.00 | 1.000/1.00 |
| typo, lexical | plain | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| typo, lexical | plain | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| typo, lexical | plain | 10 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| typo, paraphrase | plain | 10 | cosine alone | 0.950/1.00 | 0.950/1.00 | 0.950/1.00 |
| typo, paraphrase | plain | 10 | main | 0.658/1.00 | 0.675/1.00 | 0.658/1.00 |
| typo, paraphrase | plain | 10 | 1c-dice | 0.850/1.00 | 0.850/1.00 | 0.850/1.00 |
| typo, paraphrase | plain | 10 | 1d | 0.658/1.00 | 0.675/1.00 | 0.658/1.00 |
| typo, multiStep | plain | 10 | cosine alone | 0.950/0.95 | 0.950/0.95 | 1.000/0.95 |
| typo, multiStep | plain | 10 | main | 1.000/0.95 | 1.000/0.95 | 1.000/0.95 |
| typo, multiStep | plain | 10 | 1c-dice | 1.000/0.95 | 1.000/0.95 | 1.000/0.95 |
| typo, multiStep | plain | 10 | 1d | 1.000/0.95 | 1.000/0.95 | 1.000/0.95 |
| common word, lexical | plain | 20 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| common word, lexical | plain | 20 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| common word, lexical | plain | 20 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| common word, lexical | plain | 20 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| common word, paraphrase | plain | 20 | cosine alone | 0.900/1.00 | 0.975/1.00 | 0.950/1.00 |
| common word, paraphrase | plain | 20 | main | 0.628/1.00 | 0.662/1.00 | 0.650/1.00 |
| common word, paraphrase | plain | 20 | 1c-dice | 0.717/1.00 | 0.775/1.00 | 0.750/1.00 |
| common word, paraphrase | plain | 20 | 1d | 0.628/1.00 | 0.662/1.00 | 0.650/1.00 |
| common word, multiStep | plain | 20 | cosine alone | 1.000/0.97 | 0.950/1.00 | 1.000/1.00 |
| common word, multiStep | plain | 20 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| common word, multiStep | plain | 20 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| common word, multiStep | plain | 20 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| A1 plural of an id word | plain | 96 | cosine alone | 0.811/0.89 | 0.890/0.95 | 0.892/0.95 |
| A1 plural of an id word | plain | 96 | main | 0.821/0.92 | 0.886/0.95 | 0.880/0.95 |
| A1 plural of an id word | plain | 96 | 1c-dice | **0.798**/**0.89** | **0.878**/0.95 | **0.875**/0.95 |
| A1 plural of an id word | plain | 96 | 1d | **0.817**/**0.91** | **0.885**/0.95 | 0.880/0.95 |
| A2 plural, lexical | plain | 10 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| A2 plural, lexical | plain | 10 | main | 0.950/1.00 | 0.900/1.00 | 0.950/1.00 |
| A2 plural, lexical | plain | 10 | 1c-dice | 0.950/1.00 | 0.950/1.00 | 0.950/1.00 |
| A2 plural, lexical | plain | 10 | 1d | 0.950/1.00 | 0.950/1.00 | 0.950/1.00 |
| B1 domain value alone | domain value | 8 | cosine alone | 1.000/0.90 | 1.000/0.92 | 1.000/0.93 |
| B1 domain value alone | domain value | 8 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B1 domain value alone | domain value | 8 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B1 domain value alone | domain value | 8 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, lexical | domain value | 10 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, lexical | domain value | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, lexical | domain value | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, lexical | domain value | 10 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | cosine alone | 0.950/1.00 | 1.000/1.00 | 0.950/1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | main | 0.653/1.00 | 0.683/1.00 | 0.658/1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 1c-dice | 0.783/1.00 | 0.850/1.00 | 0.800/1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 1d | 0.653/1.00 | 0.683/1.00 | 0.658/1.00 |
| B2 domain catalog, multiStep | domain value | 10 | cosine alone | 1.000/0.95 | 0.950/1.00 | 1.000/1.00 |
| B2 domain catalog, multiStep | domain value | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B3 domain value and rare word | domain value | 62 | cosine alone | 0.924/1.00 | 0.934/1.00 | 0.952/1.00 |
| B3 domain value and rare word | domain value | 62 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B3 domain value and rare word | domain value | 62 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| B3 domain value and rare word | domain value | 62 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1 | plain | 10 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1 | plain | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1 | plain | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1 | plain | 10 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 2 | plain | 8 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 2 | plain | 8 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 2 | plain | 8 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 2 | plain | 8 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 3 | plain | 5 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 3 | plain | 5 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 3 | plain | 5 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 3 | plain | 5 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 4 | plain | 2 | cosine alone | 0.750/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 4 | plain | 2 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 4 | plain | 2 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 4 | plain | 2 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 5 | plain | 1 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 5 | plain | 1 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 5 | plain | 1 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 5 | plain | 1 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1 | plain | 9 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1 | plain | 9 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 2 | plain | 7 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 2 | plain | 7 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 3 | plain | 5 | cosine alone | 1.000/1.00 | 0.900/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 3 | plain | 5 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 4 | plain | 3 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 4 | plain | 3 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 1 | plain | 58 | cosine alone | 0.961/1.00 | 0.991/1.00 | 0.966/1.00 |
| C partial, name, cut 1 | plain | 58 | main | 0.974/1.00 | 1.000/1.00 | 0.983/1.00 |
| C partial, name, cut 1 | plain | 58 | 1c-dice | 0.974/1.00 | 1.000/1.00 | 0.983/1.00 |
| C partial, name, cut 1 | plain | 58 | 1d | 0.974/1.00 | 1.000/1.00 | 0.983/1.00 |
| C partial, name, cut 2 | plain | 47 | cosine alone | 0.935/0.98 | 0.945/0.98 | 0.951/1.00 |
| C partial, name, cut 2 | plain | 47 | main | 0.968/1.00 | 0.989/1.00 | 0.979/1.00 |
| C partial, name, cut 2 | plain | 47 | 1c-dice | 0.968/1.00 | 0.989/1.00 | 0.979/1.00 |
| C partial, name, cut 2 | plain | 47 | 1d | 0.968/1.00 | 0.989/1.00 | 0.979/1.00 |
| C partial, name, cut 3 | plain | 24 | cosine alone | 0.874/0.92 | 0.902/0.96 | 0.890/1.00 |
| C partial, name, cut 3 | plain | 24 | main | 0.917/1.00 | 0.958/1.00 | 0.938/1.00 |
| C partial, name, cut 3 | plain | 24 | 1c-dice | 0.938/1.00 | 0.958/1.00 | 0.938/1.00 |
| C partial, name, cut 3 | plain | 24 | 1d | 0.917/1.00 | 0.958/1.00 | 0.938/1.00 |
| C partial, name, cut 4 | plain | 13 | cosine alone | 0.881/0.92 | 0.877/1.00 | 0.883/0.92 |
| C partial, name, cut 4 | plain | 13 | main | 0.923/1.00 | 0.923/1.00 | 0.923/1.00 |
| C partial, name, cut 4 | plain | 13 | 1c-dice | 0.923/1.00 | 0.923/1.00 | 0.923/1.00 |
| C partial, name, cut 4 | plain | 13 | 1d | 0.923/1.00 | 0.923/1.00 | 0.923/1.00 |
| C partial, name, cut 5 | plain | 11 | cosine alone | 0.877/0.91 | 0.917/0.91 | 0.920/0.91 |
| C partial, name, cut 5 | plain | 11 | main | 0.955/1.00 | 0.955/1.00 | 0.955/1.00 |
| C partial, name, cut 5 | plain | 11 | 1c-dice | 0.955/1.00 | 0.955/1.00 | 0.955/1.00 |
| C partial, name, cut 5 | plain | 11 | 1d | 0.955/1.00 | 0.955/1.00 | 0.955/1.00 |
| C partial, name, cut 6 | plain | 6 | cosine alone | 0.842/0.83 | 0.847/0.83 | 0.854/0.83 |
| C partial, name, cut 6 | plain | 6 | main | 0.917/1.00 | 0.917/1.00 | 0.917/1.00 |
| C partial, name, cut 6 | plain | 6 | 1c-dice | 0.917/1.00 | 0.917/1.00 | 0.917/1.00 |
| C partial, name, cut 6 | plain | 6 | 1d | 0.917/1.00 | 0.917/1.00 | 0.917/1.00 |
| C partial, name, cut 7 | plain | 2 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 7 | plain | 2 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 7 | plain | 2 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 7 | plain | 2 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8 | plain | 2 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8 | plain | 2 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8 | plain | 2 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8 | plain | 2 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9 | plain | 1 | cosine alone | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9 | plain | 1 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9 | plain | 1 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9 | plain | 1 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 1d | **0.833**/1.00 | **0.833**/1.00 | **0.833**/1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 1d | **0.792**/1.00 | **0.792**/1.00 | **0.792**/1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 1d | **0.767**/1.00 | **0.767**/1.00 | **0.767**/1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 1d | **0.625**/1.00 | **0.625**/1.00 | **0.625**/1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 1d | **0.889**/1.00 | **0.889**/1.00 | **0.889**/1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 1d | **0.929**/1.00 | **0.929**/1.00 | **0.929**/1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 1d | **0.900**/**0.90** | **0.900**/**0.90** | **0.900**/**0.90** |
| C partial, multiStep, cut 4, no long text | no long text | 3 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | main | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 1c-dice | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 1d | 1.000/1.00 | 1.000/1.00 | 1.000/1.00 |

### MixedCatalogBenchmark (`mixed-catalog.md`, "The order key, with the trigram rule")

MRR / top 5. "all words of the text" is 1.00 / 1.00 and "wrong orders" is 0 for each row.

| Rule | Catalog | Embedder | all other queries | typo | common word |
|---|---|---|---|---|---|
| main | one half | no | 0.86 / 0.94 | 0.56 / 0.75 | 0.55 / 0.75 |
| 1c-dice | one half | no | 0.86 / 0.94 | **0.55 / 0.72** | 0.55 / 0.75 |
| 1d | one half | no | 0.86 / 0.94 | 0.56 / 0.75 | 0.55 / 0.75 |
| main | one half | yes | 0.80 / 0.97 | 0.61 / 0.86 | 0.60 / 0.87 |
| 1c-dice | one half | yes | 0.80 / 0.97 | 0.61 / **0.85** | 0.60 / 0.87 |
| 1d | one half | yes | 0.80 / 0.97 | 0.61 / 0.86 | 0.60 / 0.87 |
| main | each item | no | 0.89 / 0.94 | 0.61 / 0.75 | 0.63 / 0.75 |
| 1c-dice | each item | no | 0.89 / 0.94 | 0.61 / **0.72** | 0.63 / 0.75 |
| 1d | each item | no | 0.89 / 0.94 | 0.61 / 0.75 | 0.63 / 0.75 |
| main | each item | yes | 0.92 / 1.00 | 0.77 / 0.97 | 0.77 / 1.00 |
| 1c-dice | each item | yes | 0.93 / 1.00 | 0.81 / 0.97 | 0.79 / 1.00 |
| 1d | each item | yes | 0.92 / 1.00 | 0.77 / 0.97 | 0.77 / 1.00 |

The cases (MRR), no embedder | embedder: main 0.88 | 0.92; 1c-dice 0.92 | 0.97; 1d 0.92 | 0.97.

## Tests

`/tmp/sah-build swift test` on 1d: 540 tests in 63 suites pass, with NoLostHitTests,
AgentSearchReproTests, RetrievalScorerReferenceTests and EmbeddingMonotonyTests
(`1d/test-summary.txt`). The new product tests (`new-tests.txt`):

| Test | main | 1c-dice | 1d |
|---|---|---|---|
| `TrigramPlaceScenarioTests.aTypoOfANamePutsItsItemOverTheFillers` ("deploi") | pass | **fail** (`filler-0` first) | pass |
| `TrigramPlaceScenarioTests.aCommonWholeWordDoesNotKeepThePlace` ("back the files") | fail (`the-pack` 1.0, Dice 0.333) | fail (the same) | pass |
| `TrigramPlaceScenarioTests.aOneEditFindOfAKnownWordIsBehindTheMeaning` (back / Pack) | fail (`travel-pack-bag` 2, `undo` 3) | pass | pass |
| `ShortTextMatchTests.aJoinedPairIsNotAWholeWord` | does not compile (no `match(of:)`) | pass | pass |
| `ShortTextMatchTests.aShortEqualWordIsAWholeWord` | does not compile | pass | pass |
| `ShortTextPlaceRuleTests` (4 tests) | does not compile | does not compile (no `PlaceRule`) | pass |

## Result

1. Paraphrase: 1d is EQUAL to main (0.653 | 0.683 | 0.658), and it loses the full gain of 1c-dice
   (0.783 | 0.850 | 0.800). The same in "typo, paraphrase", "common word, paraphrase" and "B2,
   paraphrase". Cause: the wrong finds of cause 1c are finds of query words that the catalog
   does not have. No block and no id has "back", "later" or "take", so rule (b) of 1d calls them
   typos and keeps the place value of `travelPackBag` ("back"), `healthDrinkWater` and
   `gardenWaterRoots` ("later"), and `musicMakePlaylist` ("take" is one edit from "make"). A test
   of the lexicon can not tell a typo of a catalog word from a real word that the catalog does
   not have. (The review said that "back" is in the lexicon. That is not true for this catalog.)
2. Set C on the catalog with no long text: 1d is worse than main in each cell of
   "C partial, lexical" (cut 1 to 4) and "C partial, multiStep" (cut 1 to 3). Cause: the decision
   for `N = 0`. With no long text, no word is rare, so each find of a known word has its Dice
   value. A partial word ("folde") is not in the lexicon, so its find keeps its place value and
   goes over the right item: "copy this file to another folde" puts `fsCompressFolder` before
   `fsCopyFile`. 1c-dice and main have no loss here.
3. A1 (the plural of an id word): 1c-dice and 1d are worse than main with no prefix and with the
   query prefix (1d: 0.817/0.91 and 0.885; main 0.821/0.92 and 0.886). Cause: a plural finds an
   id only through a joined pair of words ("tracks" in `healthTrackSleep` as "tracksleep"); that
   is a longer-word find of a known word, so it has its Dice value. Example: "tracks" puts
   `healthTrackSleep` at place 8 (main: 2).
4. The typo set: each rule is equal to main in "typo, lexical" and "typo, multiStep". The typo
   set does not show the "deploi" defect of 1c-dice: a typo query of this set has other words
   that BM25 and cosine read. The product test `aTypoOfANamePutsItsItemOverTheFillers` holds it.
5. The common-word probes: each rule is equal to main or better. No id of this catalog has `a`,
   and `in` finds `travelOnlineCheckIn` and `healthWeighIn` as a whole word; no target moved
   down.
6. The mixed catalog: 1d is equal to main in each cell, and the cases are 0.92 | 0.97 (main
   0.88 | 0.92). 1c-dice is worse than main in the typo column with no embedder.
7. Lexical, multi-step, A2, B1, B2 lexical and multi-step, B3 and set C on the plain catalog:
   each rule is equal to main or better.

### Answer

Yes. 1d is worse than main in 3 cells of A1 and in each cell of 7 rows of set C on the catalog
with no long text, and it has no paraphrase gain over main. 1c-dice is worse than main in A1
(4 cells) and in the typo column of the mixed catalog, and it fails the "deploi" and
"back the files" tests.

### The two rules of the review (R1, R2)

- R1 (`rareWordIDs` gives `nil` when one query word is not in the lexicon): 1d does not use
  `rareWordIDs` for its whole-word fact. It tests each word alone (`RetrievalScorer.isRare`), so a
  typo in the query does not turn off the whole-word fact of the other words. The key "the items
  with each rare word are first" still has R1: a typo turns it off for the whole query, as on main.
- R2 (the document frequency counts long texts only): a word that only short texts have has
  `n = 0`, so it is rare when the catalog has a long text, and its whole-word find keeps the place
  value. A word that many short texts have but no long text has (for example a shared tag) is
  thus not common for 1d. Set B shows no loss from this: the domain value is in the short texts of
  each item, and B1, B2 and B3 are equal to main. With no long text (`N = 0`), no word is rare
  (result 2).

### Not measured

- A decision for `N = 0` in which each known word counts as rare (so 1d is the rule of 1c-dice
  and a typo find with no long text) can remove result 2. It is not measured.
- Result 1 is a limit of rule (b) as the card states it, not of the `N = 0` decision.
