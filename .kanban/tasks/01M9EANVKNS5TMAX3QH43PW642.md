---
assignees:
- claude-code
position_column: todo
position_ordinal: '80'
title: 'Plural of a name word: the weakest query kind of the retrieval rank'
---
The benchmark set A (BenchmarkProbes, diag/8adawv4 b517fd4) shows that the plural of a name word is the weakest query kind on main: A1 (96 queries) MRR 0.821 / top-5 0.92 with no prefix, 0.886 / 0.95 with the query prefix; A2 (a plural in a lexical intent) 0.950 / 0.900.

Cause: ShortTextMatch does not find a text word that is inside a longer query word ("commits" does not find `commit`), and BM25 has no stemming. Then the rare-word rule can put the wrong item first ("commits" is only in the block of gitRebase).

Do (after card 8adawv4):
- Diagnose with explainRetrieval for the A1 rows that miss.
- Candidates: a number match (plural/singular) on the lexical side, or a stemmer with a named source. No list of words made up, no constant with no source.
- Measure with the same gate: the full suite (NoLostHitTests, AgentSearchReproTests, RetrievalScorerReferenceTests, EmbeddingMonotonyTests), and the full table: lexical, paraphrase, multi-step, typo, common word, A, B, C, mixed catalog. Nothing worse than main in any cell.
- Results to Benchmarks/Results/. The coordinator sees the table before a merge.

Source: coordinator, 2026-12-09.