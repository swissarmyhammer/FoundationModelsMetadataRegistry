# Plural candidates (card 01M9EANVKNS5TMAX3QH43PW642, step 2)

This folder has the measurement of three candidates for set A (the plural of an id word). Each
candidate is a local branch from `diag/43pw642` (bc39fd3, main 66e631a). The rule in `Sources`
of `diag/43pw642` stays the rule of main. Nothing is merged or pushed. A fourth candidate,
s-find-2 (`cand/43pw642-s-find-2`, from s-find), has the corrections of a review of s-find; its
files are in `s-find-2/`, and each table has its column. s-find-3 (`cand/43pw642-s-find-3`) is
s-find-2 on main 7bdb30f, with the corrections of a review of s-find-2; it gives the files of
s-find-2. s-find-4 (`cand/43pw642-s-find-4`) is s-find-3 on main a359ea0, with the gate of the
mixed catalog (9d712bf) and one order key in the trigram list. Its files, and the files of main
a359ea0 and of s-find-3 with the gate, are in `s-find-4/`. s-find-4 is compared with main
a359ea0, not with main-after-review, and each of its runs is on m3u1.

The baseline is `../2026-12-09-typo-and-common-word/main-after-review/` (the step 1 run of
`diag/43pw642` gives the same table and the same places file:
`../2026-12-09-plural-diagnosis/README.md`).

## The source of each rule

All candidates use the S stemmer of Harman: Harman, "How effective is suffixing?", JASIS 42(1),
7-15, 1991. Lucene has the same stemmer in `org.apache.lucene.analysis.en.EnglishMinimalStemmer`,
and its class doc names this paper. (s-find to s-find-2 also gave Harman, "Automatic Indexing",
NIST IR 4873, 1992, Table 3, as a second source. That source was second-hand, so s-find-3 does
not give it.)
It is one function, `SStem.stem` (`Sources/FoundationModelsMetadataRegistry/Catalog/SStem.swift`),
with a test for each rule and each exception (`SStemTests`):

1. A word that ends in "ies", but not "eies" or "aies": "ies" becomes "y".
2. A word that ends in "es", but not "aes", "ees" or "oes": "es" becomes "e".
3. A word that ends in "s", but not "us" or "ss": "s" is removed.

Only the first rule whose ending the word has is used: a word with an exception of that rule
does not change ("trees" stays, rule 3 does not apply). A word of fewer than three characters
does not change. Up to s-find-2, the source of this guard was second-hand (the step 1 README,
which gives NIST IR 4873). On s-find-3 the source is Lucene `EnglishMinimalStemmer.stem`:
`if (len < 3 || s[len - 1] != 's') return len`. Lucene also uses rule 1 only on a word of more
than three characters (`len > 3`). `SStem` does not have that second guard: it changes the word
"ies" into "y" (`SStemTests.rule1IesBecomesY`), and Lucene keeps "ies". Each other word gets the
stem that Lucene gives. The code did not change; only its doc names the sources.
On s-find, s-lexical and s-both, `MainRuleCopy.sStem` (`BenchmarkSupport`) is a copy for
`MixedCatalogBenchmark` (`MainRuleCopyTests.theStemIsTheSStem`). On s-find-2 there is no copy:
`SStem` is `@_spi(Measurement)` public, and `MainRuleCopy` calls `SStem.stem`.

| Name | Branch (commit) | Change |
|---|---|---|
| s-find | `cand/43pw642-s-find` (0ecc4cc) | `ShortTextMatch` also finds a short-text word that is the S-stem of a query word |
| s-lexical | `cand/43pw642-s-lexical` (4116c47) | the index terms, the BM25 terms of the query and the rare-word test use the S-stem of each word |
| s-both | `cand/43pw642-s-both` (660de88) | s-find and s-lexical |
| s-find-2 | `cand/43pw642-s-find-2` (59136a3, from s-find) | s-find with the corrections of a review: a stem finds a text word only when it shares a trigram with the query word, and the Dice value of the words counts each text word one time |
| s-find-3 | `cand/43pw642-s-find-3` (39ce29e, on main 7bdb30f) | s-find-2 with the corrections of a review of s-find-2 (doc, tests, benchmark helpers, `--places`); the rule of s-find-2 |
| s-find-4 | `cand/43pw642-s-find-4` (31de994, on main a359ea0; review fixes 47ab0e5, aa0dd94) | s-find-3; in the trigram list, an item whose best short text a word finds is before an item whose best short text only the stem finds |

The common commit of the stemmer is 043e761 (on each branch; on s-lexical it is cherry-picked
as a new commit).

### s-find: a find by the S-stem counts as a find by an equal word

On main, an equal word gives no special value: each find gives the Dice value of the trigrams.
Thus "counts as an equal word" means three things:

- The find needs no shared trigram (a stem of fewer than three letters, such as `it` of `its`,
  has no trigram).
- The rule "a text word inside the query word is not found" does not stop it.
- When the query and the text share no trigram, the stem is a shared word in the Dice value of
  the words.

Why: the S stemmer makes the plural and the singular one index term, so for Harman they are one
word. The stem is inside the query word only by the plural ending. Another word inside the
query word stays not found: `commits` does not find `MIT` or `comm` (`ShortTextStemTests`).

A stem can share no trigram with its query word (`fly` of `flies`). The stored trigrams of a text
cannot find it, so the scorer looks for it as a term
(`ShortTextMatch.wordsWithNoSharedTrigram`, which replaces `wordsWithNoTrigram`).
`ShortTextStemTests.theSearchFindsAStemThatSharesNoTrigramWithTheQuery` tests this.

`RetrievalScorerReferenceTests`: the reference calls `ShortTextMatch.score(of:)`, so it changes
with s-find and needs no edit. `MainRuleCopy.isFound` and `MainRuleCopy.shortValue` change in the
same way; `MainRuleCopyTests.theFindRuleIsTheRuleOfShortTextMatch` now expects that `commits`
finds `commit` (it expected the opposite on main).

### s-find-2: the corrections of the review of s-find

A review of s-find found two defects in `ShortTextMatch` (and the same in `MainRuleCopy`):

1. The Dice value of the words can be more than 1. `shared` counted the query words, and two
   query words of one stem find one text word: "it its" and the text "it" gave 1.333. s-find-2
   uses the shared words of the two sets of words (as main), so each text word counts one time
   and the value is from 0 to 1 (`ShortTextStemTests.theWordDiceValueOfTwoQueryWordsAndOneTextWordIsAtMostOne`;
   up to s-find-2 its name was `theValueOfTwoQueryWordsOfOneStemIsAtMostOne`, but "it its" does not
   reach the stem: the stem `it` has no trigram. s-find-3 adds
   `twoQueryWordsWithOneStemFindATextWordWithAValueOfAtMostOne`: "queries querys" and the text
   "query", which only the stem finds).
2. A find by the stem skipped the shared-trigram check and the rule "a text word inside the query
   word is not found". A stem of one or two letters has no trigram and gave wrong finds: "ios"
   found `IO` (1.0) and `fileIO`, "its" found `it` (1.0), "has" found `ha` (1.0). s-find-2: a
   stem finds a text word only when the stem shares a trigram with the query word (the trigram is
   the unit of the rule already; no new constant). `fly` of `flies` shares no trigram, so it is
   not found now, and `ShortTextMatch.wordsWithNoTrigram` replaces `wordsWithNoSharedTrigram`
   again (a stem that finds shares a trigram with the query, so the stored trigrams find it).
   `ShortTextStemTests.aStemThatSharesNoTrigramWithItsQueryWordIsNotFound` tests the five cases;
   "pastas" still finds `cookBoilPasta`.

A stem that shares a trigram with its query word also shares a trigram with a text that has the
stem as one word, so the value of that text is the trigram Dice value; the Dice value of the
words reads only equal words. A named limit stays: the S stemmer reads only the ending of a
word, so "news" finds `createNew` and "lens" finds `strLen` (an error of the stemmer itself,
Harman). There is no list of words for it.

### s-find-3: s-find-2 on main 7bdb30f, with the corrections of a review of s-find-2

`cand/43pw642-s-find-3` is s-find-2 rebased onto main 7bdb30f (which has the cursor fix
548a3bb and b7c01c7). The rebase had no conflict. The rule of `ShortTextMatch` and of `SStem`
does not change. The commits after the rebase:

| Commit | Change |
|---|---|
| d335ac2 | The doc of `ShortTextMatch` names the limits of the S-stem: `news` finds `createNew`, `lens` finds `strLen`, and `boxes` does not find `box` (the stem is `boxe`). The long sentences are split. The doc of `SStem` gives "cherries" as an example of rule 1. The source of the guard of three characters is Lucene `EnglishMinimalStemmer` (see "The source of each rule"). New tests: the stem path with two query words of one stem, the limits, and the monotony of a stem find. |
| eede967 | `ExplanationTable.facts(of:)` and `ExplanationTable.table(_:isTarget:)` replace the copies in `ParaphraseExplain` and `PrefixBenchmark`. `PrefixBenchmark` has no force unwrap. |
| dc18a94 | `MixedCatalogBenchmark --places "query=target;..."` writes the place of each target in the order of `MetadataSearcher`. |

The new monotony test is `ShortTextStemTests.anItemWithAStemFindIsNotBelowAnEqualItemWithNoFind`.
Two items have the same block, and only `cookBoilPasta` has the stem `pasta` of "pastas". The
other item is first in the catalog and first by its id. Thus a tie, or a stem find that lowers
an item, puts the other item first. A check with the stem find turned off (`findingStem` gives
`nil`, not committed) makes this test and the other three new stem tests fail (6 issues).

Tests on s-find-3 (remote, `SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all`): registry
552 tests pass; Benchmarks 99 tests pass.

**s-find-3 gives the same files as s-find-2.** `PrefixBenchmark` ran on this Mac (the commands
below). Each of the 2718 place lines is the same. The two reports differ only in the date and the
load average:

```
$ diff s-find-2/prefix-places.txt s-find-3-run/prefix-places.txt
(status 0)
$ diff s-find-2/prefix-report.md s-find-3-run/prefix-report.md
3c3
< Date: 2026-12-10T13:14:56Z
---
> Date: 2026-12-10T14:27:22Z
10c10
< Load average (1 / 5 / 15 min): start 24.4 / 19.4 / 17.0, end 16.1 / 17.9 / 16.5.
---
> Load average (1 / 5 / 15 min): start 10.5 / 16.7 / 16.4, end 9.5 / 15.8 / 16.1.
(status 1)
$ diff s-find-2/prefix-report.json s-find-3-run/prefix-report.json
2542c2542
<   "date" : "2026-12-10T13:14:56Z",
---
>   "date" : "2026-12-10T14:27:22Z",
2548,2550c2548,2550
<     16.091796875,
<     17.90283203125,
<     16.52880859375
---
>     9.48388671875,
>     15.796875,
>     16.0810546875
2553,2555c2553,2555
<     24.3955078125,
<     19.416015625,
<     16.99267578125
---
>     10.49072265625,
>     16.65234375,
>     16.38427734375
(status 1)
$ diff s-find-2/mixed-catalog.md s-find-3-run/mixed-catalog.md
(status 0)
```

`MixedCatalogBenchmark` of s-find-3 ran on m3u1 (32 cores). Its report is the same as
`s-find-2/mixed-catalog.md`, byte for byte. Thus each cell of each table in this README is the
same for s-find-3 as for s-find-2, and there is no `s-find-3/` folder.

### s-find-3: the places under the rule that ships (MetadataSearcher)

**Under the rule that ships, `fsListDirectory` leaves place 1 for "list files"**: in the round of
the layout "one half of the items has a long text" where `fsListDirectory` has no long text,
place 1 → 5 (no embedder) and 2 → 8 (embedder). In each other catalog it stays at place 1.

These places are from `MetadataSearcher` (`MixedCatalogBenchmark --places`), not from the copy of
the rule or from the trigram-alone table. The mixed catalog of `MixedCatalogBenchmark`, embedder
`erjigit17/embeddinggemma-300m-ane-coreml`. main is 7bdb30f with the commit of `--places` added
(dc18a94; it changes no rule). Both ran on m3u1 (32 cores, load 47 to 52 at the start).

| Catalog | Round | Embedder | Query | Target | The target has its long text | main 7bdb30f | s-find-3 |
|---|---:|---|---|---|---|---:|---:|
| one half of the items has a long text | 1 | no | `list files` | `fsListDirectory` | yes | 1 | 1 |
| one half of the items has a long text | 1 | yes | `list files` | `fsListDirectory` | yes | 1 | 1 |
| one half of the items has a long text | 2 | no | `list files` | `fsListDirectory` | no | 1 | **5** |
| one half of the items has a long text | 2 | yes | `list files` | `fsListDirectory` | no | 2 | **8** |
| each item has a long text | 1 | no | `list files` | `fsListDirectory` | yes | 1 | 1 |
| each item has a long text | 1 | yes | `list files` | `fsListDirectory` | yes | 1 | 1 |
| one half of the items has a long text | 1 | no | `files` | `fsCopyFile` | no | 2 | 2 |
| one half of the items has a long text | 1 | yes | `files` | `fsCopyFile` | no | 5 | 5 |
| one half of the items has a long text | 2 | no | `files` | `fsCopyFile` | yes | 1 | 1 |
| one half of the items has a long text | 2 | yes | `files` | `fsCopyFile` | yes | 1 | 1 |
| each item has a long text | 1 | no | `files` | `fsCopyFile` | yes | 2 | 2 |
| each item has a long text | 1 | yes | `files` | `fsCopyFile` | yes | 3 | 3 |
| one half of the items has a long text | 1 | no | `files` | `fsMoveFile` | yes | 3 | 3 |
| one half of the items has a long text | 1 | yes | `files` | `fsMoveFile` | yes | 2 | 2 |
| one half of the items has a long text | 2 | no | `files` | `fsMoveFile` | no | 2 | 2 |
| one half of the items has a long text | 2 | yes | `files` | `fsMoveFile` | no | 6 | 6 |
| each item has a long text | 1 | no | `files` | `fsMoveFile` | yes | 3 | 3 |
| each item has a long text | 1 | yes | `files` | `fsMoveFile` | yes | 2 | 2 |

Why no gate table showed the move of `fsListDirectory`: "list files" is a probe of the kind "two
words of the text". The tables of the rule of main leave out such a probe when its target has
no long text (`MixedCatalogBenchmark/main.swift`, `longTextKinds`). The trigram-alone diagnostic
table ranks a catalog in which no item has a long text, by the short fields alone. There the
same probe moves from place 1 to place 5 (its cell 0.79 → 0.78 above).

The query "files" in `PrefixBenchmark` (the search of `MetadataSearcher`, the labeled catalog),
from the place lines of a run of each branch on m3u1. The places of main 7bdb30f are the same
as those of main-after-review (66e631a, this Mac) for these rows. A place in **bold** is worse
than main.

| Condition | Target | main 7bdb30f | s-find-3 |
|---|---|---:|---:|
| no prefix | `fsCopyFile` | 3 | **4** |
| no prefix | `fsMoveFile` | 2 | 2 |
| query prefix | `fsCopyFile` | 5 | 4 |
| query prefix | `fsMoveFile` | 2 | **3** |
| query prefix and document prefix | `fsCopyFile` | 4 | 4 |
| query prefix and document prefix | `fsMoveFile` | 2 | 2 |

The runs on m3u1 and on this Mac give a few different cosine places (the same commit gives
`cosine 5` here and `cosine 4` there for "commit my work and tag it as a relfase"). Thus this
table compares the two branches on one Mac only.

The cost (`ScaleBenchmark`) of s-find-3 is not measured here. The coordinator asked to measure it
after the fix of card q9mpt0d merges, against that main. No timing run was made.

### s-lexical: what it changes and what it costs

- `PreparedFeatures` keeps the S-stem of each token (long text and short texts) as the term.
  The length of a long text does not change.
- `RetrievalScorer.queryTerms` and `rareWordIDs` use the S-stem of each query word.
- `SearchPlan` (`IndexedTextTest`, the plain word of a filter): the term is now the stem of more
  than one word, so the term alone does not prove the token. The test looks up the stem and then
  ALWAYS reads the text. On main, a filter of one word did not read the text. This is a cost for
  each filter word. `StemmedTermTests.aFilterWordIsStillAWholeToken` tests that `commit` does not
  pass an item with only `commits`.
- `CatalogFileFormat.version` is 4: a stored catalog of version 3 has other terms, so it is
  dropped and built again one time.
