# Mixed catalog benchmark

Embedder: `erjigit17/embeddinggemma-300m-ane-coreml`. Catalog: 62 items (`BenchmarkCatalog`). Queries: 408 probes (`MixedCatalog.probes`).

One probe is one query with one target. An intent with two targets gives two probes. The mean reciprocal rank (MRR) of a cell is the mean over its probes of `1 / place` of the target of the probe (0 when the target is not ranked). The part in the first 5 is the part of the probes whose target is in the first 5 places. (`PrefixBenchmark` has another MRR: one value for each intent, from its first target.)

The rule "main" is `MainRuleCopy` (`BenchmarkSupport`), the copy of the rule of main (c4bcd92). Its order against the order of `MetadataSearcher` on the same catalog, for each distinct query text and each round:

- one half of the items has a long text, round 1, no embedder: the same order for 367 of 367 queries.
- one half of the items has a long text, round 1, embedder: the same order for 367 of 367 queries.
- one half of the items has a long text, round 2, no embedder: the same order for 367 of 367 queries.
- one half of the items has a long text, round 2, embedder: the same order for 367 of 367 queries.
- each item has a long text, round 1, no embedder: the same order for 367 of 367 queries.
- each item has a long text, round 1, embedder: the same order for 367 of 367 queries.

### one half of the items has a long text: BM25 and trigram, no embedder

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, short | lexical, long | paraphrase, short | paraphrase, long | multiStep, short | multiStep, long | name, short | name, long | misspelled name, short | misspelled name, long | one word of the text, long | two words of the text, long | typo, short | typo, long | common word, short | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 0.46 / 0.70 | 1.00 / 1.00 | 0.05 / 0.00 | 0.17 / 0.20 | 0.10 / 0.10 | 0.78 / 0.95 | 0.80 / 1.00 | 0.99 / 1.00 | 0.86 / 1.00 | 0.97 / 1.00 | 0.94 / 0.98 | 0.97 / 1.00 | 0.19 / 0.28 | 0.68 / 0.78 | 0.10 / 0.09 | 0.68 / 0.78 | 0.79 / 0.88 | 0.95 / 0.99 | 0.44 / 0.53 | 0.39 / 0.43 | 32 |
| mean of the possible lists | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.13 / 0.10 | 0.70 / 0.95 | 0.66 / 0.90 | 1.00 / 1.00 | 0.95 / 0.95 | 0.99 / 1.00 | 0.75 / 0.81 | 0.90 / 0.98 | 0.88 / 0.95 | 0.66 / 0.80 | 0.62 / 0.70 | 0.65 / 0.80 | 0.62 / 0.72 | 0.85 / 0.90 | 0.89 / 0.97 | 0.64 / 0.75 | 0.63 / 0.76 | 28 |
| sum of the kinds | 0.46 / 0.70 | 1.00 / 1.00 | 0.05 / 0.00 | 0.17 / 0.20 | 0.10 / 0.10 | 0.78 / 0.95 | 0.80 / 1.00 | 0.99 / 1.00 | 0.86 / 1.00 | 0.97 / 1.00 | 0.94 / 0.98 | 0.97 / 1.00 | 0.19 / 0.28 | 0.68 / 0.78 | 0.10 / 0.09 | 0.68 / 0.78 | 0.79 / 0.88 | 0.95 / 0.99 | 0.44 / 0.53 | 0.39 / 0.43 | 32 |
| mean of the possible kinds | 1.00 / 1.00 | 1.00 / 1.00 | 0.19 / 0.30 | 0.13 / 0.10 | 0.70 / 0.95 | 0.66 / 0.90 | 1.00 / 1.00 | 0.95 / 0.95 | 0.99 / 1.00 | 0.75 / 0.81 | 0.90 / 0.98 | 0.88 / 0.95 | 0.66 / 0.80 | 0.62 / 0.70 | 0.65 / 0.80 | 0.62 / 0.72 | 0.85 / 0.90 | 0.89 / 0.97 | 0.64 / 0.75 | 0.63 / 0.76 | 28 |
| best kind | 0.80 / 1.00 | 1.00 / 1.00 | 0.09 / 0.20 | 0.16 / 0.20 | 0.54 / 0.95 | 0.75 / 0.95 | 0.90 / 1.00 | 0.99 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 0.94 / 0.98 | 0.95 / 1.00 | 0.50 / 0.80 | 0.65 / 0.78 | 0.45 / 0.76 | 0.67 / 0.76 | 0.85 / 0.95 | 0.94 / 0.99 | 0.58 / 0.79 | 0.56 / 0.76 | 28 |
| best kind, more words at a tie | 0.80 / 1.00 | 1.00 / 1.00 | 0.08 / 0.10 | 0.15 / 0.10 | 0.42 / 0.90 | 0.81 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.44 / 0.72 | 0.65 / 0.75 | 0.40 / 0.71 | 0.69 / 0.74 | 0.88 / 0.94 | 1.00 / 1.00 | 0.55 / 0.74 | 0.55 / 0.72 | 2 |
| each word first, then best kind | 0.80 / 1.00 | 1.00 / 1.00 | 0.09 / 0.20 | 0.16 / 0.20 | 0.54 / 0.95 | 0.75 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.93 / 1.00 | 0.94 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.50 / 0.80 | 0.65 / 0.78 | 0.45 / 0.76 | 0.67 / 0.76 | 0.87 / 0.95 | 1.00 / 1.00 | 0.58 / 0.79 | 0.56 / 0.76 | 0 |
| each word first, then best kind, more words at a tie | 0.80 / 1.00 | 1.00 / 1.00 | 0.08 / 0.10 | 0.15 / 0.10 | 0.42 / 0.90 | 0.81 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.44 / 0.72 | 0.65 / 0.75 | 0.40 / 0.71 | 0.69 / 0.74 | 0.88 / 0.94 | 1.00 / 1.00 | 0.55 / 0.74 | 0.55 / 0.72 | 0 |
| each word first, then best kind, the other kind at a tie | 0.70 / 1.00 | 1.00 / 1.00 | 0.08 / 0.10 | 0.16 / 0.10 | 0.41 / 0.90 | 0.81 / 0.95 | 0.98 / 1.00 | 1.00 / 1.00 | 0.88 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.42 / 0.75 | 0.68 / 0.75 | 0.35 / 0.71 | 0.70 / 0.75 | 0.86 / 0.94 | 1.00 / 1.00 | 0.55 / 0.75 | 0.52 / 0.73 | 0 |
| more words first, then best kind | 0.75 / 1.00 | 1.00 / 1.00 | 0.04 / 0.00 | 0.15 / 0.10 | 0.30 / 0.55 | 0.82 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.34 / 0.42 | 0.65 / 0.72 | 0.28 / 0.46 | 0.69 / 0.75 | 0.87 / 0.91 | 1.00 / 1.00 | 0.49 / 0.57 | 0.48 / 0.61 | 0 |
| best kind, short value by Dice | 0.41 / 0.50 | 1.00 / 1.00 | 0.03 / 0.00 | 0.15 / 0.10 | 0.04 / 0.00 | 0.76 / 0.85 | 0.90 / 1.00 | 0.99 / 1.00 | 0.84 / 0.97 | 0.89 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.15 / 0.12 | 0.65 / 0.70 | 0.04 / 0.00 | 0.67 / 0.70 | 0.78 / 0.85 | 1.00 / 1.00 | 0.40 / 0.41 | 0.35 / 0.35 | 14 |

