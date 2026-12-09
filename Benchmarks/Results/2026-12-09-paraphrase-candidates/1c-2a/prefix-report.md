# Prefix benchmark

Date: 2026-12-09T19:39:32Z
Embedder: `erjigit17/embeddinggemma-300m-ane-coreml` (Core ML)
Signals of the search: bm25, cosine, trigram
Prefixes from: FoundationModelsRouter Sources/FoundationModelsRouter/EmbeddingPrefix.swift:33-37; the same texts are in config_sentence_transformers.json of https://huggingface.co/mlx-community/embeddinggemma-300m-bf16 (the Google card is gated and was not read)
Token limit of the model: 128. Tokens of the query prefix: 8; of the document prefix: 7.
Catalog: 62 items, 40 intents (`BenchmarkSupport`). An off-topic intent has no target, so it is not in the tables.
Load average (1 / 5 / 15 min): start 23.9 / 29.5 / 29.6, end 22.9 / 29.2 / 29.5.

Each cell is: mean reciprocal rank / part of the targets in the first 5.

## no prefix

Query prefix: `""`. Document prefix: `""`.
The search embedded each intent text with no change: yes. Texts that the search embedded as documents before the first query: 62 (items: 62). Texts longer than the token limit: 0 items, 0 intents.

| Kind | Intents | Cosine | Search |
|---|---:|---:|---:|
| lexical | 10 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | 10 | 0.950 / 1.00 | 0.783 / 1.00 |
| multiStep | 10 | 1.000 / 0.95 | 1.000 / 1.00 |

## query prefix

Query prefix: `"task: search result | query: "`. Document prefix: `""`.
The search embedded each intent text with no change: yes. Texts that the search embedded as documents before the first query: 62 (items: 62). Texts longer than the token limit: 0 items, 0 intents.

| Kind | Intents | Cosine | Search |
|---|---:|---:|---:|
| lexical | 10 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | 10 | 1.000 / 1.00 | 0.850 / 1.00 |
| multiStep | 10 | 0.950 / 1.00 | 1.000 / 1.00 |

## query prefix and document prefix

Query prefix: `"task: search result | query: "`. Document prefix: `"title: none | text: "`.
The search embedded each intent text with no change: yes. Texts that the search embedded as documents before the first query: 62 (items: 62). Texts longer than the token limit: 0 items, 0 intents.

| Kind | Intents | Cosine | Search |
|---|---:|---:|---:|
| lexical | 10 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | 10 | 0.950 / 1.00 | 0.800 / 1.00 |
| multiStep | 10 | 1.000 / 1.00 | 1.000 / 1.00 |
