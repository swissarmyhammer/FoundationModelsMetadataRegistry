# Short text and order key run of 2026-12-07

This folder has the result of one run of the `MixedCatalogBenchmark` executable. It is
the source of two rules of `RetrievalScorer` (plan.md decision #18): when a word of the
query finds a short text (`ShortTextMatch`), and which items are first (the items with
each rare word). `report.md` has the tables.

## Command

```sh
swift run -c release --package-path Benchmarks MixedCatalogBenchmark
```

## What it measures

- When a short field is found: seven rules, over the labeled catalog of 62 items, with the
  value `MIT` on each item, by the trigram signal alone. The single cases show each rule
  for one query word and one field.
- The order key: N (only "best kind"), A (the items with each word first), I (the items
  with each rare word first), each with the trigram rule "as before, but the query word
  with no last letter is found" (S2), and "main now" (one shared trigram, A). The labeled
  catalog, as in `2026-12-06-mixed-catalog`, and the cases of FoundationModelsRules,
  FoundationModelsSkills and FoundationModelsMultitool. The Multitool catalog is its 21
  environment, git and files tools (`MultitoolCatalog.swift`); its first seven queries are
  those of its tests, and the other eight are written for this run.
- The embedder: `mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ`.

## Result

- The trigram rule in use is S, "as before, and not a field inside the query word". S2 has
  one cell that is worse: the two words of a text, a mean reciprocal rank of 0.78 against
  0.79. So `commits` does not find `commit` by the trigram signal.
- The order key in use is I. On the labeled catalog it is equal to A in each cell, with no
  wrong order. N puts an item with each word behind 17 times with no embedder, and it is
  worse on each row. In the cases, I corrects `list the files in a folder`. No form
  corrects `current date`: `environment.now` has no "current" in its texts.
- The order table ran with S2. S differs from S2 only for a field that is the query word
  with no last letter.