### one half of the items has a long text: BM25, embedding and trigram

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, short | lexical, long | paraphrase, short | paraphrase, long | multiStep, short | multiStep, long | name, short | name, long | misspelled name, short | misspelled name, long | one word of the text, long | two words of the text, long | typo, short | typo, long | common word, short | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 0.12 / 0.20 | 1.00 / 1.00 | 0.02 / 0.00 | 0.29 / 0.40 | 0.04 / 0.00 | 0.82 / 0.95 | 0.12 / 0.05 | 1.00 / 1.00 | 0.12 / 0.11 | 0.94 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.06 / 0.10 | 0.71 / 0.82 | 0.03 / 0.00 | 0.73 / 0.81 | 0.51 / 0.52 | 1.00 / 1.00 | 0.38 / 0.46 | 0.38 / 0.41 | 64 |
| mean of the possible lists | 1.00 / 1.00 | 1.00 / 1.00 | 0.20 / 0.30 | 0.16 / 0.10 | 0.70 / 0.95 | 0.70 / 0.90 | 1.00 / 1.00 | 0.96 / 0.95 | 0.99 / 1.00 | 0.77 / 0.81 | 0.92 / 0.98 | 0.89 / 0.95 | 0.65 / 0.80 | 0.64 / 0.72 | 0.65 / 0.80 | 0.65 / 0.74 | 0.86 / 0.90 | 0.90 / 0.97 | 0.64 / 0.76 | 0.65 / 0.77 | 23 |
| sum of the kinds | 0.16 / 0.40 | 1.00 / 1.00 | 0.04 / 0.00 | 0.28 / 0.40 | 0.07 / 0.00 | 0.83 / 0.95 | 0.12 / 0.05 | 1.00 / 1.00 | 0.13 / 0.13 | 0.94 / 1.00 | 0.88 / 0.97 | 0.88 / 0.95 | 0.09 / 0.12 | 0.71 / 0.80 | 0.07 / 0.06 | 0.72 / 0.80 | 0.51 / 0.52 | 0.88 / 0.96 | 0.40 / 0.46 | 0.40 / 0.43 | 87 |
| mean of the possible kinds | 1.00 / 1.00 | 1.00 / 1.00 | 0.20 / 0.30 | 0.16 / 0.10 | 0.71 / 0.95 | 0.70 / 0.95 | 1.00 / 1.00 | 0.96 / 0.95 | 0.99 / 1.00 | 0.77 / 0.81 | 0.87 / 0.97 | 0.84 / 0.92 | 0.66 / 0.80 | 0.64 / 0.75 | 0.65 / 0.80 | 0.65 / 0.75 | 0.86 / 0.90 | 0.86 / 0.94 | 0.65 / 0.78 | 0.65 / 0.78 | 32 |
| best kind | 1.00 / 1.00 | 1.00 / 1.00 | 0.17 / 0.30 | 0.22 / 0.40 | 0.63 / 0.95 | 0.76 / 0.95 | 0.97 / 1.00 | 0.99 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 0.93 / 0.98 | 0.95 / 1.00 | 0.58 / 0.80 | 0.69 / 0.82 | 0.60 / 0.80 | 0.69 / 0.82 | 0.90 / 0.95 | 0.94 / 0.99 | 0.63 / 0.81 | 0.64 / 0.81 | 20 |
| best kind, more words at a tie | 0.95 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.58 / 0.95 | 0.82 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 0.57 / 0.80 | 0.69 / 0.82 | 0.57 / 0.80 | 0.71 / 0.82 | 0.90 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 2 |
| each word first, then best kind | 1.00 / 1.00 | 1.00 / 1.00 | 0.17 / 0.30 | 0.22 / 0.40 | 0.63 / 0.95 | 0.76 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.58 / 0.80 | 0.69 / 0.82 | 0.60 / 0.80 | 0.69 / 0.82 | 0.91 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 0 |
| each word first, then best kind, more words at a tie | 0.95 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.22 / 0.40 | 0.58 / 0.95 | 0.82 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.57 / 0.80 | 0.69 / 0.82 | 0.57 / 0.80 | 0.71 / 0.82 | 0.90 / 0.95 | 1.00 / 1.00 | 0.63 / 0.81 | 0.64 / 0.81 | 0 |
| each word first, then best kind, the other kind at a tie | 0.95 / 1.00 | 1.00 / 1.00 | 0.16 / 0.30 | 0.23 / 0.50 | 0.55 / 0.95 | 0.82 / 0.95 | 0.99 / 1.00 | 1.00 / 1.00 | 0.95 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.55 / 0.80 | 0.70 / 0.82 | 0.55 / 0.80 | 0.72 / 0.85 | 0.90 / 0.96 | 1.00 / 1.00 | 0.62 / 0.81 | 0.63 / 0.82 | 0 |
| more words first, then best kind | 0.90 / 1.00 | 1.00 / 1.00 | 0.04 / 0.00 | 0.18 / 0.20 | 0.32 / 0.55 | 0.83 / 0.95 | 1.00 / 1.00 | 1.00 / 1.00 | 0.97 / 1.00 | 0.99 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.36 / 0.42 | 0.68 / 0.75 | 0.33 / 0.46 | 0.70 / 0.76 | 0.88 / 0.91 | 1.00 / 1.00 | 0.52 / 0.59 | 0.52 / 0.61 | 0 |
| best kind, short value by Dice | 0.37 / 0.40 | 1.00 / 1.00 | 0.02 / 0.00 | 0.32 / 0.50 | 0.03 / 0.00 | 0.78 / 0.90 | 0.97 / 1.00 | 0.99 / 1.00 | 0.83 / 0.97 | 0.94 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.04 / 0.05 | 0.71 / 0.80 | 0.03 / 0.00 | 0.72 / 0.82 | 0.81 / 0.86 | 1.00 / 1.00 | 0.37 / 0.42 | 0.38 / 0.41 | 6 |

