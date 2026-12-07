# Mixed catalog run of 2026-12-06

This folder has the result of one run of the `MixedCatalogBenchmark` executable.
It is the source of the two ranking rules of `RetrievalScorer` (plan.md decision
#18): the items with each word of the query are first, and then "best kind". `report.md` has the tables.

## Command

```sh
swift run -c release --package-path Benchmarks MixedCatalogBenchmark
```

## What it measures

- The catalog: the labeled catalog of the ranking benchmark, 62 items.
- The embedder: `mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ`.
- The queries: the labeled intents, the name of each item, and the name of each
  item with one letter absent. Two more kinds are the one and the two rarest words of a
  long text. They were made for the fault that FoundationModelsRules found, so the tables
  show them apart.
- Two catalogs: one half of the items has a long text (in two rounds, so each item
  is measured in the two kinds), and each item has a long text.
- Eleven rules that fuse the ranked lists with no weight.
- The wrong orders: the count of queries where an item with each word of the query is
  behind an item that does not have each word.

## Result

Each cell is the mean reciprocal rank / the part of the targets in the first 5.

All queries but the words of a long text:

| Catalog | Sum of the lists | Best kind | Each word first, then best kind | and more words at a tie | and the other kind at a tie |
|---|---:|---:|---:|---:|---:|
| one half has a long text, no embedder | 0.79 / 0.88 | 0.85 / 0.95 | 0.87 / 0.95 | 0.88 / 0.94 | 0.86 / 0.94 |
| one half has a long text, with the embedding | 0.52 / 0.52 | 0.90 / 0.95 | 0.91 / 0.95 | 0.91 / 0.95 | 0.90 / 0.95 |
| each item has a long text, no embedder | 0.88 / 0.93 | 0.87 / 0.95 | 0.88 / 0.95 | 0.90 / 0.94 | 0.89 / 0.94 |
| each item has a long text, with the embedding | 0.89 / 0.94 | 0.91 / 0.95 | 0.91 / 0.95 | 0.91 / 0.95 | 0.91 / 0.95 |

The words of a long text:

| Catalog | Sum of the lists | Best kind | Each word first, then best kind | and more words at a tie | and the other kind at a tie |
|---|---:|---:|---:|---:|---:|
| one half has a long text, no embedder | 0.96 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| one half has a long text, with the embedding | 0.99 / 1.00 | 0.90 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| each item has a long text, no embedder | 0.96 / 1.00 | 0.95 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |
| each item has a long text, with the embedding | 0.99 / 1.00 | 0.89 / 0.99 | 1.00 / 1.00 | 1.00 / 1.00 | 1.00 / 1.00 |

The wrong orders:

| Catalog | Sum of the lists | Best kind | Each word first, then best kind | and more words at a tie | and the other kind at a tie |
|---|---:|---:|---:|---:|---:|
| one half has a long text, no embedder | 31 | 28 | 0 | 0 | 0 |
| one half has a long text, with the embedding | 66 | 27 | 0 | 0 | 0 |
| each item has a long text, no embedder | 14 | 18 | 0 | 0 | 0 |
| each item has a long text, with the embedding | 5 | 24 | 0 | 0 | 0 |

- "Each word first, then best kind" is the rule in use. It is the only one of the
  three rules that start with "each word first" with no cell of `report.md` that is worse than "best kind". Its wrong orders
  are 0 by its definition.
- The two rules for a tie lose the items with only short metadata. With no embedder, the
  multi-step queries for such an item go from 0.55 to 0.43 and 0.41.
- A paraphrase is weak with each rule. The best value is 0.20 when each item has a long
  text.
