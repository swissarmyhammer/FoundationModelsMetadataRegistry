# The paraphrase rank: what is before each target (2026-12-09)

This folder has step 1 of card 01M9BEG0X2B4M0XHEMN8ADAWV4, "The paraphrase rank: from 0.65 to near
cosine alone (0.95)". It is a diagnosis only. The ranking rule does not change.

## Command

The embedder of the hosts, `erjigit17/embeddinggemma-300m-ane-coreml`, from the local cache (no
download). No prefix. Each signal: bm25, trigram, cosine. The run is in a build slot.

```sh
/tmp/sah-build swift run -c release --package-path Benchmarks ParaphraseExplain \
  --output Benchmarks/Results/2026-12-09-paraphrase-diagnosis/paraphrase-explain.md
```

`ParaphraseExplain` reads `MetadataSearcher.explainRetrieval(query:)`, a measurement door
(`@_spi(Measurement)`). The door runs the same rank as a search: the same ranking text, the same
candidates, the same query vectors, the same signals and the same scorer
(`RetrievalScorer.withRanking`). For each intent, the run compares the order of the door with the
order of the search. The two orders are the same for each of the 10 intents ("Each explanation has
the order of the search: yes").

| File | What |
|---|---|
| `paraphrase-explain.md` | the raw output: for each paraphrase intent, the query terms with their IDF, the rare words, and the row of the target and of each item before it |

## Check against the earlier result

The places of the targets are 5, 3, 2, 2, 2, 1, 1, 2, 1, 1. They are the places of
`2026-12-08-fusion-fix/prefix-places.txt`, "no prefix". The mean reciprocal rank is
(0.2 + 0.333 + 0.5 + 0.5 + 0.5 + 1 + 1 + 0.5 + 1 + 1) / 10 = 0.653, the value of that result.

## How to read the values

`RRF.k = 60`. A place p (from 1) in a list gives the value 60 / (59 + p): place 1 gives 1.0000,
place 2 gives 0.9836, place 3 gives 0.9677. The short kind is the trigram list. The long kind is the
mean of the BM25 list and the cosine list, over the lists that rank the item. The meaning kind is the
cosine list. The value of an item is its best kind. At the same value, the item with more evidence
(the sum of its values over each list) is first.

## Facts table

Each row is from `paraphrase-explain.md`. "Trigram (place)" is the raw Dice value and the place in
the trigram list. No intent has a rare word, so the rare-word key put no item first.

### take back my last save in version control without rewriting history (target `gitRevert`, place 5, cosine place 2)

| Place | Id | Value | Evidence | Kind that gives the value | Trigram (place) | BM25 (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---:|---:|---|---:|---:|---:|---|---|
| 1 | travelPackBag | 1.0000 | 2.0811 | short | 0.1026 (1) | - | 0.2041 (52) | - | `travelPackBag` |
| 2 | gitStash | 1.0000 | 2.0000 | long and meaning | - | - | 0.5795 (1) | - | - |
| 3 | fsDeleteFile | 0.9839 | 2.9355 | long | - | 3.9774 (1) | 0.4661 (3) | without 3.9774 | - |
| 4 | musicMakePlaylist | 0.9836 | 2.3472 | short | 0.0732 (2) | - | 0.2705 (29) | - | `musicMakePlaylist` |
| 5 | **gitRevert** | 0.9836 | 1.9672 | long and meaning | - | - | 0.5067 (2) | - | - |

### put my half-done edits away for later (target `gitStash`, place 3, cosine place 1)

| Place | Id | Value | Evidence | Kind that gives the value | Trigram (place) | BM25 (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---:|---:|---|---:|---:|---:|---|---|
| 1 | healthDrinkWater | 1.0000 | 2.1111 | short | 0.0784 (1) | - | 0.2284 (49) | - | `healthDrinkWater` |
| 2 | gardenWaterRoots | 1.0000 | 2.0256 | short | 0.0784 (1) | - | 0.1990 (58) | - | `gardenWaterRoots` |
| 3 | **gitStash** | 1.0000 | 2.0000 | long and meaning | - | - | 0.4723 (1) | - | - |

### which directories take up the most storage (target `fsDiskUsage`, place 2, cosine place 1)

| Place | Id | Value | Evidence | Kind that gives the value | Trigram (place) | BM25 (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---:|---:|---|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | 1.0000 | 2.2766 | short | 0.0714 (1) | - | 0.2150 (35) | - | `musicMakePlaylist` |
| 2 | **fsDiskUsage** | 1.0000 | 2.0000 | long and meaning | - | - | 0.7755 (1) | - | - |

### squeeze a whole directory down to one small bundle for emailing (target `fsCompressFolder`, place 2, cosine place 1)

| Place | Id | Value | Evidence | Kind that gives the value | Trigram (place) | BM25 (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---:|---:|---|---:|---:|---:|---|---|
| 1 | fsListDirectory | 1.0000 | 3.8884 | short | 0.2133 (1) | 3.8372 (2) | 0.3926 (4) | a 0.4056, directory 3.4315 | `fsListDirectory` |
| 2 | **fsCompressFolder** | 1.0000 | 2.7692 | meaning | - | 0.6338 (19) | 0.5469 (1) | a 0.6338 | - |

### how do I make spaghetti noodles soft (target `cookBoilPasta`, place 2, cosine place 1)

| Place | Id | Value | Evidence | Kind that gives the value | Trigram (place) | BM25 (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---:|---:|---|---:|---:|---:|---|---|
| 1 | musicMakePlaylist | 1.0000 | 3.5221 | short | 0.1569 (1) | 3.2609 (2) | 0.3025 (19) | make 3.2609 | `musicMakePlaylist` |
| 2 | **cookBoilPasta** | 1.0000 | 2.0000 | long and meaning | - | - | 0.6420 (1) | - | - |

### move cash from everyday spending to my rainy day fund (target `financeTransferMoney`, place 2, cosine place 1)

| Place | Id | Value | Evidence | Kind that gives the value | Trigram (place) | BM25 (place) | Cosine (place) | BM25 terms | Short text |
|---:|---|---:|---:|---|---:|---:|---:|---|---|
| 1 | fsMoveFile | 1.0000 | 3.6667 | short | 0.1017 (1) | 5.4162 (1) | 0.3842 (13) | move 3.5960, to 1.8202 | `fsMoveFile` |
| 2 | **financeTransferMoney** | 1.0000 | 2.0000 | long and meaning | - | - | 0.5462 (1) | - | - |

The 4 other intents have the target at place 1: `gardenPruneBranch`, `musicTuneGuitar`,
`travelRenewPassport`, `healthDrinkWater`.

## What makes each one first

There are 10 rows of an item before a target, in 6 intents (`musicMakePlaylist` is in 3 of them).

| Intent (target) | Item before | What puts it there |
|---|---|---|
| gitRevert | travelPackBag | Cause 1 (trigram place 1, Dice 0.1026, short value 1.0000 > 0.9836) |
| gitRevert | gitStash | Cause 4 (cosine itself: cosine place 1, the target is cosine place 2). At value 1.0000 it ties with travelPackBag, and cause 2 puts travelPackBag first. |
| gitRevert | fsDeleteFile | Cause 3 (BM25 place 1 on the one word "without"; long value 0.9839 > the target 0.9836) |
| gitRevert | musicMakePlaylist | Cause 1 (trigram place 2, Dice 0.0732, short value 0.9836 = the target) and cause 2 (evidence 2.3472 > 1.9672) |
| gitStash | healthDrinkWater | Cause 1 (trigram place 1, Dice 0.0784) and cause 2 (evidence 2.1111 > 2.0000) |
| gitStash | gardenWaterRoots | Cause 1 (trigram place 1, Dice 0.0784, the same place) and cause 2 (evidence 2.0256 > 2.0000) |
| fsDiskUsage | musicMakePlaylist | Cause 1 (trigram place 1, Dice 0.0714) and cause 2 (evidence 2.2766 > 2.0000) |
| fsCompressFolder | fsListDirectory | Cause 1 (trigram place 1, Dice 0.2133) and cause 2 (evidence 3.8884 > 2.7692; BM25 place 2 adds to it) |
| cookBoilPasta | musicMakePlaylist | Cause 1 (trigram place 1, Dice 0.1569) and cause 2 (evidence 3.5221 > 2.0000; BM25 place 2 on "make" adds to it) |
| financeTransferMoney | fsMoveFile | Cause 1 (trigram place 1, Dice 0.1017) and cause 2 (evidence 3.6667 > 2.0000; BM25 place 1 on "move" and "to" adds to it) |

### Cause 1: a weak trigram value gets the top short value

The short value comes from the place in the trigram list, not from the Dice value. Place 1 gives
1.0000 for any Dice value. In these rows the Dice values are 0.0714 to 0.2133. A target that is first
in cosine also has 1.0000. So each trigram-first item ties with the target. In 8 of the 10 rows, the
item before the target has its value from the short kind.

The short text in each of these rows is the id of the item. Three ids have a word of the query:
`fsListDirectory` ("directory"), `musicMakePlaylist` for "how do I make" ("make"), `fsMoveFile`
("move"). Guess (from the rule of `ShortTextMatch`, not from the output; the output does not log
the word that found the text): the other ids are found by the one-edit rule on a common word of
the query: "back" finds `Pack`, "later" finds `Water` (two items), "take" finds `Make` (two intents).

### Cause 2: at the same value, the evidence key puts the trigram item first

A target that only cosine ranks has evidence 2 × its cosine value (the long kind and the meaning kind
both read the one cosine list): 2.0000 at cosine place 1. A trigram item has its short value, and
also two times the value of its cosine place, because the cosine list ranks each item with a vector (each item of this catalog has one). Even cosine
place 58 gives 0.5128 two times. So the evidence of a trigram-first item is always above the evidence
of a cosine-first target, and the tie at 1.0000 goes to the trigram item. This decides 7 of the 10
rows.

### Cause 3: one BM25 word that is common in English, but rare in the catalog

`fsDeleteFile` is BM25 place 1 only on "without" ("Delete a file permanently without the trash"). The
IDF of "without" is 3.7377, the highest IDF of this catalog, because only one long text has it. The
mean of BM25 place 1 and cosine place 3 is 0.9839, and the target at cosine place 2 has 0.9836. One
row.

### Cause 4: cosine itself

`gitStash` is before `gitRevert` in cosine alone (0.5795 > 0.5067). The fusion does not cause it. One
row. Cosine alone has MRR 0.950 because of this row.

### What is not a cause

The rare-word key (isFirst) put no item first: each of the 10 intents has "Rare words: none". Guess
(from the code of `rareWordIDs`, not from the output): a query word that no long text has makes the
key `nil`, and each paraphrase has such a word.

## Candidates, by cause only

These are ideas. None is implemented. None is measured.

Cause 1 (a weak trigram value gets the top short value):

- 1a. Give the short kind a value from the Dice value, or from the place and the Dice value
  together, so that a Dice of 0.07 does not equal a cosine place 1.
- 1b. Make the short kind a mean of the trigram list and the cosine list, over the lists that rank
  the item, as the long kind is. Then a weak cosine place lowers a trigram item. In the rows above,
  each trigram item has a cosine place of 4 to 52.
- 1c. Put a text that the one-edit rule finds after a text that an equal word or a word start finds,
  in the trigram list. Or use the one-edit rule only for a query word that no text of the catalog
  has (a word that is in the lexicon is not a typo). This acts on the guessed finds "back", "later"
  and "take" only.

Cause 2 (the evidence key):

- 2a. Count the cosine list one time in the evidence, not one time in the long kind and one time in
  the meaning kind.
- 2b. At the same value, break the tie with the cosine value (or the meaning value), not with the
  evidence.
- 2c. At the same value, put first the item whose best kind is the long or the meaning kind. Note:
  the evidence key came from `2026-12-08-fusion-fix` (a list can raise an item, a tie must not put an
  item with no word first). `NoLostHitTests` and `AgentSearchReproTests` keep those cases, so each
  idea of cause 2 must keep them.

Cause 3 (one BM25 word):

- 3a. Let the BM25 list rank an item only on a word that is rare in the catalog AND not a word of
  most English texts. Note: a list of English stop words is a new list of this package.
- 3b. Rule (B) of `2026-12-08-long-value` (BM25 of the rare words only) acts here, but it lost each
  hit of a real catalog and was reverted. It is not a candidate in its old form.

Cause 4 (cosine itself): no rule change of the fusion acts on it. The limit of a fusion rule here is
cosine alone, 0.950.