### each item has a long text: BM25 and trigram, no embedder

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, long | paraphrase, long | multiStep, long | name, long | misspelled name, long | one word of the text, long | two words of the text, long | typo, long | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.98 / 1.00 | 0.94 / 1.00 | 0.94 / 0.98 | 0.97 / 1.00 | 0.62 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.95 / 0.99 | 0.62 / 0.70 | 0.63 / 0.72 | 14 |
| mean of the possible lists | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.98 / 1.00 | 0.94 / 1.00 | 0.94 / 0.98 | 0.97 / 1.00 | 0.62 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.95 / 0.99 | 0.62 / 0.70 | 0.63 / 0.72 | 14 |
| sum of the kinds | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.98 / 1.00 | 0.94 / 1.00 | 0.94 / 0.98 | 0.97 / 1.00 | 0.62 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.95 / 0.99 | 0.62 / 0.70 | 0.63 / 0.72 | 14 |
| mean of the possible kinds | 1.00 / 1.00 | 0.14 / 0.10 | 0.68 / 0.90 | 0.98 / 1.00 | 0.94 / 1.00 | 0.94 / 0.98 | 0.97 / 1.00 | 0.62 / 0.70 | 0.63 / 0.72 | 0.88 / 0.93 | 0.95 / 0.99 | 0.62 / 0.70 | 0.63 / 0.72 | 14 |
| best kind | 1.00 / 1.00 | 0.11 / 0.20 | 0.71 / 0.95 | 0.98 / 1.00 | 0.93 / 1.00 | 0.94 / 0.98 | 0.95 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0.87 / 0.95 | 0.94 / 0.99 | 0.61 / 0.80 | 0.63 / 0.76 | 18 |
| best kind, more words at a tie | 1.00 / 1.00 | 0.15 / 0.10 | 0.72 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 0.90 / 0.94 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 2 |
| each word first, then best kind | 1.00 / 1.00 | 0.11 / 0.20 | 0.71 / 0.95 | 1.00 / 1.00 | 0.93 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0.88 / 0.95 | 1.00 / 1.00 | 0.61 / 0.80 | 0.63 / 0.76 | 0 |
| each word first, then best kind, more words at a tie | 1.00 / 1.00 | 0.15 / 0.10 | 0.72 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 0.90 / 0.94 | 1.00 / 1.00 | 0.62 / 0.75 | 0.64 / 0.74 | 0 |
| each word first, then best kind, the other kind at a tie | 1.00 / 1.00 | 0.15 / 0.10 | 0.70 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.64 / 0.78 | 0.64 / 0.76 | 0.89 / 0.94 | 1.00 / 1.00 | 0.64 / 0.78 | 0.64 / 0.76 | 0 |
| more words first, then best kind | 1.00 / 1.00 | 0.13 / 0.10 | 0.70 / 0.95 | 1.00 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.60 / 0.72 | 0.63 / 0.74 | 0.89 / 0.94 | 1.00 / 1.00 | 0.60 / 0.72 | 0.63 / 0.74 | 0 |
| best kind, short value by Dice | 1.00 / 1.00 | 0.06 / 0.10 | 0.66 / 0.80 | 0.98 / 1.00 | 0.88 / 0.97 | 1.00 / 1.00 | 1.00 / 1.00 | 0.58 / 0.68 | 0.60 / 0.68 | 0.85 / 0.91 | 1.00 / 1.00 | 0.58 / 0.68 | 0.60 / 0.68 | 4 |

