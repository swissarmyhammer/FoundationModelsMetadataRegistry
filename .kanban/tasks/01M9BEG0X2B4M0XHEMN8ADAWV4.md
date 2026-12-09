---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9bktsny3bfp12enw7gcmhn5
  text: |-
    ### REGRESSION and revert
    f0b4e98 lost hits in Agents' catalog. Cause: rule (B) (BM25 of rare words only): before the first embed, when the rare words of the query are only in a hidden item, each visible item (common-word match) gets no place in any list → 0 hits. Second defect: under (A) a cosine tie (constant embedding) gives distinct places by catalog order, so an item with no word of the query beats the item with the words. main 0dc87ee reverts the rule (back to 7dcd617's), keeps the flaky-reference fix, tools and results, and adds NoLostHitTests (3 cases) and AgentSearchReproTests (Agents' standalone repro). 496 tests pass.
    ### Fix forward (branch, on the coordinator's word only)
    (C) the cosine floor IN PLACE OF (B) (BM25 reads each word again); equal scores share one place; at an equal value the item in more lists first. Conditions: the same table; NoLostHitTests + AgentSearchReproTests green; one run of the search tests of Agents, Rules, Marketplaces, Skills and Kanban against the BRANCH; before/after in plain words (the place of the right item). Also: the old duplication of rareWordIDs and queryTerms (review of 0dc87ee).
    The local branch paraphrase-gap (78abd12) has (A)+(B)+(C) and must be rebuilt without (B).
  timestamp: 2026-12-08T19:59:31.518563+00:00
- actor: claude-code
  id: 01m9bnetgmpef1eth9b3gkz4zh
  text: |-
    ### commit — changed (fix forward merged)
    - evidence: main 38ebfe1 (the rule) + 8757b25 (results: Benchmarks/Results/2026-12-08-fusion-fix). 500 tests pass, with NoLostHitTests and AgentSearchReproTests.
    - Package runs against the branch: Agents 34, Rules 571, Marketplaces 39, Skills 1152, Kanban 34 — none fails.
    - Paraphrase 0.191/0.20 → 0.653/1.00 (each right item in the first 5: 4 at place 1, 5 at 2-3, gitRevert at 5); lexical and multi-step 1.000.
    - Card stays OPEN, LOW: the tie key (a BM25- or trigram-first item before a cosine-first target at an equal value) is a later look.
  timestamp: 2026-12-08T20:27:56.308512+00:00
- actor: claude-code
  id: 01m9e43tjhed02ashpw7tbbja5
  text: |-
    ### Named limit of the measured candidates (step 2)
    - The one multi-step row that drops: "find the old report and move it to the archive folder", query prefix. Cosine alone puts `fsCopyFile` 1 and `fsMoveFile` 2 (prefix-places.txt, column "cosine 2", in main and in each candidate). Main puts `fsMoveFile` first only because the lexical signals (BM25 "move", the trigram text `fsMoveFile`) lift it.
    - 1a, 1a-dice, 1b, 2b and 1b+2a lower the trigram value for each find, so they follow the cosine order here. 2a does not lower it, and it does not fix paraphrase.
    - Limit: a rule that lowers the trigram value for each find (as each measured candidate does) cannot keep both. This is NOT a limit of each fusion rule: a rule that keeps a trigram match of a whole query word ("move" in `fsMoveFile`) and lowers only a one-edit find (cause 1c: "back" → `Pack`, "later" → `Water`) can act on the wrong finds only. It is not measured.
    - Data: Benchmarks/Results/2026-12-09-paraphrase-candidates/*/prefix-places.txt lines 45-46; README.md "The multi-step loss" and the notes at the end.
  timestamp: 2026-12-09T19:22:33.425315+00:00
- actor: claude-code
  id: 01m9e48fvdczmkeg2fn0tcjk9n
  text: |-
    ### review — findings (independent reviewer, read-only)
    diag/8adawv4 (SPI + withRanking refactor): the ranking path is the same as main bit for bit (guard, body, fusion order, sort key, prefix cut, paging). No public leak. Open:
    - [ ] RetrievalExplanation.swift `explanation`: `rareWords` order comes from a `Set` and changes between runs. Fix: sort (or keep query order) in `explanation` only.
    - [ ] RetrievalExplanation.swift `Row.evidence` doc says "each list"; fuse counts cosine twice. Fix the doc.
    cand/8adawv4-1b-2a: math is clean (no divide by zero, no NaN, the reference test matches bit for bit). Open:
    - [ ] NOT MONOTONIC: an embedding can lower an item. Query "deploy": `deploy` (trigram 0, cosine place 40) falls below `deploy-tool` (trigram 1, no embedding). Rank depends on which items are embedded, also while the first embed runs. Must be fixed or accepted with a test before any merge.
    - [ ] `explanation` reads `kinds[0].first` as the trigram list; with 1b and trigram off it shows the cosine place as trigram. Keep the three lists as own fields.
    - [ ] Docs/comments describe the old rule ("measurement only", `Ranking.kinds`).
    - [ ] `fuse` evidence: a fourth pass and two allocations per search; build it in the existing loop.
    - next: report the monotonic finding to the coordinator; 1c measurement adds a monotonic test.
  timestamp: 2026-12-09T19:25:06.285274+00:00
- actor: claude-code
  id: 01m9e5jfpjzd3fqfjbreb02xsw
  text: |-
    ### Decision (coordinator, 2026-12-09): 1c-dice
    Full table (MRR, no prefix | query prefix | both; lexical 1.000 for each rule):
    | Rule | Paraphrase | Multi-step | Monotony exact / one-edit |
    | cosine alone | 0.950|1.000|0.950 | 1.000|0.950|1.000 | – |
    | main | 0.653|0.683|0.658 | 1.000×3 | pass / pass |
    | 1a, 1a-dice | 0.933|1.000|0.950 | 1.000|0.950|1.000 (mixed 0.68/0.68) | – |
    | 1b | 0.933|1.000|0.950 | 1.000|0.950|1.000 | – |
    | 2a | 0.653|0.683|0.658 | 1.000×3 | – |
    | 2b | 0.925|1.000|0.933 | 1.000|0.950|1.000 (fails NoLostHitTests) | – |
    | 1b+2a | 0.933|1.000|0.950 | 1.000|0.950|1.000 | FAIL / FAIL |
    | 1c, 1c+2a | 0.783|0.850|0.800 | 1.000×3 | pass / FAIL |
    | 1c-dice | 0.783|0.850|0.800 | 1.000×3 | pass / pass |
    Mixed catalog 1c-dice: one half 0.86/0.94 (no embedder) 0.80/0.97 (embedder); each item 0.89/0.94, 0.93/1.00; cases 0.92/0.97 (main 0.88/0.92). No cell worse than main.
    - Chosen: 1c-dice (cand/8adawv4-1c-dice e6850f4). Merge after its independent review is fixed, "measurement only" docs corrected, EmbeddingMonotonyTests kept as product tests.
    - 1b+2a: CLOSED — not monotonic; needs a new rule and a new measurement. Not continued now.
    - Named limit of 1c: the remaining wrong items are whole-word finds ("move" → fsMoveFile for the money query, "make", "directory"); gitRevert stays behind (causes 3 and 4).
    - Data: Benchmarks/Results/2026-12-09-paraphrase-candidates/ (diag/8adawv4 0edc48d).
  timestamp: 2026-12-09T19:48:02.386027+00:00
- actor: claude-code
  id: 01m9e6waqj94g3ge5jjp2hwt1b
  text: |-
    ### review — findings on feat/8adawv4-1c-dice 645923d (merge HELD)
    - [ ] Typo regression: the query "deploi" puts `deploy` (Dice 0.75) at place 21, behind cosine-only fillers; on main it is first. The benchmark has no typo query.
    - [ ] Whole-word fact counts any query word in any short text, also "the": the query "back the files" gives `the-pack` the value 1.000.
    - [ ] The claim "an item does not go down when it gets an embedding" is true only for the short kind (QUERY.md, CHANGELOG, RetrievalScorer comment). Narrow it.
    - [ ] No test pins the new rule (EmbeddingMonotonyTests pass on main); add ShortTextMatch.match tests (fileName → false, UI → true) and a back/Pack scenario.
    - [ ] The tie-break doc says catalog order; the code uses evidence first (QUERY.md, the RetrievalScorer header). This is also on main.
    - [ ] The explanation has no whole-word field; the shortText doc with the trigram signal off.
    - [ ] Extra work: Place grows from 16 to 32 bytes; two filter passes; one Set per found text.
    - [ ] Old docs: Ranking "of rankedMatches"; ShortTextMatch "as before".
    - next: proposed candidate 1d to the coordinator: (a) only a rare query word counts as a whole word, (b) a one-edit find of a query word that is not in the lexicon keeps its place value (a typo); a typo set added to the benchmark.
  timestamp: 2026-12-09T20:10:53.554505+00:00
- actor: claude-code
  id: 01m9e9z15amtcdnfv9p6z15vr7
  text: |-
    ### Benchmark gaps (independent review, question "which kinds of query does this benchmark not hold?")
    Measured now (permanent, b517fd4): typo set, common-word probes, A plurals, B shared metadata value, C partial last word (also with no long text). Main's numbers: Benchmarks/Results/2026-12-09-typo-and-common-word/main/. Weakest on main: A1 plurals 0.821/0.92 (no prefix).
    NOT measured yet (from the review, read only):
    - [ ] exact id / camelCase or joined id typed as one word (3+ parts not found)
    - [ ] one-word queries on the real scorer
    - [ ] plain words with filter terms (ranks among candidates)
    - [ ] no embedder / some items embedded (signals bm25,trigram)
    - [ ] long queries (past the embedder limit)
    - [ ] words of fewer than 3 letters, Unix aliases (ls, rm)
    - [ ] another language, non-ASCII
    - [ ] ranking words in OR or after a minus
    Rules found: (R1) rareWordIDs is nil when one query word is not in the lexicon; (R2) document frequency counts long texts only, so a short-text-only word is always rare.
  timestamp: 2026-12-09T21:04:47.786003+00:00
- actor: claude-code
  id: 01m9eax7mpt35f9eyngwwtqwpv
  text: |-
    ### Candidate 1d, measured (diag/8adawv4 b517fd4 + 40b8ddf; cand/8adawv4-1d 507aa6b)
    - New permanent sets in PrefixBenchmark (BenchmarkProbes): typo set, common-word probes (`a` by the rare-word line, `in` from the review), A1/A2 plurals, B1-B3 domain value, C partial last word (also with no long text). Typo and common word are also in MixedCatalogBenchmark.
    - 1d: a find keeps its place value when a RARE query word is a whole word, or when a query word that is not in the lexicon finds the text (each find: one edit or a longer word). N = 0 (no long text): no word is rare. 540 tests pass; the gate suites pass.
    - Result: 1d is WORSE than main in A1 (3 cells) and in set C with no long text (7 rows, each condition). Paraphrase = main (0.653|0.683|0.658): the full 1c-dice gain is lost, because "back", "later" and "take" are NOT in the lexicon of the benchmark catalog, so (b) calls them typos. The mixed catalog: 1d is equal to main; cases 0.92|0.97.
    - 1c-dice: worse than main in A1 (4 cells) and in the mixed typo column; it fails the "deploi" and "back the files" tests.
    - Data: Benchmarks/Results/2026-12-09-typo-and-common-word/README.md.
    - next: a person decides. Rule (b) can not tell a typo from a real word that the catalog does not have.
  timestamp: 2026-12-09T21:21:17.462556+00:00
- actor: claude-code
  id: 01m9eayz4kdwhjg5ymsax6099g
  text: |-
    ### Diagnosis and end: main stays (1d has a cost and no gain)
    - 1c-dice: paraphrase 0.783|0.850|0.800 but "deploi" fails (typo regression), A1 plurals worse, mixed typo column worse. WITHDRAWN.
    - 1d: paraphrase = main (no gain); A1 worse (0.817/0.91); C partial with no long text worse (0.625-0.929). Rejected.
    - Named limit: with the data the scorer has, a one-edit find of a real word that the catalog does not have ("back" → `Pack`) and a typo ("deploi" → `deploy`) look the same. The paraphrase gain needs the first lowered; typo safety needs the second kept. A lexicon test cannot tell them apart.
    - Kept: the permanent query sets (typo, common word, A, B, C) and main's numbers (diag/8adawv4 b517fd4, 40b8ddf), explainRetrieval SPI, EmbeddingMonotonyTests (pass on main). Plan: merge these measurement parts only, after an independent review of the benchmark code.
    - Next card: 43pw642 (plurals).
  timestamp: 2026-12-09T21:22:14.291470+00:00
position_column: doing
position_ordinal: '80'
title: 'The paraphrase rank: from 0.74 to near cosine alone (0.95)'
---
## What
After main f0b4e98 the paraphrase MRR / first 5 is 0.738/0.90 (each signal, no prefix); cosine alone is 0.950/1.00 (Benchmarks/Results/2026-12-08-long-value). Close the gap without a loss of the lexical rank (1.000) or of the mixed catalog.

## First example
"my acoustic sounds sour, fix it so the notes ring true": target musicTuneGuitar is at place 8 (cosine place 1); before it are musicSetMetronome, musicChordChart, musicMixTracks, musicReadSheet, gitStash. The cause is NOT checked.

## Steps
1. FIRST: log the BM25 terms (and the trigram short text, and the rare-word key) of each item before the target, for each paraphrase target out of place 1. Write what makes each one first.
2. Then candidates, by that cause only.

## Gate (the coordinator, 2026-12-08)
No merge without a table of the same form as 2026-12-08-long-value (prefix benchmark each condition; mixed catalog; lexical, paraphrase, multi-step), and not by the 15-minute rule. #search-consistency