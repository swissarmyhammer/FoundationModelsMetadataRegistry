# The paraphrase rank, by signal (2026-12-08)

This folder has the result of card 01M9B0T8RX6H2K5AMBXN2FSHAF. The card only investigates. It
changes no ranking.

The prefix benchmark (`2026-12-07-prefix`) found that the search ranks a paraphrase far below
the cosine rank: a mean reciprocal rank of 0.19 against 0.95. This run finds the signal that
causes it.

## Command

`PrefixBenchmark` with its new option `--signals`, one run for each set of signals. Each run used
a build slot of the machine (`/tmp/sah-build`). The embedder is the one of the prefix run,
`erjigit17/embeddinggemma-300m-ane-coreml`, from the local Hugging Face cache (no download).

```sh
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> --signals cosine
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> --signals bm25,cosine
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> --signals trigram,cosine
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> --signals bm25,trigram,cosine
```

The files `<signals>.md` and `<signals>.json` are the reports. Each report has the load of the
machine at its start and its end. A load changes no rank, only the time.

## Result

The catalog has 62 items and 30 intents with a target. The condition is "no prefix" (the
registry adds no prefix). Each cell is the mean reciprocal rank / the part of the targets in the
first 5.

| Signals of the search | lexical | paraphrase | multiStep |
|---|---|---|---|
| cosine | 1.000 / 1.00 | 0.950 / 1.00 | 1.000 / 0.95 |
| bm25, cosine | 1.000 / 1.00 | 0.197 / 0.20 | 1.000 / 0.90 |
| trigram, cosine | 1.000 / 1.00 | 0.833 / 1.00 | 1.000 / 1.00 |
| bm25, trigram, cosine (each signal, the default) | 1.000 / 1.00 | 0.191 / 0.20 | 1.000 / 0.95 |

## Finding

**BM25 causes the low paraphrase rank.** With BM25 and cosine only, the paraphrase rank falls
from 0.950 to 0.197. With trigram and cosine only, it is 0.833. The rule "the items with each
rare word of the query are first" is not the cause: it applies only when BM25 and trigram are
both in use, and the run with BM25 and cosine only has the same low rank.

The cause is the arithmetic of the fusion (`RetrievalScorer.fuse`, the rule "best kind"). The
long value of an item is the MEAN of its BM25 value and its cosine value, and a value is
`k / (k + rank)` with `k = 60`. A paraphrase has no word of its target, so BM25 does not rank
the target. Then the target gets at most `(0 + 1) / 2 = 0.5`, also at the first cosine place.
Each item that BM25 finds by any word of the query (a common word, for example "my" or "for")
and that has any cosine rank gets more than 0.5. So the target is behind each of them.

A lexical intent shares a word with its target, so BM25 ranks it, and its rank stays 1.000 in
each set.

## What this card does not do

It changes no ranking. A change of the long value (for example the better of the two values
in place of the mean, or a mean only over the lists that rank the item) is a new card. That
card must measure the lexical, paraphrase and multi-step ranks, and the mixed catalog of
`2026-12-06-mixed-catalog`, before and after.