- `RetrievalScorerReferenceTests`: the reference uses the S-stem of each token for BM25 and the
  rare-word test (the same change). `MainRuleCopy.order` uses the S-stem for BM25 and the rare-word
  key; "has each word" (the wrong orders) still reads the whole tokens.
- Index cost (`ScaleBenchmark`, 100,000 items, one run each, on this Mac under load):

| Measurement | main (`diag/43pw642`) | s-lexical |
|---|---:|---:|
| build, embed and merge of the catalog (stub embedder) | 5332 ms | 9167 ms |
| first snapshot after the build | 2583 ms | 144 ms |
| resident memory after the build | 1598 MiB | 1260 MiB |
| stored catalog | 666 MiB | 666 MiB |

  The stored catalog is the same size to 1 MiB: the vectors (768 floats for each item) are most of
  it. The times are one run each with a load average from 14 to 28 (other builds), and the two
  runs do not agree in the same direction (build slower, snapshot faster), so they do not show a
  cost. A stem is one call for each token at the build; the lexicon has fewer or the same distinct
  terms. A firm time needs a quiet Mac.

  The run did not finish: on BOTH branches, the first search of `ScaleBenchmark` (limit = catalog
  size) ran more than 8 minutes at one core in `MetadataSearcher.Ranked.cursors(after:of:)`
  (`MetadataSearcher+Query.swift:402`, `cursor(afterFirst:of:)` :415, `keys(of:)` :377; a
  `sample` of the process). I stopped the two runs (my own tasks). On 2026-12-07 the slowest search
  was 170.7 ms (`../2026-12-07-scale/README.md`). This is code of main, not of a candidate. It is
  not examined here.

### The gate: two words of the text, the target has no long text

Before this gate, the tables of the rule of main in `MixedCatalogBenchmark` left out each probe
of the kind "two words of the text" whose target has no long text. Thus no gate cell counted the
move of `fsListDirectory` above. Commit 9d712bf adds a permanent column to the table "The rule
of main: the labeled catalog": "two words of the text, the target has no long text". Only the
layout "one half of the items has a long text" has such probes (one half of the targets in each
round); the layout "each item has a long text" shows `-`. These probes do not count in "wrong
orders", so that count has the probes of before. `MixedCatalog.mainRuleColumn(of:targetHasLongText:)`
gives the column of a probe (`MixedCatalogColumnTests`). The gate commit changes no rule. It is
on the branch directly after the benchmark commits and before the rule commits, so the commit
9d712bf has the `Sources` of main a359ea0.

The gate cell (MRR / part in the first 5), each on m3u1, embedder
`erjigit17/embeddinggemma-300m-ane-coreml`. A cell in **bold** is worse than main.

| Embedder | main a359ea0 (9d712bf) | s-find-3 (3427c25) | s-find-4 (31de994) |
|---|---:|---:|---:|
| no | 0.79 / 0.79 | **0.78** / 0.79 | 0.79 / 0.79 |
| yes | 0.53 / 0.79 | 0.53 / **0.77** | 0.53 / 0.79 |

Commit 47ab0e5 (after a review of s-find-4) adds a second count beside the gate column: the
wrong orders of the gate probes (an item with each word of the query behind an item without).
The count "wrong orders" stays as before. The count of the gate probes, on m3u1 (main: 9d712bf
with 47ab0e5; s-find-4: aa0dd94):

| Embedder | main a359ea0 | s-find-4 |
|---|---:|---:|
| no | 0 | 0 |
| yes | 0 | 0 |

The files `s-find-4/mixed-catalog.md` and `s-find-4/main-a359ea0/mixed-catalog.md` are from these
runs. Each other line of the two reports is the same as in the first runs (31de994 and 9d712bf).

Files: `s-find-4/main-a359ea0/mixed-catalog.md`, `s-find-4/s-find-3-gate/mixed-catalog.md`,
`s-find-4/mixed-catalog.md`.

### s-find-4: a word find is before a stem find in the trigram list

`cand/43pw642-s-find-4` is s-find-3 rebased onto main a359ea0 (the commits of `syntaxText` are
on main; they do not touch the rank), with the gate commit, and commit 31de994. A stem find still
counts as a find: the item is in the trigram list, so the recall of s-find stays. But
`ShortTextMatch` now tells how the query finds a text (`Find`: `none`, `stem`, `word`). `word` is
a rule of main: the query word, a word that contains it, or a word one edit from it. The value of
a text is its find, then its Dice value, and the best text of an item is the best value. The
trigram list puts each item whose best text a word finds before each item whose best text only
the stem finds. There is no weight and no new number.

**Where the key is.** The key is before the Dice value in the trigram list only. It is NOT before
the fused value. A key before the fused value (as the rare-word key `rareWordIDs`) would put an
item whose short text only the stem finds below an item with a word find, also when its long
text or its embedding gives it the better value. That would lower an item that the long list or
the cosine list ranks. In the trigram list, the key changes only the short kind, and the value of
an item is the best value of its kinds, so the long kind and the meaning kind of an item do not
change. For each item that a rule of main finds, the place in the trigram list is the place of
main, so no item has a lower value than on main. Tests:
`ShortTextStemTests.anItemWithAWordFindIsBeforeAnItemWithOnlyAStemFind` ("list files",
`fsListDirectory` before `fsCopyFile`; it fails with the rule of s-find-3, `fsCopyFile` first),
`theStemKeyDoesNotLowerAnItemThatItsLongTextRanks` (an item with a stem-only id and "files" in its
long text stays first; a key before the fused value puts it second),
`aTextThatAWordFindsIsBeforeATextThatOnlyTheStemFinds`, and the existing monotony tests
(`EmbeddingMonotonyTests`, `anItemWithAStemFindIsNotBelowAnEqualItemWithNoFind`). The reference
(`RetrievalScorerReferenceTests`) and `MainRuleCopy` have the same key; `MainRuleCopy` has the
same order as `MetadataSearcher` for 367 of 367 queries in each round. The row "(main)" of the
trigram-alone table uses the key too.

Tests on s-find-4 (remote m3u1, `SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all`):
registry 569 tests pass; Benchmarks 104 tests pass (`s-find-4/test-summary.txt`).

**Each cell that moves against main** (main a359ea0 with the gate, 9d712bf; both on m3u1).
PrefixBenchmark, all 3 conditions, all rows: only A1 and A2 move, and each one is better. Each
other row has the same cell.

| Condition | Row | main a359ea0 | s-find-4 |
|---|---|---:|---:|
| no prefix | A1 plural of an id word | 0.826 / 0.92 | 0.983 / 1.00 |
| no prefix | A2 plural, lexical | 0.950 / 1.00 | 1.000 / 1.00 |
| query prefix | A1 plural of an id word | 0.893 / 0.95 | 0.983 / 1.00 |
| query prefix | A2 plural, lexical | 0.900 / 1.00 | 0.950 / 1.00 |
| query prefix and document prefix | A1 plural of an id word | 0.887 / 0.95 | 0.983 / 1.00 |
| query prefix and document prefix | A2 plural, lexical | 0.950 / 1.00 | 1.000 / 1.00 |

These are the A1 and A2 cells of s-find-2 and s-find-3: the gain is kept in full.

MixedCatalogBenchmark: each cell of the rule of main (the labeled catalog with the gate column,
and the cases) is the same as main. Two lines of the diagnostic tables move, and neither is
worse:

| Table | Line | Cell | main a359ea0 | s-find-4 |
|---|---|---|---|---|
| trigram alone | (main) | lexical | 1.00 / 1.00 / 2.8 | 1.00 / 1.00 / 2.9 |
| trigram alone | (main) | paraphrase | 0.10 / 0.10 / 2.0 | 0.10 / 0.10 / 2.1 |
| trigram alone | (main) | two words of the text | 0.79 / 0.79 / 1.2 | 0.79 / 0.79 / 1.3 |
| trigram alone | (main) | common word | 0.63 / 0.75 / 3.9 | 0.63 / 0.75 / 4.0 |
| single cases | `commits` / `commit` | (main) | no | yes |

Only the count of items found changes in the trigram-alone row (the stem finds more items); its
MRR and its part found are the same. s-find-3 had MRR 0.78 in "two words of the text"; s-find-4
has 0.79, as main. The single case is the stem find itself.