### each item has a long text: BM25, embedding and trigram

Each cell is: mean reciprocal rank / part of the targets in the first 5.

| rule | lexical, long | paraphrase, long | multiStep, long | name, long | misspelled name, long | one word of the text, long | two words of the text, long | typo, long | common word, long | all other queries | all words of the text | typo | common word | wrong orders |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| sum of the lists | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.91 / 0.97 | 1.00 / 1.00 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 0.88 / 0.94 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 2 |
| mean of the possible lists | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.91 / 0.97 | 1.00 / 1.00 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 0.88 / 0.94 | 1.00 / 1.00 | 0.64 / 0.78 | 0.66 / 0.78 | 2 |
| sum of the kinds | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.92 / 0.98 | 0.87 / 0.97 | 0.86 / 0.92 | 0.65 / 0.78 | 0.66 / 0.79 | 0.88 / 0.95 | 0.87 / 0.94 | 0.65 / 0.78 | 0.66 / 0.79 | 26 |
| mean of the possible kinds | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.92 / 0.98 | 0.87 / 0.97 | 0.86 / 0.92 | 0.65 / 0.78 | 0.66 / 0.79 | 0.88 / 0.95 | 0.87 / 0.94 | 0.65 / 0.78 | 0.66 / 0.79 | 26 |
| best kind | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 0.99 / 1.00 | 0.98 / 1.00 | 0.91 / 0.98 | 0.95 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 0.93 / 0.99 | 0.65 / 0.80 | 0.65 / 0.80 | 18 |
| best kind, more words at a tie | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 0.97 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 0.99 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 4 |
| each word first, then best kind | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| each word first, then best kind, more words at a tie | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| each word first, then best kind, the other kind at a tie | 1.00 / 1.00 | 0.19 / 0.30 | 0.71 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0.91 / 0.95 | 1.00 / 1.00 | 0.65 / 0.80 | 0.65 / 0.80 | 0 |
| more words first, then best kind | 1.00 / 1.00 | 0.15 / 0.10 | 0.70 / 0.95 | 1.00 / 1.00 | 0.98 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 0.62 / 0.72 | 0.63 / 0.74 | 0.91 / 0.94 | 1.00 / 1.00 | 0.62 / 0.72 | 0.63 / 0.74 | 0 |
| best kind, short value by Dice | 1.00 / 1.00 | 0.20 / 0.20 | 0.69 / 0.90 | 0.99 / 1.00 | 0.92 / 0.98 | 1.00 / 1.00 | 1.00 / 1.00 | 0.63 / 0.72 | 0.65 / 0.76 | 0.88 / 0.93 | 1.00 / 1.00 | 0.63 / 0.72 | 0.65 / 0.76 | 1 |

