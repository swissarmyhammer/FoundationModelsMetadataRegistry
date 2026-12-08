---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9bd0ewpskcw90ww03g8xqgq
  text: |-
    ### Measure — not at the gate yet (local branch long-value a38d2e8, not pushed)
    Cached embeddinggemma, no download. MRR / first 5.
    PrefixBenchmark, each signal, no prefix: paraphrase now (mean of the lists in use) 0.191/0.20 → mean of the lists that RANK the item 0.699/0.80 → the better value 0.670/1.00. Cosine only 0.950/1.00. Lexical 1.000 in each rule and condition; multiStep 1.000/0.95 → 1.000/1.00 (ranked mean).
    MixedCatalogBenchmark (with embedder, "all other queries"): half long: mean 0.91/0.95, better 0.85/0.96, ranked mean 0.89/0.97; each long: 0.91/0.95, 0.91/1.00, 0.93/0.99. Cases MRR 0.94 / 0.97 / 0.94. No embedder: equal.
    Why not near 0.95: with RRF k=60 a first place in BM25 or trigram gives the same 1.0 as the first cosine place, and a weak BM25 hit on a common word ("the", "my") lowers the target's mean. Ranked mean: 2 of 10 targets out of the first 5 (musicTuneGuitar 8, fsCompressFolder 9). Better value: each target in the first 5, but at place 2 by a tie with a BM25/trigram first; and -0.06 MRR on the half catalog (fails "no regression").
    Ranked mean breaks EmbeddingTests.itemsWithoutEmbeddings... (a zero query vector: a cosine tie puts the item with no word first).
    Asked the coordinator: accept ranked mean (big gain, lexical kept, mixed -0.02 MRR / +0.02 first 5 on the half catalog), or go on (a BM25 list of rare words only).
  timestamp: 2026-12-08T18:00:17.046807+00:00
- actor: claude-code
  id: 01m9befw0dzbn845rdny27p8zn
  text: |-
    ### commit — changed
    - evidence: main f0b4e98. (A)+(B): the long value is the mean over the lists that rank the item, and BM25 reads only the rare query words. 489 tests pass; benchmark build clean; review 0 findings (after fixes: one rare rule, reference with known words in query order, unseen-word case, benchmark helper).
    - Results: Benchmarks/Results/2026-12-08-long-value. Paraphrase 0.191/0.20 → 0.738/0.90; lexical 1.000; mixed half 0.91/0.95 → 0.89/0.97, each 0.91/0.95 → 0.94/0.99.
    - Gate (1) "near cosine alone" NOT met; the coordinator accepted this step and changed the gate for this commit. The gap is a new card.
    - Also fixed: the flaky parallel reference test (Set order in BM25Corpus.score of the test reference).
  timestamp: 2026-12-08T18:26:10.573582+00:00
position_column: done
position_ordinal: de80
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