**The places under the rule that ships** (`MixedCatalogBenchmark --places`, `MetadataSearcher`,
m3u1). Each place of s-find-4 is the place of main. A place in **bold** is worse than main.

| Catalog | Round | Embedder | Query | Target | Long text | main a359ea0 | s-find-3 | s-find-4 |
|---|---:|---|---|---|---|---:|---:|---:|
| one half has a long text | 1 | no | `list files` | `fsListDirectory` | yes | 1 | 1 | 1 |
| one half has a long text | 1 | yes | `list files` | `fsListDirectory` | yes | 1 | 1 | 1 |
| one half has a long text | 2 | no | `list files` | `fsListDirectory` | no | 1 | **5** | 1 |
| one half has a long text | 2 | yes | `list files` | `fsListDirectory` | no | 2 | **8** | 2 |
| each item has a long text | 1 | no | `list files` | `fsListDirectory` | yes | 1 | 1 | 1 |
| each item has a long text | 1 | yes | `list files` | `fsListDirectory` | yes | 1 | 1 | 1 |
| one half has a long text | 1 | no | `files` | `fsCopyFile` | no | 2 | 2 | 2 |
| one half has a long text | 1 | yes | `files` | `fsCopyFile` | no | 5 | 5 | 5 |
| one half has a long text | 2 | no | `files` | `fsCopyFile` | yes | 1 | 1 | 1 |
| one half has a long text | 2 | yes | `files` | `fsCopyFile` | yes | 1 | 1 | 1 |
| each item has a long text | 1 | no | `files` | `fsCopyFile` | yes | 2 | 2 | 2 |
| each item has a long text | 1 | yes | `files` | `fsCopyFile` | yes | 3 | 3 | 3 |
| one half has a long text | 1 | no | `files` | `fsMoveFile` | yes | 3 | 3 | 3 |
| one half has a long text | 1 | yes | `files` | `fsMoveFile` | yes | 2 | 2 | 2 |
| one half has a long text | 2 | no | `files` | `fsMoveFile` | no | 2 | 2 | 2 |
| one half has a long text | 2 | yes | `files` | `fsMoveFile` | no | 6 | 6 | 6 |
| each item has a long text | 1 | no | `files` | `fsMoveFile` | yes | 3 | 3 | 3 |
| each item has a long text | 1 | yes | `files` | `fsMoveFile` | yes | 2 | 2 | 2 |

The query "files" in PrefixBenchmark (the place lines, both on m3u1):

| Condition | Target | main a359ea0 | s-find-4 |
|---|---|---:|---:|
| no prefix | `fsCopyFile` | 3 | **4** |
| no prefix | `fsMoveFile` | 2 | 2 |
| query prefix | `fsCopyFile` | 5 | 4 |
| query prefix | `fsMoveFile` | 2 | **3** |
| query prefix and document prefix | `fsCopyFile` | 4 | 4 |
| query prefix and document prefix | `fsMoveFile` | 2 | 2 |