### When a short field is found: trigram alone, over the short fields

Each cell is: mean reciprocal rank / part of the targets that are found / items found.

| rule | lexical | paraphrase | multiStep | name | misspelled name | one word of the text | two words of the text | typo | common word |
|---|---|---|---|---|---|---|---|---|---|
| one shared trigram | 1.00 / 1.00 / 18.9 | 0.19 / 0.70 / 28.1 | 0.70 / 0.95 / 30.0 | 1.00 / 1.00 / 17.3 | 0.99 / 1.00 / 16.4 | 0.69 / 0.69 / 2.6 | 0.78 / 0.82 / 8.2 | 0.65 / 0.88 / 25.1 | 0.65 / 0.90 / 28.2 |
| half of the trigrams of a query word | 1.00 / 1.00 / 3.9 | 0.10 / 0.10 / 5.3 | 0.70 / 0.95 / 6.4 | 1.00 / 1.00 / 8.5 | 0.99 / 1.00 / 8.0 | 0.68 / 0.68 / 1.1 | 0.79 / 0.81 / 1.7 | 0.62 / 0.72 / 5.1 | 0.62 / 0.75 / 5.5 |
| each trigram of a query word | 1.00 / 1.00 / 2.6 | 0.10 / 0.10 / 1.2 | 0.70 / 0.95 / 2.6 | 1.00 / 1.00 / 7.6 | 0.98 / 0.98 / 7.5 | 0.68 / 0.68 / 0.7 | 0.79 / 0.79 / 0.9 | 0.62 / 0.72 / 2.1 | 0.62 / 0.75 / 2.2 |
| the query word, or one edit | 1.00 / 1.00 / 6.6 | 0.11 / 0.20 / 12.4 | 0.70 / 0.95 / 19.4 | 1.00 / 1.00 / 9.6 | 0.99 / 1.00 / 9.6 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.4 | 0.63 / 0.78 / 13.7 | 0.64 / 0.84 / 21.1 |
| the query word, or one edit, with a shared trigram | 1.00 / 1.00 / 2.9 | 0.10 / 0.10 / 2.0 | 0.70 / 0.95 / 3.7 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.78 / 0.79 / 1.3 | 0.63 / 0.75 / 3.0 | 0.63 / 0.75 / 4.0 |
| as before, and not a field inside the query word (main) | 1.00 / 1.00 / 2.9 | 0.10 / 0.10 / 2.1 | 0.70 / 0.95 / 3.6 | 1.00 / 1.00 / 8.6 | 0.99 / 1.00 / 8.4 | 0.68 / 0.68 / 0.9 | 0.79 / 0.79 / 1.3 | 0.63 / 0.75 / 3.0 | 0.63 / 0.75 / 4.0 |

