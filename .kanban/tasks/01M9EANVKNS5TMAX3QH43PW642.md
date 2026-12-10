---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9fxqrdx4jgz58k43mmj6cqq
  text: |-
    ### Step 2: plural candidates measured (diag/43pw642 f568258, local only)
    Source of each rule: the S stemmer of Harman, JASIS 42(1) 7-15, 1991 (`SStem`, 043e761, a test for each rule and exception).
    | | s-find (0ecc4cc) | s-lexical (4116c47) | s-both (660de88) |
    |---|---|---|---|
    | Prefix: better | A1 0.826/0.893/0.887 → 0.983×3 (recall 1.00); A2 N, Q, QD | A1 → 0.970/0.977/0.970 | A1 → 1.000×3; A2 as s-find |
    | Prefix: worse | none | B3 1.000 → 0.992 ×3 ("gardening plants": plant/plants one term) | the same B3 |
    | Mixed, rule of main | same | all words 1.00→0.99, wrong orders +1 (each item long text, embedder) | the same |
    | Mixed, trigram-alone table | "two words of the text" (main) MRR 0.79→0.78 | same | 0.79→0.78 |
    | Registry suite | pass (542) | FAIL ShortAndLongTextTests.anItemWithNoLongTextIsNotBehindItemsInMoreLists | the same FAIL |
    | "commits" → gitCommit first / "pastas" → cookBoilPasta by id | fail / pass | pass / fail | pass / pass (main: fail / fail) |
    - Answer: no candidate is better in some cells and worse in NONE, so main stays. s-find is worse only in the trigram-alone diagnostic table of the mixed catalog; a person decides if that table is part of the gate.
    - Found, not examined: ScaleBenchmark (main code) spends >8 min in the first search, in MetadataSearcher.Ranked.cursors(after:of:) (MetadataSearcher+Query.swift:402); 2026-12-07 was 170.7 ms.
    - Data: Benchmarks/Results/2026-12-10-plural-candidates/README.md.
  timestamp: 2026-12-10T12:09:35.421080+00:00
position_column: doing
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