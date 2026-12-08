# Prefix benchmark run of 2026-12-07

This folder has the result of one run of the `PrefixBenchmark` executable (card
01M96V89PQHKKF6CD47QYQDB2K). It measures the query prefix and the document prefix of the
embedder that the hosts use by default.

## Command

The run used one of the build slots of the machine. No other model run was in progress:

```sh
swift run -c release --package-path Benchmarks PrefixBenchmark --output Benchmarks/Results/2026-12-07-prefix
```

## The embedder

- `erjigit17/embeddinggemma-300m-ane-coreml` (Core ML), the default embedding model of each
  profile (FoundationModelsRouter `Core/ProfileDefinition.swift:67`). It was loaded with
  `ModelPool(loader: CoreMLModelLoader())` of FoundationModelsExtras, the loader of a host.
  The download was 327 MiB.
- The prefixes are those of FoundationModelsRouter `EmbeddingPrefix.swift:33-37`: the query
  prefix `task: search result | query: ` and the document prefix `title: none | text: `.
- The registry calls only `embed(texts:)`, which adds no prefix. So today the registry
  embeds with no prefix.

## The load of the machine

Machine: 30 cores. Load average (1, 5 and 15 minutes): start 40.1 / 30.1 / 25.5 (20:04:50),
end 39.5 / 30.3 / 25.6 (20:05:01). A load changes no rank, only the time.

## Result

The catalog has 62 items and 30 intents with a target. Each cell is the mean reciprocal
rank / the part of the targets in the first 5.

| Kind | Cosine, no prefix | Cosine, query prefix | Cosine, both prefixes | Search, each condition |
|---|---|---|---|---|
| lexical | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 | 1.000 / 1.00 |
| paraphrase | 0.950 / 1.00 | 1.000 / 1.00 | 0.950 / 1.00 | 0.186 to 0.191 / 0.20 |
| multiStep | 1.000 / 0.95 | 0.950 / 1.00 | 1.000 / 1.00 | 1.000 / 0.95 |

- **The prefixes:** each difference is one intent. The cosine rank is at its maximum on this
  catalog, so the catalog cannot show a gain or a cost of the prefixes. Recommendation: no
  change of the code. A larger labeled catalog is necessary to measure an effect.
- **The search ranks a paraphrase far below the cosine rank:** 0.19 against 0.95 to 1.00, in
  each condition, with a vector for each item (the search embedded 62 document texts before
  the first query). This is not an effect of the prefixes. It is a separate finding of the
  ranking, for a new card.

## An earlier run

A first run on the same day had a defect: the benchmark made its searcher with `items:`,
which embeds the catalog only at the first search, so it waited for no embed. This run
fills the catalog with `update(items:)` and waits for the embed, and the report gives the
count of document texts before the first query. The search result did not change, so the
defect was not the cause of the low paraphrase rank.