### Single cases: whether the field is found

| query | field | one shared trigram | half of the trigrams of a query word | each trigram of a query word | the query word, or one edit | the query word, or one edit, with a shared trigram | as before, and not a field inside the query word (main) |
|---|---|---|---|---|---|---|---|
| `commit` | `MIT` | yes | no | no | no | no | no |
| `emit` | `MIT` | yes | yes | no | yes | yes | no |
| `commits` | `commit` | yes | yes | no | yes | yes | yes |
| `comm` | `commit` | yes | yes | yes | yes | yes | yes |
| `comit` | `commit` | yes | yes | no | yes | yes | yes |
| `comimt` | `commit` | yes | no | no | yes | yes | yes |
| `chain` | `keychain` | yes | yes | yes | yes | yes | yes |
| `main` | `keychain` | yes | yes | no | no | no | no |
| `deploying` | `deploy` | yes | yes | no | no | no | no |
| `getuser` | `get_user` | yes | yes | no | yes | yes | yes |
| `gitHub` | `git` | yes | yes | yes | yes | yes | yes |
| `go` | `go` | no | no | no | yes | yes | yes |
| `golang` | `go` | no | no | no | no | no | no |
| `usr` | `user` | no | no | no | no | no | no |

### The rule of main: the labeled catalog

Each cell is: mean reciprocal rank / part of the targets in the first 5; then the wrong orders.

| catalog | embedder | form | all other queries | all words of the text | typo | common word | two words of the text, the target has no long text | wrong orders, two words of the text, the target has no long text | wrong orders |
|---|---|---|---|---|---|---|---|---:|---:|
| one half of the items has a long text | no | main | 0.86 / 0.94 | 1.00 / 1.00 | 0.56 / 0.75 | 0.54 / 0.75 | 0.79 / 0.79 | 0 | 0 |
| one half of the items has a long text | yes | main | 0.80 / 0.97 | 1.00 / 1.00 | 0.61 / 0.86 | 0.60 / 0.87 | 0.53 / 0.79 | 0 | 0 |
| each item has a long text | no | main | 0.89 / 0.94 | 1.00 / 1.00 | 0.63 / 0.75 | 0.63 / 0.75 | - | - | 0 |
| each item has a long text | yes | main | 0.92 / 1.00 | 1.00 / 1.00 | 0.77 / 0.97 | 0.77 / 1.00 | - | - | 0 |

### The rule of main: the cases

Each cell is: the place of the right item (1 is first, - is not found); the first item when it is not first; the count of items found.

| case | query | right item | main | main, embedder |
|---|---|---|---|---|
| Rules | `main branch` | user:no-push | 1 / 1 | 1 / 2 |
| Rules | `main` | user:no-push | 1 / 1 | 1 / 2 |
| Skills | `commit` | commit | 1 / 1 | 1 / 2 |
| Multitool | `environment variable` | environment.variables | 1 / 3 | 1 / 21 |
| Multitool | `operating system` | environment.os | 1 / 1 | 1 / 21 |
| Multitool | `current date` | environment.now | 3 (git.branches) / 8 | 1 / 21 |
| Multitool | `what time is it` | environment.now | 2 (files.read) / 21 | 2 (files.read) / 21 |
| Multitool | `diff` | git.diff | 1 / 1 | 1 / 21 |
| Multitool | `blame` | git.blame | 1 / 1 | 1 / 21 |
| Multitool | `branch` | git.branches | 1 / 7 | 1 / 21 |
| Multitool | `what is the date today` | environment.now | 2 (files.edit) / 21 | 2 (files.edit) / 21 |
| Multitool | `which operating system is this` | environment.os | 1 / 19 | 1 / 21 |
| Multitool | `show the current branch` | git.branches | 1 / 21 | 1 / 21 |
| Multitool | `who changed this line` | git.blame | 2 (git.changes) / 13 | 2 (git.changes) / 21 |
| Multitool | `list the files in a folder` | files.list | 1 / 21 | 1 / 21 |
| Multitool | `delete a file` | files.delete | 1 / 20 | 1 / 21 |
| Multitool | `search for text in files` | files.grep | 1 / 21 | 1 / 21 |
| Multitool | `write text to a file` | files.write | 1 / 21 | 1 / 21 |
| all | mean reciprocal rank | | 0.88 | 0.92 |
| all | wrong orders | | 1 | 1 |
