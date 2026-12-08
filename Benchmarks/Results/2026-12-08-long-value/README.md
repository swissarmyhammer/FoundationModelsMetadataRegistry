# The long value of the fusion (2026-12-08)

> **Reverted on 2026-12-08.** Rule (B), BM25 of the rare words only, lost hits in a real
> catalog (FoundationModelsAgents): before the first embed, an item whose only match is a
> common word of the query got no place in any list. See
> `Tests/FoundationModelsMetadataRegistryTests/NoLostHitTests.swift`. The measurements below
> stay as a record.

This folder has the measurement of card 01M9BC94NGJZNN7DSM8F8059R8. The card before it
(`2026-12-08-paraphrase-signals`) found that BM25 causes the low rank of a paraphrase: the
long value was the mean of the BM25 value and the cosine value over the lists in use, so a
target that BM25 did not rank got at most one half of a first place.

## The rules that were measured

- **now:** the long value is the mean of the BM25 value and the cosine value over the long lists
  in use. A list that does not rank the item gives 0.
- **(A):** the long value is the mean over only the lists that rank the item.
- **(B):** BM25 reads only the rare words of the query (a word that fewer than one half of the
  long texts have, the line of the rule "each rare word first"). A query with no rare word
  gives each word. The long value is as "now".
- **(A)+(B):** the two together. **This is the rule in use after this card.**
- **the better value:** the long value is the better one of the BM25 value and the cosine
  value. It is in the files only; it lost on the mixed catalog.

## Commands

The embedder is `erjigit17/embeddinggemma-300m-ane-coreml`, the embedder of the hosts, from the
local Hugging Face cache (no download). The runs are deterministic. Each run used a build slot
of the machine (`/tmp/sah-build`); each report has the load of the machine at its start and its
end. A load changes no rank, only the time.

```sh
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> --signals bm25,trigram,cosine
swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml [--rare-bm25]
```

A prefix run measures the registry code of its rule. The mixed catalog compares the rules in its
own code: the variants "S2, I" (now), "S2, I, long: the mean of the lists that rank it" (A) and
"S2, I, long: the better value"; with `--rare-bm25`, the same variants with (B).

| File | What |
|---|---|
| `prefix-A.md`, `prefix-B.md`, `prefix-A-and-B.md`, `prefix-better-value.md` | the prefix reports of each rule |
| `prefix-A-and-B-paraphrase-places.txt` | the place of each paraphrase target with (A)+(B), and the items before it |
| `mixed-catalog.md`, `mixed-catalog-rare-bm25.md` | the mixed catalog with the embedder of the hosts, without and with (B) |

"now" of the prefix benchmark is `../2026-12-08-paraphrase-signals/bm25-trigram-cosine.md`.

## Result

Each cell is the mean reciprocal rank / the part of the targets in the first 5.

PrefixBenchmark, each signal; the paraphrase intents (no prefix | query prefix | both prefixes):

| Rule | paraphrase |
|---|---|
| now | 0.191/0.20 \| 0.191/0.20 \| 0.186/0.20 |
| (A) | 0.699/0.80 \| 0.775/0.80 \| 0.709/0.80 |
| (B) | 0.183/0.20 \| 0.183/0.20 \| 0.178/0.20 |
| **(A)+(B)** | **0.738/0.90 \| 0.814/0.90 \| 0.748/0.90** |
| the better value | 0.670/1.00 \| 0.750/1.00 \| 0.670/1.00 |
| cosine alone | 0.950/1.00 \| 1.000/1.00 \| 0.950/1.00 |

The lexical intents are 1.000/1.00 with each rule. The multi-step intents, no prefix: now
1.000/0.95; (A) and (A)+(B) 1.000/1.00.

MixedCatalogBenchmark with the embedder, "all other queries":

| Rule | one half has a long text | each item has a long text |
|---|---|---|
| now | 0.91/0.95 | 0.91/0.95 |
| (A) | 0.89/0.97 | 0.93/0.99 |
| (B) | 0.90/0.95 | 0.91/0.95 |
| **(A)+(B)** | **0.89/0.97** | **0.94/0.99** |
| the better value | 0.85/0.96 | 0.91/1.00 |

With no embedder, each rule is equal. "All words of the text" is 1.00/1.00 for each rule. The
cases, with the embedder, have a mean reciprocal rank of 0.94 for now, (A) and (A)+(B), and 0.97
for the better value; 1 wrong order for each.

## Decision

(A)+(B), by the decision of the coordinator of 2026-12-08:

- The paraphrase rank goes from 0.19 to 0.74 (0.90 in the first 5); the lexical rank stays 1.000.
- On the mixed catalog: one half with a long text, -0.02 MRR and +0.02 in the first 5; each with
  a long text, +0.03 and +0.04.
- (B) alone changes nothing, because the mean over the lists in use still caps the target.
- The better value loses 0.06 MRR on the half catalog.

The gate "at or near cosine alone" (0.95/1.00) is NOT met. The gap is a new card.

## The target that stays out of the first 5

With (A)+(B), no prefix: "my acoustic sounds sour, fix it so the notes ring true" ranks its
target `musicTuneGuitar` at place 8 (cosine alone: place 1). Before it are `musicSetMetronome`,
`musicChordChart`, `musicMixTracks`, `musicReadSheet`, `gitStash` and others
(`prefix-A-and-B-paraphrase-places.txt`). **The cause is not checked.** The first step of the
next card is a log of the BM25 terms of each item before the target.
