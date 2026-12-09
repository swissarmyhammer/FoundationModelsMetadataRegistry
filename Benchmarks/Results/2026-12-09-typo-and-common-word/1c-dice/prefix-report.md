# Prefix benchmark

Date: 2026-12-09T21:04:02Z
Embedder: `erjigit17/embeddinggemma-300m-ane-coreml` (Core ML)
Signals of the search: bm25, cosine, trigram
Prefixes from: FoundationModelsRouter Sources/FoundationModelsRouter/EmbeddingPrefix.swift:33-37; the same texts are in config_sentence_transformers.json of https://huggingface.co/mlx-community/embeddinggemma-300m-bf16 (the Google card is gated and was not read)
Token limit of the model: 128. Tokens of the query prefix: 8; of the document prefix: 7.
Catalog: 62 items, 40 intents (`BenchmarkSupport`). An off-topic intent has no target, so it is not in the tables.
Derived queries (`BenchmarkProbes`): 30 in the typo set (rows "typo, <kind>"), 60 common-word probes (rows "common word, <kind>"), with the common words `a`, `in`; sets A, B and C (rows "A...", "B...", "C..."). A row of the catalog "domain value" searches the items with the metadata value of their domain; a row of the catalog "no long text" searches the items with no long text (its cosine cell is "-").
Load average (1 / 5 / 15 min): start 13.3 / 16.1 / 15.3, end 11.8 / 15.5 / 15.1.

Each cell is: mean reciprocal rank of the first target / part of the targets in the first "Recall at" places (5, or the count of the items of the domain for row B1).

## no prefix

Query prefix: `""`. Document prefix: `""`.
The search embedded each query text with no change: yes. Texts that the search embedded as documents before the first query: 62 (items: 62). Texts longer than the token limit: 0 items, 0 queries.

| Kind | Catalog | Queries | Recall at | Cosine | Search |
|---|---|---:|---:|---:|---:|
| lexical | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | plain | 10 | 5 | 0.950 / 1.00 | 0.783 / 1.00 |
| multiStep | plain | 10 | 5 | 1.000 / 0.95 | 1.000 / 1.00 |
| typo, lexical | plain | 10 | 5 | 0.950 / 1.00 | 1.000 / 1.00 |
| typo, paraphrase | plain | 10 | 5 | 0.950 / 1.00 | 0.850 / 1.00 |
| typo, multiStep | plain | 10 | 5 | 0.950 / 0.95 | 1.000 / 0.95 |
| common word, lexical | plain | 20 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| common word, paraphrase | plain | 20 | 5 | 0.900 / 1.00 | 0.717 / 1.00 |
| common word, multiStep | plain | 20 | 5 | 1.000 / 0.97 | 1.000 / 1.00 |
| A1 plural of an id word | plain | 96 | 5 | 0.811 / 0.89 | 0.798 / 0.89 |
| A2 plural, lexical | plain | 10 | 5 | 1.000 / 1.00 | 0.950 / 1.00 |
| B1 domain value alone | domain value | 8 | domain size | 1.000 / 0.90 | 1.000 / 1.00 |
| B2 domain catalog, lexical | domain value | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 5 | 0.950 / 1.00 | 0.783 / 1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 5 | 1.000 / 0.95 | 1.000 / 1.00 |
| B3 domain value and rare word | domain value | 62 | 5 | 0.924 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1 | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2 | plain | 8 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3 | plain | 5 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4 | plain | 2 | 5 | 0.750 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5 | plain | 1 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1 | plain | 58 | 5 | 0.961 / 1.00 | 0.974 / 1.00 |
| C partial, name, cut 2 | plain | 47 | 5 | 0.935 / 0.98 | 0.968 / 1.00 |
| C partial, name, cut 3 | plain | 24 | 5 | 0.874 / 0.92 | 0.938 / 1.00 |
| C partial, name, cut 4 | plain | 13 | 5 | 0.881 / 0.92 | 0.923 / 1.00 |
| C partial, name, cut 5 | plain | 11 | 5 | 0.877 / 0.91 | 0.955 / 1.00 |
| C partial, name, cut 6 | plain | 6 | 5 | 0.842 / 0.83 | 0.917 / 1.00 |
| C partial, name, cut 7 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9 | plain | 1 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 5 | - | 1.000 / 1.00 |

## query prefix

Query prefix: `"task: search result | query: "`. Document prefix: `""`.
The search embedded each query text with no change: yes. Texts that the search embedded as documents before the first query: 62 (items: 62). Texts longer than the token limit: 0 items, 0 queries.

