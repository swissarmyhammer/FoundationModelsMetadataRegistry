---
assignees:
- claude-code
position_column: todo
position_ordinal: '8780'
title: A paraphrase target is not behind each item that BM25 finds by a common word
---
## What
The long value of the fusion is the mean of the BM25 value and the cosine value. A paraphrase target that BM25 does not rank gets at most 0.5, so it is behind each item that BM25 finds by any query word (finding of card n2fshaf, main f177c0a, Benchmarks/Results/2026-12-08-paraphrase-signals: paraphrase MRR 0.191 with each signal, 0.833 with trigram and cosine, 0.950 with cosine only).

## Candidates (measure each, choose by the result)
- The long value is the better of the two values (as the rule "best kind" already does between the short and the long kind).
- The mean only over the lists that rank the item.

## Done when
- PrefixBenchmark (each signal) and MixedCatalogBenchmark (2026-12-06-mixed-catalog) are measured before and after; lexical, paraphrase, multi-step and off-topic ranks are in a new result folder.
- The change keeps lexical at 1.000 and does not lower the mixed catalog result; else no change, and the card says why.
- The RetrievalScorer doc and CHANGELOG say the new rule and its source.
This changes what a person sees in each search, so the coordinator releases it first. #search-consistency