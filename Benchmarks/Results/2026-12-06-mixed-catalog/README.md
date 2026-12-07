# Mixed catalog run of 2026-12-06

This folder has the result of one run of the `MixedCatalogBenchmark` executable.
It is the source of the rule "best kind" of `RetrievalScorer` (plan.md decision
#18). `report.md` has the tables.

## Command

```sh
swift run -c release --package-path Benchmarks MixedCatalogBenchmark
```

## What it measures

- The catalog: the labeled catalog of the ranking benchmark, 62 items.
- The embedder: `mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ`.
- The queries: the labeled intents, the name of each item, and the name of each
  item with one letter absent.
- Two catalogs: one half of the items has a long text (in two rounds, so each item
  is measured in the two kinds), and each item has a long text.
- Five rules that fuse the ranked lists with no weight.

## Result

Mean reciprocal rank / part of the targets in the first 5, over all queries:

| Catalog | Sum of the lists | Best kind |
|---|---:|---:|
| one half has a long text, with the embedding | 0.52 / 0.52 | 0.90 / 0.95 |
| one half has a long text, no embedder | 0.79 / 0.88 | 0.85 / 0.95 |
| each item has a long text, with the embedding | 0.89 / 0.94 | 0.91 / 0.95 |
| each item has a long text, no embedder | 0.88 / 0.93 | 0.87 / 0.95 |

- "Best kind" is the better rule in three of the four cases. With no embedder and a
  long text in each item, its mean reciprocal rank is 0.01 lower.
- A paraphrase is weak with each rule. The best value is 0.20 when each item has a
  long text.