| Kind | Catalog | Queries | Recall at | Cosine | Search |
|---|---|---:|---:|---:|---:|
| lexical | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | plain | 10 | 5 | 1.000 / 1.00 | 0.850 / 1.00 |
| multiStep | plain | 10 | 5 | 0.950 / 1.00 | 1.000 / 1.00 |
| typo, lexical | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, paraphrase | plain | 10 | 5 | 0.950 / 1.00 | 0.850 / 1.00 |
| typo, multiStep | plain | 10 | 5 | 0.950 / 0.95 | 1.000 / 0.95 |
| common word, lexical | plain | 20 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| common word, paraphrase | plain | 20 | 5 | 0.975 / 1.00 | 0.775 / 1.00 |
| common word, multiStep | plain | 20 | 5 | 0.950 / 1.00 | 1.000 / 1.00 |
| A1 plural of an id word | plain | 96 | 5 | 0.890 / 0.95 | 0.878 / 0.95 |
| A2 plural, lexical | plain | 10 | 5 | 1.000 / 1.00 | 0.950 / 1.00 |
| B1 domain value alone | domain value | 8 | domain size | 1.000 / 0.92 | 1.000 / 1.00 |
| B2 domain catalog, lexical | domain value | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 5 | 1.000 / 1.00 | 0.850 / 1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 5 | 0.950 / 1.00 | 1.000 / 1.00 |
| B3 domain value and rare word | domain value | 62 | 5 | 0.934 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1 | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2 | plain | 8 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3 | plain | 5 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5 | plain | 1 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 5 | 0.900 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1 | plain | 58 | 5 | 0.991 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 2 | plain | 47 | 5 | 0.945 / 0.98 | 0.989 / 1.00 |
| C partial, name, cut 3 | plain | 24 | 5 | 0.902 / 0.96 | 0.958 / 1.00 |
| C partial, name, cut 4 | plain | 13 | 5 | 0.877 / 1.00 | 0.923 / 1.00 |
| C partial, name, cut 5 | plain | 11 | 5 | 0.917 / 0.91 | 0.955 / 1.00 |
| C partial, name, cut 6 | plain | 6 | 5 | 0.847 / 0.83 | 0.917 / 1.00 |
| C partial, name, cut 7 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9 | plain | 1 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 5 | - | 1.000 / 1.00 |

## query prefix and document prefix

Query prefix: `"task: search result | query: "`. Document prefix: `"title: none | text: "`.
The search embedded each query text with no change: yes. Texts that the search embedded as documents before the first query: 62 (items: 62). Texts longer than the token limit: 0 items, 0 queries.

| Kind | Catalog | Queries | Recall at | Cosine | Search |
|---|---|---:|---:|---:|---:|
| lexical | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | plain | 10 | 5 | 0.950 / 1.00 | 0.800 / 1.00 |
| multiStep | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, lexical | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| typo, paraphrase | plain | 10 | 5 | 0.950 / 1.00 | 0.850 / 1.00 |
| typo, multiStep | plain | 10 | 5 | 1.000 / 0.95 | 1.000 / 0.95 |
| common word, lexical | plain | 20 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| common word, paraphrase | plain | 20 | 5 | 0.950 / 1.00 | 0.750 / 1.00 |
| common word, multiStep | plain | 20 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| A1 plural of an id word | plain | 96 | 5 | 0.892 / 0.95 | 0.875 / 0.95 |
| A2 plural, lexical | plain | 10 | 5 | 1.000 / 1.00 | 0.950 / 1.00 |
| B1 domain value alone | domain value | 8 | domain size | 1.000 / 0.93 | 1.000 / 1.00 |
| B2 domain catalog, lexical | domain value | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| B2 domain catalog, paraphrase | domain value | 10 | 5 | 0.950 / 1.00 | 0.800 / 1.00 |
| B2 domain catalog, multiStep | domain value | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| B3 domain value and rare word | domain value | 62 | 5 | 0.952 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1 | plain | 10 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 2 | plain | 8 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 3 | plain | 5 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 4 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 5 | plain | 1 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 1 | plain | 9 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 2 | plain | 7 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 3 | plain | 5 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, multiStep, cut 4 | plain | 3 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 1 | plain | 58 | 5 | 0.966 / 1.00 | 0.983 / 1.00 |
| C partial, name, cut 2 | plain | 47 | 5 | 0.951 / 1.00 | 0.979 / 1.00 |
| C partial, name, cut 3 | plain | 24 | 5 | 0.890 / 1.00 | 0.938 / 1.00 |
| C partial, name, cut 4 | plain | 13 | 5 | 0.883 / 0.92 | 0.923 / 1.00 |
| C partial, name, cut 5 | plain | 11 | 5 | 0.920 / 0.91 | 0.955 / 1.00 |
| C partial, name, cut 6 | plain | 6 | 5 | 0.854 / 0.83 | 0.917 / 1.00 |
| C partial, name, cut 7 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 8 | plain | 2 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, name, cut 9 | plain | 1 | 5 | 1.000 / 1.00 | 1.000 / 1.00 |
| C partial, lexical, cut 1, no long text | no long text | 10 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 2, no long text | no long text | 8 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 3, no long text | no long text | 5 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 4, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, lexical, cut 5, no long text | no long text | 1 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 1, no long text | no long text | 9 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 2, no long text | no long text | 7 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 3, no long text | no long text | 5 | 5 | - | 1.000 / 1.00 |
| C partial, multiStep, cut 4, no long text | no long text | 3 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 1, no long text | no long text | 58 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 2, no long text | no long text | 47 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 3, no long text | no long text | 24 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 4, no long text | no long text | 13 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 5, no long text | no long text | 11 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 6, no long text | no long text | 6 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 7, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 8, no long text | no long text | 2 | 5 | - | 1.000 / 1.00 |
| C partial, name, cut 9, no long text | no long text | 1 | 5 | - | 1.000 / 1.00 |