These are the places of s-find-3. The key does not change them (see "The 2 place lines that go
down" below). The cause: in the catalog of
PrefixBenchmark the only short text of an item is its id (no domain), so no item has a word find
for "files". Each fs item has only the stem find (`file`), and the Dice value orders them:
`fsFindFile` ("fs find file") moves before `fsCopyFile` and `fsMoveFile`. The row A1 is better in
each condition (its MRR reads the best target of the query). Of the 2718 place lines, 65 move (set A
queries only): 63 to a better place, and the 2 lines above to a worse place.

The cost (`ScaleBenchmark`) is in "s-find-4: the cost" below, after the rebase onto main 6d46310
(card q9mpt0d).

### s-find-4 after the rebase onto main 6d46310 (card q9mpt0d)

`cand/43pw642-s-find-4` is rebased onto main 6d46310 (a4ccaf9). Main 6d46310 has the work of card
q9mpt0d: `ShortTextMatch.mayFind(_:)` rules out an id when no word hash or trigram hash of the
query is a hash of the id (`ShortTextHashes`). A stem find stays exact under this rule-out: the
candidate word of the text is the stem, and the stem shares a trigram with its query word
(`findingStem(of:trigrams:)`), so the hash of that trigram is in the hashes of the query and of
the id. The query hashes need no stem. Test: `ShortTextStemTests.theHashesDoNotRuleOutAStemFind`
(pastas/`cookBoilPasta`, cherries/`cookPickCherry`, commits/`gitCommit`, news/`createNew`). The
matched key `id` of a stem find goes through `mayFind` (`SearchPlan.isIDFound`), and
`PluralQueryTests.thePluralOfAnIdWordFindsTheItemByItsID` checks it. During the rebase, the
intermediate commit of s-find (6105e2e, a stem with no shared trigram) puts the stems in the
query hashes, so that commit is exact too; from the commit of s-find-2 (4ec88f9) on, the words
alone are sufficient.

The rebase gives each commit a new sha. The sections above name the shas from before the rebase
(on main a359ea0). The map:

| Commit | Before the rebase (on a359ea0) | After the rebase (on 6d46310) |
|---|---|---|
| the gate | 9d712bf (also branch `measure/43pw642-gate`) | 330a00d |
| s-find-3, README | 3427c25 | c90d1fc |
| s-find-4, the rule | 31de994 | 3591a9a |
| s-find-4, the results | dadc1f9 | f4eabbf |
| the count of the gate probes | 47ab0e5 | a790b61 |
| ExplanationTableTests, MainRuleCopy.places labels | aa0dd94 | 52c123a |
| README after the review | b16c8ec | b6a1f44 |

Tests on a4ccaf9 (remote m3u1, `SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all`): registry
589 tests pass; Benchmarks 104 tests pass.

The cell check, on m3u1 (`s-find-4/after-rebase/`). main 6d46310 is d714908: the `Sources` of main
6d46310 with the benchmark commits, the gate and the gate count (a detached commit).

- s-find-4 after the rebase against s-find-4 before it (aa0dd94): each of the 2718 place lines has
  the same place, each cell of `prefix-report.md` is the same, and `mixed-catalog.md` and
  `places.md` are the same, byte for byte.
- main 6d46310 against main a359ea0 (9d712bf with the gate count): the same place lines, the same
  `mixed-catalog.md` and the same `places.md`.
- s-find-4 against main 6d46310: only the cells A1 and A2 differ, each one better, as in the table
  of s-find-4 above.

### s-find-4: the cost (ScaleBenchmark), against main 6d46310

One exclusive sitting on m5u1 (`SAH_REMOTE_EXCLUSIVE=1 /tmp/sah-build-remote sh sfind4-scale.sh`,
the script is `s-find-4-cost/sfind4-scale.sh`):

1. It built `ScaleBenchmark` in release for main (d714908: the `Sources` of main 6d46310, with the
   benchmark commits, in a nested copy of the registry folder) and for s-find-4 (ad478bd).
2. It recorded the load of m5u1 just before the first timed run, after the build: 4.90 / 9.30 /
   14.58 (1 / 5 / 15 min). After the last run: 2.00 / 2.51 / 6.43.
3. It ran main 3 times, then s-find-4 3 times, one after the other. No other run was on m5u1.

Each run is a corpus of 100,000 items. Each search has a limit of the catalog size, and each one
has 100,000 matches. `ScaleCorpus.queries` gives 3 queries of 1, 2, 3 and 4 random words, and 2
fixed queries. Each cell below is the max / the median of the 3 queries of that word count in one
run, in ms (`s-find-4-cost/scale_table.py`, from the table "Searches" of each `scale-report.md`).

| Branch | Run | 1 words max / median | 2 words max / median | 4 words max / median |
|---|---:|---:|---:|---:|
| main | 1 | 159.5 / 158.4 | 169.0 / 163.8 | 163.9 / 162.3 |
| main | 2 | 153.3 / 152.0 | 151.2 / 149.7 | 158.5 / 157.5 |
| main | 3 | 158.7 / 152.2 | 153.2 / 147.3 | 161.1 / 156.0 |
| s-find-4 | 1 | 159.6 / 152.0 | 154.8 / 151.1 | 163.7 / 161.1 |
| s-find-4 | 2 | 157.1 / 155.8 | 154.3 / 152.8 | 160.0 / 159.5 |
| s-find-4 | 3 | 162.7 / 153.9 | 159.8 / 157.7 | 167.4 / 162.9 |

| Words | Value | main: min–max of the 3 runs (spread) | s-find-4: min–max (spread) | s-find-4 mean − main mean |
|---|---|---|---|---:|
| 1 | max | 153.3–159.5 (6.2) | 157.1–162.7 (5.6) | +2.6 |
| 1 | median | 152.0–158.4 (6.4) | 152.0–155.8 (3.8) | -0.3 |
| 2 | max | 151.2–169.0 (17.8) | 154.3–159.8 (5.5) | -1.5 |
| 2 | median | 147.3–163.8 (16.5) | 151.1–157.7 (6.6) | +0.3 |
| 4 | max | 158.5–163.9 (5.4) | 160.0–167.4 (7.4) | +2.5 |
| 4 | median | 156.0–162.3 (6.3) | 159.5–162.9 (3.4) | +2.6 |

The spread is the max minus the min of the 3 runs of one branch: the noise. In each row, s-find-4
minus main (the mean of the 3 runs) is between −1.5 ms and +2.6 ms. That is less than the spread
of main and less than the spread of s-find-4 in the same row (3.4 ms to 17.8 ms). The ranges of
the two branches overlap in each row. **s-find-4 is not slower than main by more than the noise**
for the queries of 1, 2 and 4 words.

The gate values of the report (all 14 queries; `searchMaxMilliseconds` and
`searchMedianMilliseconds` of `scale-report.json`):

| Branch | Run 1 | Run 2 | Run 3 | Mean | Spread |
|---|---:|---:|---:|---:|---:|
| main, max | 195.9 | 196.5 | 197.2 | 196.5 | 1.3 |
| s-find-4, max | 203.5 | 192.7 | 202.9 | 199.7 | 10.8 |
| main, median | 158.4 | 152.0 | 153.2 | 154.5 | 6.4 |
| s-find-4, median | 154.8 | 155.8 | 159.2 | 156.6 | 4.4 |

The max of the 14 is the query `habriguJo failed` (3 words after the split of `habriguJo`) in
each run. Its mean is 3.2 ms higher for s-find-4. That is more than the spread of main (1.3 ms)
but less than the spread of s-find-4 (10.8 ms), and run 2 of s-find-4 (192.7 ms) is lower than
each run of main. Each run passes the limit of 300 ms (`Result: pass`).

### The 2 place lines that go down

`fsFindFile` goes above `fsCopyFile` (3 → 4, no prefix) and above `fsMoveFile` (2 → 3, query
prefix). `fsFindFile` is itself a target of "files" (5 → 3, and 4 → 2 with the query prefix): a
tie among file items, not a fault.

Three examples of the 63 place lines that go up (no prefix, `prefix-places.txt` of
`s-find-4/main-a359ea0/` and of `s-find-4/`):

| Query | Target | main a359ea0 | s-find-4 |
|---|---|---:|---:|
| `pastas` | `cookBoilPasta` | 6 | 1 |
| `books` | `travelBookFlight` | 13 | 1 |
| `cherries` | `gitCherryPick` | 6 | 1 |

## The answer

| Gate | s-find | s-lexical | s-both | s-find-2 | s-find-4 (against main a359ea0) |
|---|---|---|---|---|---|
| PrefixBenchmark: a cell worse than main-after-review | none | B3 in each of the 3 conditions | B3 in each of the 3 conditions | none | none |
| PrefixBenchmark: a cell better | A1 and A2, each condition (6) | A1, each condition (3) | A1 and A2, each condition (6) | A1 and A2, each condition (6) | A1 and A2, each condition (6) |
| MixedCatalogBenchmark, the rule of main (labeled catalog and cases) | the same in each cell | worse: "all words of the text" and wrong orders (each item has a long text, embedder); case wrong orders 1 → 2 | the same 3 cells worse | the same in each cell | the same in each cell, with the gate column |
| MixedCatalogBenchmark, the table "trigram alone, over the short fields" | worse in 1 cell: "two words of the text", row "(main)", MRR 0.79 → 0.78 | the same as main | worse in the same 1 cell | worse in the same 1 cell (the same report as s-find) | the same MRR and part found in each cell; only the count of items found grows |
| MixedCatalogBenchmark, the gate (two words of the text, the target has no long text) | not measured | not measured | not measured | not measured | the same as main |
| Registry suite | pass (542 tests) | FAIL: `ShortAndLongTextTests.anItemWithNoLongTextIsNotBehindItemsInMoreLists` (541 tests, 1 issue) | FAIL: the same test (546 tests, 1 issue) | pass (543 tests) | pass (569 tests) |
| Benchmarks tests | pass (94) | pass (94) | pass (94) | pass (94) | pass (104) |
| The new product test "commits" puts gitCommit first | fails | passes | passes | not run (not on the branch, as s-find) | not run (not on the branch) |
| The new product test "pastas" finds cookBoilPasta by its id | passes | fails | passes | passes | passes |

**No candidate is better in some cells and worse in NONE.** Thus main stays.

s-find-4 (31de994, see above) is better in A1 and A2 in each condition, and the same as main in
each other cell of PrefixBenchmark and of the rule of main, with the new gate column. In the
trigram-alone table only the count of items found grows. Its only worse numbers are two places of
one target in PrefixBenchmark ("files": `fsCopyFile` 3 → 4, `fsMoveFile` 2 → 3), the same as
s-find-3; their cells (A1) are better.

s-find-3 has each cell of s-find-2 (the same files; see "s-find-3" above). Under the rule that
ships, it moves `fsListDirectory` for "list files" from place 1 to place 5 (no embedder) and from
place 2 to place 8 (embedder), in the round of the mixed catalog where that item has no long
text. No gate table counts that round.

- s-lexical and s-both are rejected: they are worse in B3 and in the mixed catalog, and they fail an
  existing product test.
- s-find is worse in no cell of the PrefixBenchmark table and in no cell of the rule of main in the
  mixed catalog. It is worse in one cell of the mixed catalog report: the table "When a short
  field is found: trigram alone, over the short fields", column "two words of the text", row "as
  before, and not a field inside the query word (main)": MRR 0.79 → 0.78 (items found 1.2 → 1.3).
  That table ranks the short fields by the trigram signal alone, with no BM25, cosine or rare-word
  key. The gate says "no regression in the mixed catalog", so this cell counts, and I do not
  release it. A person decides if this table is part of the gate. If it is not, s-find (source:
  the S stemmer of Harman, JASIS 42(1), 7-15, 1991) is better in 6 cells and worse in none.
- s-find-2 has the same tables as s-find in each cell: the same PrefixBenchmark report (each of
  the 2718 lines of `prefix-places.txt` has the same place) and the same `mixed-catalog.md`. The
  probes of the benchmarks do not reach the two corrected cases (a stem that shares no trigram
  with its query word, or a Dice value of the words above 1). Thus s-find-2 is worse in the same one cell of the trigram-alone
  table, and it has the same two losses of a target place (`fsCopyFile` 3 → 4, `fsMoveFile`
  2 → 3, below). It does not have the wrong finds of s-find ("ios" → `IO`, "its" → `it`, "has" →
  `ha`), and its value of a short text stays from 0 to 1.

### The trigram-alone diagnostic table: each cell that changes

The table "When a short field is found: trigram alone, over the short fields" of
`mixed-catalog.md`, row "as before, and not a field inside the query word (main)". Each cell of
the report is: MRR / part of the targets that are found / items found. These are the only cells
of that row that change (`diff` of `../2026-12-09-typo-and-common-word/main-after-review/mixed-catalog.md`
and `s-find-2/mixed-catalog.md`). The cell in **bold** is worse than main. More items found is
not a worse cell by itself. In the columns lexical, paraphrase and common word, the MRR and the
part found stay the same.

| Column | Value | main-after-review | s-find, s-find-2 |
|---|---|---:|---:|
| lexical | items found | 2.8 | 2.9 |
| paraphrase | items found | 2.0 | 2.1 |
| two words of the text | MRR | 0.79 | **0.78** |
| two words of the text | items found | 1.2 | 1.3 |
| common word | items found | 3.9 | 4.0 |

### Why each cell is worse

- s-find, the trigram-alone cell. That table is a diagnostic: it ranks the found short fields
  by the raw trigram Dice value alone (`MixedCatalogBenchmark/main.swift`, the `Trigram.dice` of
  each field that `Found.passes`), with no BM25, cosine, rare-word key or Dice value of the
  words. The probe that moves is "list files" (target `fsListDirectory`, the two rarest words of
  its long text): place 1 → 5. On main, the query already finds all 9 fs items through the
  domain field `fileSystem` (the two words "file system" with no space are "filesystem", which
  contains "files"), and `musicMakePlaylist` ("playlist" contains "list"); `fsListDirectory` is
  first at 0.26, each other fs item has 0.24 from the domain field. With s-find, "files" also
  finds the id word `file` (its S-stem) of `fsCopyFile`, `fsMoveFile`, `fsDeleteFile`,
  `fsFindFile` and `financeFileTaxes`, and the Dice value of "list files" and these fields is
  higher ("fs find file" 0.35, "fs copy file" and "fs move file" 0.33, "fs delete file" 0.30,
  against "fs list directory" 0.26). These values are from a check of the rule by a script, not
  from a program output of the benchmark. The probe of `musicMixTracks` ("mix tracks") is not a
  change: it finds `healthTrackSleep` on main too ("track sleep" with no space is "tracksleep",
  which contains "tracks"), at a lower value than the target.
- s-find, the losses of a target in PrefixBenchmark. No cell is worse, but two places of one
  target are (from `prefix-places.txt` against main-after-review): the query "files", target
  `fsCopyFile`, place 3 → 4 (no prefix), and target `fsMoveFile`, place 2 → 3 (query prefix).
  The cause is the same as above: "files" now finds the id word `file` of the other fs items.
- s-lexical and s-both, B3: the query "gardening plants" (target `gardenWaterRoots`, "Water plants
  deeply ...") goes from place 1 to place 2 in each condition, behind `gardenTestSoil` ("... before
  you plant."). On main, "plants" is a rare word of one item and gives the key to the target only.
  With the S-stem, "plants" and "plant" are one term, so `gardenTestSoil` gets the key too.
- s-lexical and s-both, the registry test: the item `short` (name "release notes") must be in the
  first 2 for the query "release notes". On main, "notes" is in no long text, so it is a rare word
  and only `short` has the key. With the S-stem, "notes" is "note", which each long text has
  ("a release note about ..."), so no word is rare, no item has the key, and items in more lists
  are first.
- s-lexical and s-both, the mixed catalog: one more wrong order ("each item has a long text",
  embedder: an item with each word of the query is behind an item with fewer). The report does not
  name the probe; I did not find it. The case table counts one more wrong order in the column
  "embedder"; each place of the right item is the same.

These are the costs of a stemmer on the lexical side: two forms that named different items become
one term, so a rare plural loses its key (the lesson of the last card: a change that helps one set
breaks another).

### What s-find does not fix

s-find does not act on cause 2 of step 1: `commits` (gitRebase has "commits" in its long text and
the rare-word key; gitCommit is at place 2 in each condition), `files`, `changes`. Only the
lexical side (s-lexical) fixes them, with the costs above. A2 `create a new branches` (query
prefix) stays at place 2: the S-stem of "branches" is "branche", not "branch" (step 1).

## The new product tests

`PluralQueryTests` (a catalog of 5 items with the texts of the benchmark catalog, `.retrieval`, no
embedder):

| Test | main (`diag/43pw642`) | s-find | s-lexical | s-both | s-find-2 |
|---|---|---|---|---|---|
| `thePluralOfAnIdWordPutsTheItemWithTheSingularFirst` ("commits" puts `gitCommit` first) | fails (gitRebase first) | fails | passes | passes | not run (not on the branch) |
| `thePluralOfAnIdWordFindsTheItemByItsID` ("pastas" finds `cookBoilPasta` with the matched key `id`) | fails | passes | fails (found by BM25, not by the id) | passes | passes |

On main the tests ran on `diag/43pw642` with the test file added and not committed
(`/tmp/sah-build-remote swift test --filter PluralQueryTests`: 2 tests, 2 issues). Each branch
commits only the tests that pass on it. Other new tests: `SStemTests` (each branch),
`ShortTextStemTests` (s-find, s-both, s-find-2), `StemmedTermTests` (s-lexical, s-both).

## Monotony and the reference

- `EmbeddingMonotonyTests` pass on each candidate. No candidate changes the fusion.
- s-find-4 changes the order of the trigram list, not the fusion. In the trigram list, the key
  puts each item whose best short text a rule of main finds before each item whose best short
  text only the stem finds. The items that main finds keep the order of main among them, and
  each new stem-found item comes after all of them. Thus, INSIDE the trigram list, an item that
  main finds keeps its place of main, and its short value does not go down. Its long value and
  its meaning value do not change.
- In the final order, an item that main finds CAN go down. A new stem-found item gets a short
  value (it was not in the trigram list on main), and it gets more evidence. When its fused value,
  or its evidence at the same value, is now higher than that of an item that main finds, it goes
  before that item. This is the case of the 2 "files" lines of PrefixBenchmark (see "The 2 place
  lines that go down").
- `RetrievalScorerReferenceTests` pass on each candidate (bit for bit, the same tolerances as
  main). s-find: the reference reads `ShortTextMatch`, with no edit. s-lexical and s-both: the
  reference uses the S-stem for BM25 and the rare-word test, as the scorer. s-find-2: as s-find.
  s-find-4: the reference reads `ShortTextMatch.value(of:)` and has the key in its trigram list.
- `MainRuleCopyTests.theCopyHasTheOrderOfTheRegistry` passes on each candidate, and each
  `mixed-catalog.md` has "the same order for 367 of 367 queries" in each round.

## The full tables

Each cell is the search cell of the report: mean reciprocal rank / part of the targets in the first "Recall at" places. A cell in **bold** is worse than main-after-review (a lower MRR or a lower recall). The cosine column of each candidate is the same as main (the cosine does not change).

### PrefixBenchmark: the search cell (MRR / recall)

#### no prefix

| Kind | Catalog | Queries | main | s-find | s-lexical | s-both | s-find-2 |
|---|---|---:|---:|---:|---:|---:|---:|
| lexical | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | plain | 10 | 0.653 / 1.00 | 0.653 / 1.00 | 0.653 / 1.00 | 0.653 / 1.00 | 0.653 / 1.00 |
| multiStep | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, lexical | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, paraphrase | plain | 10 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 |
| typo, multiStep | plain | 10 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 |
| common word, lexical | plain | 20 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| common word, paraphrase | plain | 20 | 0.628 / 1.00 | 0.628 / 1.00 | 0.628 / 1.00 | 0.628 / 1.00 | 0.628 / 1.00 |
| common word, multiStep | plain | 20 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| A1 plural of an id word | plain | 96 | 0.826 / 0.92 | 0.983 / 1.00 | 0.970 / 1.00 | 1.000 / 1.00 | 0.983 / 1.00 |
| A2 plural, lexical | plain | 10 | 0.950 / 1.00 | 1.000 / 1.00 | 0.950 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B1 domain value alone | domain value | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, lexical | domain value | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 0.653 / 1.00 | 0.653 / 1.00 | 0.653 / 1.00 | 0.653 / 1.00 | 0.653 / 1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B3 domain value and rare word | domain value | 62 | 1.000 / 1.00 | 1.000 / 1.00 | **0.992 / 1.00** | **0.992 / 1.00** | 1.000 / 1.00 |
| C partial, lexical, cut 1 | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2 | plain | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3 | plain | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5 | plain | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1 | plain | 58 | 0.974 / 1.00 | 0.974 / 1.00 | 0.974 / 1.00 | 0.974 / 1.00 | 0.974 / 1.00 |
| C partial, name, cut 2 | plain | 47 | 0.968 / 1.00 | 0.968 / 1.00 | 0.968 / 1.00 | 0.968 / 1.00 | 0.968 / 1.00 |
| C partial, name, cut 3 | plain | 24 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 |
| C partial, name, cut 4 | plain | 13 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 |
| C partial, name, cut 5 | plain | 11 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 |
| C partial, name, cut 6 | plain | 6 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 |
| C partial, name, cut 7 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9 | plain | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |

#### query prefix

| Kind | Catalog | Queries | main | s-find | s-lexical | s-both | s-find-2 |
|---|---|---:|---:|---:|---:|---:|---:|
| lexical | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | plain | 10 | 0.683 / 1.00 | 0.683 / 1.00 | 0.683 / 1.00 | 0.683 / 1.00 | 0.683 / 1.00 |
| multiStep | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, lexical | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, paraphrase | plain | 10 | 0.675 / 1.00 | 0.675 / 1.00 | 0.675 / 1.00 | 0.675 / 1.00 | 0.675 / 1.00 |
| typo, multiStep | plain | 10 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 |
| common word, lexical | plain | 20 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| common word, paraphrase | plain | 20 | 0.662 / 1.00 | 0.662 / 1.00 | 0.662 / 1.00 | 0.662 / 1.00 | 0.662 / 1.00 |
| common word, multiStep | plain | 20 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| A1 plural of an id word | plain | 96 | 0.893 / 0.95 | 0.983 / 1.00 | 0.977 / 1.00 | 1.000 / 1.00 | 0.983 / 1.00 |
| A2 plural, lexical | plain | 10 | 0.900 / 1.00 | 0.950 / 1.00 | 0.900 / 1.00 | 0.950 / 1.00 | 0.950 / 1.00 |
| B1 domain value alone | domain value | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, lexical | domain value | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 0.683 / 1.00 | 0.683 / 1.00 | 0.683 / 1.00 | 0.683 / 1.00 | 0.683 / 1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B3 domain value and rare word | domain value | 62 | 1.000 / 1.00 | 1.000 / 1.00 | **0.992 / 1.00** | **0.992 / 1.00** | 1.000 / 1.00 |
| C partial, lexical, cut 1 | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2 | plain | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3 | plain | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5 | plain | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1 | plain | 58 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 2 | plain | 47 | 0.989 / 1.00 | 0.989 / 1.00 | 0.989 / 1.00 | 0.989 / 1.00 | 0.989 / 1.00 |
| C partial, name, cut 3 | plain | 24 | 0.958 / 1.00 | 0.958 / 1.00 | 0.958 / 1.00 | 0.958 / 1.00 | 0.958 / 1.00 |
| C partial, name, cut 4 | plain | 13 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 |
| C partial, name, cut 5 | plain | 11 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 |
| C partial, name, cut 6 | plain | 6 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 |
| C partial, name, cut 7 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9 | plain | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |

#### query prefix and document prefix

| Kind | Catalog | Queries | main | s-find | s-lexical | s-both | s-find-2 |
|---|---|---:|---:|---:|---:|---:|---:|
| lexical | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | plain | 10 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 |
| multiStep | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, lexical | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, paraphrase | plain | 10 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 |
| typo, multiStep | plain | 10 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 | 1.000 / 0.95 |
| common word, lexical | plain | 20 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| common word, paraphrase | plain | 20 | 0.650 / 1.00 | 0.650 / 1.00 | 0.650 / 1.00 | 0.650 / 1.00 | 0.650 / 1.00 |
| common word, multiStep | plain | 20 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| A1 plural of an id word | plain | 96 | 0.887 / 0.95 | 0.983 / 1.00 | 0.970 / 1.00 | 1.000 / 1.00 | 0.983 / 1.00 |
| A2 plural, lexical | plain | 10 | 0.950 / 1.00 | 1.000 / 1.00 | 0.950 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B1 domain value alone | domain value | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, lexical | domain value | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 | 0.658 / 1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| B3 domain value and rare word | domain value | 62 | 1.000 / 1.00 | 1.000 / 1.00 | **0.992 / 1.00** | **0.992 / 1.00** | 1.000 / 1.00 |
| C partial, lexical, cut 1 | plain | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2 | plain | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3 | plain | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5 | plain | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1 | plain | 58 | 0.983 / 1.00 | 0.983 / 1.00 | 0.983 / 1.00 | 0.983 / 1.00 | 0.983 / 1.00 |
| C partial, name, cut 2 | plain | 47 | 0.979 / 1.00 | 0.979 / 1.00 | 0.979 / 1.00 | 0.979 / 1.00 | 0.979 / 1.00 |
| C partial, name, cut 3 | plain | 24 | 0.938 / 1.00 | 0.938 / 1.00 | 0.938 / 1.00 | 0.938 / 1.00 | 0.938 / 1.00 |
| C partial, name, cut 4 | plain | 13 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 | 0.923 / 1.00 |
| C partial, name, cut 5 | plain | 11 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 | 0.955 / 1.00 |
| C partial, name, cut 6 | plain | 6 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 | 0.917 / 1.00 |
| C partial, name, cut 7 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8 | plain | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9 | plain | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |

### MixedCatalogBenchmark: the rule of main (the copy of each rule)

#### The rule of main: the labeled catalog

| catalog | embedder | column | main | s-find | s-lexical | s-both | s-find-2 |
|---|---|---|---:|---:|---:|---:|---:|
| one half of the items has a long text | no | all other queries | 0.86 / 0.94 | 0.86 / 0.94 | 0.86 / 0.94 | 0.86 / 0.94 | 0.86 / 0.94 |
| one half of the items has a long text | no | all words of the text | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| one half of the items has a long text | no | typo | 0.56 / 0.75 | 0.56 / 0.75 | 0.56 / 0.75 | 0.56 / 0.75 | 0.56 / 0.75 |
| one half of the items has a long text | no | common word | 0.54 / 0.75 | 0.54 / 0.75 | 0.54 / 0.75 | 0.54 / 0.75 | 0.54 / 0.75 |
| one half of the items has a long text | no | wrong orders | 0 | 0 | 0 | 0 | 0 |
| one half of the items has a long text | yes | all other queries | 0.80 / 0.97 | 0.80 / 0.97 | 0.80 / 0.97 | 0.80 / 0.97 | 0.80 / 0.97 |
| one half of the items has a long text | yes | all words of the text | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| one half of the items has a long text | yes | typo | 0.61 / 0.86 | 0.61 / 0.86 | 0.61 / 0.86 | 0.61 / 0.86 | 0.61 / 0.86 |
| one half of the items has a long text | yes | common word | 0.60 / 0.87 | 0.60 / 0.87 | 0.60 / 0.87 | 0.60 / 0.87 | 0.60 / 0.87 |
| one half of the items has a long text | yes | wrong orders | 0 | 0 | 0 | 0 | 0 |
| each item has a long text | no | all other queries | 0.89 / 0.94 | 0.89 / 0.94 | 0.89 / 0.94 | 0.89 / 0.94 | 0.89 / 0.94 |
| each item has a long text | no | all words of the text | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| each item has a long text | no | typo | 0.63 / 0.75 | 0.63 / 0.75 | 0.63 / 0.75 | 0.63 / 0.75 | 0.63 / 0.75 |
| each item has a long text | no | common word | 0.63 / 0.75 | 0.63 / 0.75 | 0.63 / 0.75 | 0.63 / 0.75 | 0.63 / 0.75 |
| each item has a long text | no | wrong orders | 0 | 0 | 0 | 0 | 0 |
| each item has a long text | yes | all other queries | 0.92 / 1.00 | 0.92 / 1.00 | 0.92 / 1.00 | 0.92 / 1.00 | 0.92 / 1.00 |
| each item has a long text | yes | all words of the text | 1.00 / 1.00 | 1.00 / 1.00 | **0.99 / 1.00** | **0.99 / 1.00** | 1.00 / 1.00 |
| each item has a long text | yes | typo | 0.77 / 0.97 | 0.77 / 0.97 | 0.77 / 0.97 | 0.77 / 0.97 | 0.77 / 0.97 |
| each item has a long text | yes | common word | 0.77 / 1.00 | 0.77 / 1.00 | 0.77 / 1.00 | 0.77 / 1.00 | 0.77 / 1.00 |
| each item has a long text | yes | wrong orders | 0 | 0 | **1** | **1** | 0 |

#### The rule of main: the cases

| case | query | right item | main (no embedder / embedder) | s-find | s-lexical | s-both | s-find-2 |
|---|---|---|---|---|---|---|---|
| Rules | `main branch` | user:no-push | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 |
| Rules | `main` | user:no-push | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 |
| Skills | `commit` | commit | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 | 1 / 1; 1 / 2 |
| Multitool | `environment variable` | environment.variables | 1 / 3; 1 / 21 | 1 / 3; 1 / 21 | 1 / 3; 1 / 21 | 1 / 3; 1 / 21 | 1 / 3; 1 / 21 |
| Multitool | `operating system` | environment.os | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 |
| Multitool | `current date` | environment.now | 3 (git.branches) / 8; 1 / 21 | 3 (git.branches) / 8; 1 / 21 | 3 (git.branches) / 8; 1 / 21 | 3 (git.branches) / 8; 1 / 21 | 3 (git.branches) / 8; 1 / 21 |
| Multitool | `what time is it` | environment.now | 2 (files.read) / 21; 2 (files.read) / 21 | 2 (files.read) / 21; 2 (files.read) / 21 | 2 (files.read) / 21; 2 (files.read) / 21 | 2 (files.read) / 21; 2 (files.read) / 21 | 2 (files.read) / 21; 2 (files.read) / 21 |
| Multitool | `diff` | git.diff | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 |
| Multitool | `blame` | git.blame | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 | 1 / 1; 1 / 21 |
| Multitool | `branch` | git.branches | 1 / 7; 1 / 21 | 1 / 7; 1 / 21 | 1 / 7; 1 / 21 | 1 / 7; 1 / 21 | 1 / 7; 1 / 21 |
| Multitool | `what is the date today` | environment.now | 2 (files.edit) / 21; 2 (files.edit) / 21 | 2 (files.edit) / 21; 2 (files.edit) / 21 | 2 (files.edit) / 21; 2 (files.edit) / 21 | 2 (files.edit) / 21; 2 (files.edit) / 21 | 2 (files.edit) / 21; 2 (files.edit) / 21 |
| Multitool | `which operating system is this` | environment.os | 1 / 19; 1 / 21 | 1 / 19; 1 / 21 | 1 / 19; 1 / 21 | 1 / 19; 1 / 21 | 1 / 19; 1 / 21 |
| Multitool | `show the current branch` | git.branches | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 |
| Multitool | `who changed this line` | git.blame | 2 (git.changes) / 13; 2 (git.changes) / 21 | 2 (git.changes) / 13; 2 (git.changes) / 21 | 2 (git.changes) / 16; 2 (git.changes) / 21 | 2 (git.changes) / 16; 2 (git.changes) / 21 | 2 (git.changes) / 13; 2 (git.changes) / 21 |
| Multitool | `list the files in a folder` | files.list | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 |
| Multitool | `delete a file` | files.delete | 1 / 20; 1 / 21 | 1 / 20; 1 / 21 | 1 / 20; 1 / 21 | 1 / 20; 1 / 21 | 1 / 20; 1 / 21 |
| Multitool | `search for text in files` | files.grep | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 |
| Multitool | `write text to a file` | files.write | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 | 1 / 21; 1 / 21 |
| all | mean reciprocal rank |  | 0.88; 0.92 | 0.88; 0.92 | 0.88; 0.92 | 0.88; 0.92 | 0.88; 0.92 |
| all | wrong orders |  | 1; 1 | 1; 1 | **1; 2** | **1; 2** | 1; 1 |


## Commands

```sh
# Each candidate, from the registry folder (a worktree folder named FoundationModelsMetadataRegistry):
git checkout cand/43pw642-<candidate>
SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all /tmp/sah-build-remote swift test
/tmp/sah-build-remote swift test --package-path Benchmarks
/tmp/sah-build swift run -c release --package-path Benchmarks PrefixBenchmark \
  --output <candidate> --signals bm25,trigram,cosine 2> prefix.log
grep " | search " prefix.log > <candidate>/prefix-places.txt
/tmp/sah-build swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml > <candidate>/mixed-catalog.md
# The cost of s-lexical (stopped after the line "stored catalog", see above):
/tmp/sah-build swift run -c release --package-path Benchmarks ScaleBenchmark <folder>
```

The embedder is `erjigit17/embeddinggemma-300m-ane-coreml` from the local cache (no download).
Each candidate ran with the benchmark code of its branch (the benchmark code of `diag/43pw642`,
with the change of `MainRuleCopy` of the candidate). Each test suite ran one time.

s-find-2 ran with the same commands, with these differences: the Benchmarks tests ran with the
same `SWIFT_BACKTRACE` value as the registry suite, and the place lines of PrefixBenchmark were
on its standard output (not the standard error), so `prefix-places.txt` is the `grep` of the
standard output. Its `prefix-places.txt` has 2718 lines, as main.

s-find-3 (from the registry folder of the worktree):

```sh
SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all /tmp/sah-build-remote swift test
SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all /tmp/sah-build-remote swift test --package-path Benchmarks
/tmp/sah-build swift run -c release --package-path Benchmarks PrefixBenchmark \
  --output s-find-3-run --signals bm25,trigram,cosine > prefix.out
grep " | search " prefix.out > s-find-3-run/prefix-places.txt
# On the remote Mac (one sh script through /tmp/sah-build-remote), for s-find-3 and for main
# 7bdb30f + dc18a94 in a nested copy of the registry folder:
swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml \
  --places "list files=fsListDirectory;files=fsCopyFile;files=fsMoveFile"
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> \
  --signals bm25,trigram,cosine | grep " | search "
swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml > mixed-catalog.md   # s-find-3 only
```

s-find-4, main a359ea0 with the gate (9d712bf) and s-find-3 with the gate (3427c25). Each one
in a worktree folder named FoundationModelsMetadataRegistry, on m3u1. The script
`sfind4-measure.sh` (not committed) ran through
`SAH_REMOTE_HOST=runner@m3u1.local /tmp/sah-build-remote sh sfind4-measure.sh <all|mixed>`, and
`rsync` fetched its folder `sfind4-out/` from the remote copy:

```sh
# sfind4-measure.sh all: s-find-4 (31de994) and main-a359ea0 (9d712bf)
swift run -c release --package-path Benchmarks PrefixBenchmark --output sfind4-out/prefix \
  --signals bm25,trigram,cosine > sfind4-out/prefix.out
grep " | search " sfind4-out/prefix.out > sfind4-out/prefix-places.txt
# sfind4-measure.sh all and mixed: also s-find-3-gate (3427c25)
swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml > sfind4-out/mixed-catalog.md
swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml \
  --places "list files=fsListDirectory;files=fsCopyFile;files=fsMoveFile" > sfind4-out/places.md
# The count of the gate probes (47ab0e5): sfind4-measure.sh mixed, for s-find-4 (aa0dd94) and
# for main (9d712bf with 47ab0e5 cherry-picked, a detached commit with no branch).
# The tests of s-find-4:
SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all SAH_REMOTE_HOST=runner@m3u1.local \
  /tmp/sah-build-remote swift test
SWIFT_BACKTRACE=enable=yes,interactive=no,threads=all SAH_REMOTE_HOST=runner@m3u1.local \
  /tmp/sah-build-remote swift test --package-path Benchmarks
```

## Files

| File | Content |
|---|---|
| `<candidate>/prefix-report.md`, `prefix-report.json` | the full PrefixBenchmark table of the candidate |
| `<candidate>/prefix-places.txt` | the log lines with a place (2718 lines, as main) |
| `<candidate>/mixed-catalog.md` | the MixedCatalogBenchmark report, with the copy of the rule of the candidate |
| `<candidate>/test-summary.txt` | the result line of the registry suite and of the Benchmarks tests |
| `<candidate>/commit.txt` | the commit of the run |
| `main-plural-tests.txt` | the result of `PluralQueryTests` on main |
| `s-find-4/places.md` | the places of `MixedCatalogBenchmark --places` (`MetadataSearcher`) for s-find-4 |
| `s-find-4/main-a359ea0/` | `prefix-report.md`, `prefix-report.json`, `prefix-places.txt`, `mixed-catalog.md`, `places.md` and `commit.txt` of main a359ea0 with the gate (9d712bf) |
| `s-find-4/after-rebase/main-6d46310/`, `s-find-4/after-rebase/s-find-4/` | the PrefixBenchmark, MixedCatalogBenchmark and `--places` files after the rebase onto main 6d46310 |
| `s-find-4-cost/` | the cost of s-find-4: `scale-report.md` and `scale-report.json` of each run (`main-1` to `main-3`, `s-find-4-1` to `s-find-4-3`), the load before and after, `sfind4-scale.sh` and `scale_table.py` |
| `s-find-4/s-find-3-gate/` | `mixed-catalog.md`, `places.md` and `commit.txt` of s-find-3 with the gate (3427c25) |
