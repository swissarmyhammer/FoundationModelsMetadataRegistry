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
- actor: claude-code
  id: 01m9g1q1qjmm70v035qxyc6nfz
  text: |-
    ### s-find-2: the review findings of s-find (branch cand/43pw642-s-find-2, local only, not merged, not pushed)
    Commits: 59136a3 fix(retrieval): a stem finds a text word only with a shared trigram; 9216fbc measure(benchmarks): s-find-2 against main-after-review.
    1. Word Dice above 1 ("it its" vs "it" = 1.333): the value uses the intersection of the two word sets again (each text word counts one time, 0...1). A valid stem always shares a trigram with a text that has it as a word, so the word Dice needs no stem. Test: ShortTextStemTests.theValueOfTwoQueryWordsOfOneStemIsAtMostOne (+ the copy in MainRuleCopyTests).
    2. A stem finds a text word only when it shares a trigram with the query word (`findingStem`). Not found now: ios→IO, its→it, has→ha, ios→fileIO, flies→fly (parameterized test); pastas→cookBoilPasta still found. wordsWithNoSharedTrigram → wordsWithNoTrigram again (RetrievalScorer as main). Named limit in the doc comment: news→createNew, lens→strLen (error of the S stemmer, Harman), no word list.
    3. SStem is @_spi(Measurement) public (added to PublicNameClashTests); MainRuleCopy calls SStem.stem; the copy sStem and theStemIsTheSStem are deleted. MainRuleCopy parity 367/367 in each round.
    4. README corrected: main already finds the 9 fs items via domain `fileSystem` ("filesystem" contains "files") + musicMakePlaylist; "mix tracks" finds healthTrackSleep on main via "tracksleep". Trigram-alone table named a diagnostic (raw Dice only); moved probe "list files"→fsListDirectory 1→5; per-target losses fsCopyFile 3→4 (no prefix), fsMoveFile 2→3 (query prefix). Checked with a script reimplementation of the rule and the places files.
    5. Measured (PrefixBenchmark and MixedCatalogBenchmark locally): every s-find-2 cell = s-find; 2718/2718 places equal; mixed-catalog.md identical. vs main-after-review: better A1/A2 x3 conditions; worse in NO PrefixBenchmark cell and no rule-of-main cell; worse in the trigram-alone diagnostic cell "two words of the text" (main) 0.79→0.78. Tests: registry 543 pass (incl. EmbeddingMonotonyTests, RetrievalScorerReferenceTests, NoLostHitTests, Agents search repro), Benchmarks 94 pass.
    Results: Benchmarks/Results/2026-12-10-plural-candidates/s-find-2/ and the README column.
  timestamp: 2026-12-10T13:19:06.482847+00:00
- actor: claude-code
  id: 01m9g1q3807h3m6h6j1vt2fph7
  text: |-
    ### implement — changed
    - evidence: cand/43pw642-s-find-2 59136a3 + 9216fbc — ShortTextMatch.swift, SStem.swift, RetrievalScorer.swift, MixedCatalog.swift, ShortTextStemTests, SStemTests, PublicNameClashTests, MainRuleCopyTests, Results/2026-12-10-plural-candidates (README + s-find-2/). Registry 543 pass, Benchmarks 94 pass.
    - next: a person decides on the trigram-alone diagnostic cell; then /review.
  timestamp: 2026-12-10T13:19:08.032925+00:00
- actor: claude-code
  id: 01m9g5cpxtj99zem4b4j903xgk
  text: |-
    ### s-find-3 (branch cand/43pw642-s-find-3, local only): progress
    - Rebased s-find-2 onto origin/main 7bdb30f with no conflict (910cd20 = s-find-2 measure commit after the rebase).
    - d335ac2 docs(retrieval): ShortTextMatch doc names the S-stem limits (news→createNew, lens→strLen found; boxes→box, branches→branch not found); long sentences split; SStem doc: cherries is rule 1, "does" is the exception example; guard source = Lucene org.apache.lucene.analysis.en.EnglishMinimalStemmer (`len < 3`, checked in the Lucene source). Found: Lucene uses rule 1 only when len > 3, so Lucene keeps "ies"; SStem gives "y". Doc states it; code not changed. The second-hand NIST IR 4873 reference is removed from the doc.
    - Tests: rename to theWordDiceValueOfTwoQueryWordsAndOneTextWordIsAtMostOne (both suites); new twoQueryWordsWithOneStemFindATextWordWithAValueOfAtMostOne ("queries querys" vs "query", only the stem finds it), limit tests, monotony test anItemWithAStemFindIsNotBelowAnEqualItemWithNoFind. Mutation check (findingStem → nil): the 4 new stem-path tests fail, 6 issues; the boxes test passes both ways (it is a limit).
    - eede967 refactor(benchmarks): ExplanationTable.facts(of:) / table(_:isTarget:); PrefixBenchmark guard; 3 force unwraps of PrefixBenchmark replaced by Dictionary.value(forKey:in:) that throws MissingKeyError.
    - dc18a94 feat(benchmarks): MixedCatalogBenchmark --places "query=target;..." (registry places, coordinator item A).
    - Registry suite 552 pass, Benchmarks 99 pass (remote, SWIFT_BACKTRACE set).
    - Running: PrefixBenchmark + MixedCatalogBenchmark local on s-find-3; ScaleBenchmark x3 exclusive on m5u1.
  timestamp: 2026-12-10T14:23:22.042576+00:00
- actor: claude-code
  id: 01m9g6r3921fed0smbgqtppa8r
  text: |-
    ### s-find-3: results (branch cand/43pw642-s-find-3 = 39ce29e, local only, not merged, not pushed)
    - FIRST: under the SHIPPED rule (MetadataSearcher, MixedCatalogBenchmark --places), fsListDirectory LEAVES place 1 for "list files": in the round of the layout "one half of the items has a long text" where fsListDirectory has no long text, main 7bdb30f → s-find-3 = 1 → 5 (no embedder) and 2 → 8 (embedder). Each other catalog: 1 → 1. No gate table counts that round (the rule-of-main tables skip a "two words of the text" probe whose target has no long text; the trigram-alone table is a catalog with no long text).
    - fsCopyFile / fsMoveFile for "files" in the mixed catalog: the same place on main and s-find-3 in each of the 6 catalogs. In PrefixBenchmark (both on m3u1): fsCopyFile no prefix 3→4, query prefix 5→4, q+d 4→4; fsMoveFile no prefix 2→2, query prefix 2→3, q+d 2→2.
    - Cell check: s-find-3 = s-find-2 in every cell. PrefixBenchmark (this Mac): prefix-places.txt identical (2718 lines), reports differ only in date and load. mixed-catalog.md (m3u1) byte-identical. No s-find-3/ folder; the diff output is in the README.
    - Tests: registry 552 pass, Benchmarks 99 pass.
    - Commits: d335ac2 (docs + tests), eede967 (ExplanationTable helpers, guard, no force unwrap), dc18a94 (--places), 39ce29e (README).
    - Condition B (ScaleBenchmark): NOT run, by the coordinator's order (after q9mpt0d merges). No timing numbers exist.
    - Worktree and .build removed; branch stays. Note: m3u1 and this Mac give a few different cosine places for the same commit, so each comparison is on one Mac.
  timestamp: 2026-12-10T14:47:03.714926+00:00
- actor: claude-code
  id: 01m9g6r591te2bznbr6nd9kkty
  text: |-
    ### implement — changed
    - evidence: cand/43pw642-s-find-3 d335ac2, eede967, dc18a94, 39ce29e — SStem.swift, ShortTextMatch.swift, ShortTextStemTests.swift, MainRuleCopyTests.swift, ExplanationTable.swift, ExplanationTableTests.swift, ParaphraseExplain/main.swift, PrefixBenchmark/main.swift, MixedCatalog.swift, MixedCatalogPlacesTests.swift, MixedCatalogBenchmark/main.swift, Results/2026-12-10-plural-candidates/README.md. Registry 552 pass, Benchmarks 99 pass.
    - next: a person decides on the fsListDirectory move (shipped rule) and the trigram-alone cell; timing after q9mpt0d; then /review.
  timestamp: 2026-12-10T14:47:05.761538+00:00
- actor: claude-code
  id: 01m9gaskvazcjrst0hg5thxkpg
  text: |-
    ### s-find-4 and the gate (branch cand/43pw642-s-find-4 = dadc1f9, local only, not merged, not pushed)
    Branch layout on main a359ea0: 830f926/5422773/97ce65c (the benchmark commits of s-find-3, no rule) → **9d712bf the gate** (Sources = main; also branch `measure/43pw642-gate`) → the s-find-3 rule commits (12e6e82…3427c25) → **31de994 s-find-4** → dadc1f9 the results.
    - GATE (9d712bf): "The rule of main: the labeled catalog" has a permanent last column "two words of the text, the target has no long text" (MixedCatalog.mainRuleColumn, MixedCatalogColumnTests). These probes are not counted in "wrong orders". Values on m3u1: main 0.79/0.79 (no embedder), 0.53/0.79 (embedder); s-find-3 **0.78**/0.79, 0.53/**0.77**; s-find-4 = main.
    - s-find-4: ShortTextMatch.Find (none/stem/word). The value of a text = (find, Dice). The trigram list puts items whose best text a word finds before items whose best text only the stem finds. There is no weight and no new number. **The key is in the trigram list, before the Dice value, NOT before the fused value.** A key before the fused value would lower an item that the long/cosine list ranks. In the trigram list, every item that main finds keeps its main place, so no value is lower than main. Tests: anItemWithAWordFindIsBeforeAnItemWithOnlyAStemFind (failed on s-find-3 code), theStemKeyDoesNotLowerAnItemThatItsLongTextRanks, aTextThatAWordFindsIsBeforeATextThatOnlyTheStemFinds, and MainRuleCopy aWordFindIsBetterThanAStemFind / aFirstPositionIsBeforeAHigherScore. The reference test and MainRuleCopy have the same key (parity 367/367 in each round). The trigram-alone row "(main)" uses the key.
    - Interpretation: an "exact find" = a find by a rule of main (equal word, contains, one edit). For "list files", the fs items in the mixed catalog have a word find through the domain "filesystem" and a stem find through the id. Their value is now the word-found text (as on main).
    - Measured on m3u1 (main 9d712bf vs s-find-4 31de994): PrefixBenchmark moves only A1/A2, all better (A1 0.826/0.893/0.887 → 0.983×3; A2 0.950/0.900/0.950 → 1.000/0.950/1.000) = the gain of s-find-2/3. Every rule-of-main cell is the same as main. Trigram-alone row: only "items found" grows (MRR 0.79 stays). Single case commits/commit no→yes (that is the stem find). The places under MetadataSearcher of "list files"→fsListDirectory and "files"→fsCopyFile/fsMoveFile are the same as main in all 12 catalog/round/embedder rows (s-find-3 had 1→5 and 2→8).
    - Still worse (same as s-find-3): PrefixBenchmark "files", fsCopyFile no prefix 3→4 and fsMoveFile query prefix 2→3. Cause: in the PrefixBenchmark catalog the id is the only short text, so no item has a word find for "files". All fs items are stem-only, and the Dice value puts fsFindFile first. The A1 cell is better. In all, 65 of the 2718 place lines move: 63 are better, and these 2 are worse.
    - Tests (remote m3u1, SWIFT_BACKTRACE set): registry 569 pass, Benchmarks 104 pass.
    - Results: Benchmarks/Results/2026-12-10-plural-candidates/s-find-4/ (+ main-a359ea0/, s-find-3-gate/), and README sections "The gate" and "s-find-4".
    - ScaleBenchmark NOT run (waits for q9mpt0d). Both worktrees are removed. The branches stay.
  timestamp: 2026-12-10T15:57:47.754034+00:00
- actor: claude-code
  id: 01m9gasp5yt9g3711m68fc1dag
  text: |-
    ### implement — changed
    - evidence: cand/43pw642-s-find-4 9d712bf (gate), 31de994 (s-find-4), dadc1f9 (results) — MixedCatalog.swift, MixedCatalogBenchmark/main.swift, MixedCatalogColumnTests.swift, MainRuleCopyTests.swift, ShortTextMatch.swift, RetrievalScorer.swift, RetrievalExplanation.swift, ShortTextStemTests.swift, RetrievalScorerReferenceTests.swift, Results/2026-12-10-plural-candidates (README + s-find-4/). Registry 569 pass, Benchmarks 104 pass (m3u1).
    - next: a person decides on s-find-4 (the 2 "files" per-target places of PrefixBenchmark) and on merging the gate (measure/43pw642-gate); timing after q9mpt0d; then /review.
  timestamp: 2026-12-10T15:57:50.142266+00:00
- actor: claude-code
  id: 01m9gctc6q7f7hx5bma5sqn4wb
  text: |-
    ### Review of s-find-4: engine findings NOT done, by the coordinator's decision (2026-12-10)
    - The print() calls in MixedCatalogBenchmark/main.swift: these calls are the output of a benchmark command-line tool.
    - MainRuleCopy repeats the ranking of RetrievalScorer: this is on purpose. It is an independent copy, and the parity test (367/367 in each round, MainRuleCopyTests.theCopyHasTheOrderOfTheRegistry) checks it.
    - The magic-number findings: these lines are lines of main, or the Dice formula of a named source.
    Done: 47ab0e5 (a second count, the wrong orders of the gate probes; it is 0 for main a359ea0 and for s-find-4 on m3u1, with and without the embedder), aa0dd94 (literal expected values in ExplanationTableTests; IDF 3.738 computed by hand from the BM25 formula; labels isFirst/score/position in MainRuleCopy.places), b16c8ec (README: intro, candidates table, The answer column, Monotony, Commands, Files, the section on the 2 lines that go down and 3 of the 63 that go up).
  timestamp: 2026-12-10T16:33:09.847385+00:00
- actor: claude-code
  id: 01m9gf4h6ekpkpyfkv472gby8y
  text: |-
    ### Review fixes, rebase onto main 6d46310, timing BLOCKED (exit 73)
    Review fixes (before the rebase; registry 569 pass, Benchmarks 104 pass on b16c8ec): the gate wrong-order count (0 for main a359ea0 and for s-find-4, with and without the embedder, m3u1), literal ExplanationTableTests, labeled tuple in MainRuleCopy.places, and the README items (intro, table, The answer, Monotony, Commands, Files, the 2 down lines + 3 of the 63 up lines).
    Rebase: cand/43pw642-s-find-4 is now ad478bd on origin/main 6d46310. There were 3 conflicts in ShortTextMatch.swift (mayFind/hashes/candidates of q9mpt0d against the stem/Find code). The intermediate s-find commit 6105e2e puts the stems in the query hashes (its stem needs no shared trigram). From 4ec88f9 on, the words alone are exact. Proof: the candidate is the stem, and the stem shares a trigram with its query word, so the hash of that trigram is in both sets. New test a4ccaf9 ShortTextStemTests.theHashesDoNotRuleOutAStemFind (pastas/cookBoilPasta, cherries, commits, news). matchedKeys id via isIDFound/mayFind is checked by PluralQueryTests. Tests on a4ccaf9: registry 589 pass, Benchmarks 104 pass (m3u1, SWIFT_BACKTRACE set).
    Cell check (m3u1): s-find-4 after the rebase = before (2718 place lines, report cells, mixed-catalog.md, places.md are identical). main 6d46310 = main a359ea0 (the same files). s-find-4 vs main 6d46310: only A1/A2 differ, and each one is better. Files: s-find-4/after-rebase/ (8c5513b). A README table maps the old shas to the new ones (ad478bd).
    TIMING NOT RUN: the build run on m5u1 (SAH_REMOTE_HOST=m5u1.local, needed before the exclusive sitting) returned status 73, "m5u1.local is held by an EXCLUSIVE run". By the rule, I stopped. The scripts are ready (scratchpad sfind4-scale-build.sh / sfind4-scale-run.sh: a nested copy of main d714908 in the s-find-4 folder; 3 runs of main, then 3 runs of s-find-4; load recorded before). Option: do the build inside the exclusive sitting (an exclusive run waits for m5u1 and does not return 73).
    Worktrees removed. Branches stay: cand/43pw642-s-find-4 ad478bd, measure/43pw642-gate 9d712bf (on a359ea0; the rebased gate is 330a00d).
  timestamp: 2026-12-10T17:13:39.790998+00:00
- actor: claude-code
  id: 01m9gf4jyez2kytjrpac3rcw0x
  text: |-
    ### implement — stuck
    - evidence: cand/43pw642-s-find-4 ad478bd (review fixes a790b61, 52c123a, b6a1f44; rebase test a4ccaf9; results 8c5513b, ad478bd). Registry 589 pass, Benchmarks 104 pass. Cell check after the rebase: the same. The timing (ScaleBenchmark on m5u1) is not run: the build returned status 73 (m5u1 held by an exclusive run).
    - next: a person decides how to get m5u1 for the timing (for example, the build inside the exclusive sitting); then the timing step; then /review.
  timestamp: 2026-12-10T17:13:41.582804+00:00
- actor: claude-code
  id: 01m9ggz04tpxv8e1dnvwdgxhm4
  text: |-
    ### s-find-4 cost (ScaleBenchmark), commit 74b8c73 on cand/43pw642-s-find-4 (not merged, not pushed)
    One exclusive sitting on m5u1 (the build is inside it, by the coordinator's decision): release builds of main d714908 (Sources = main 6d46310, a nested copy) and of s-find-4 ad478bd. The load just before the first timed run was 4.90/9.30/14.58; after, 2.00/2.51/6.43. Then 3 runs of main and 3 runs of s-find-4, one after the other. All 6 runs pass (limit 300 ms).
    Max / median in ms of the 3 queries of each word count:
    - main runs: 1w 159.5/158.4, 153.3/152.0, 158.7/152.2; 2w 169.0/163.8, 151.2/149.7, 153.2/147.3; 4w 163.9/162.3, 158.5/157.5, 161.1/156.0
    - s-find-4 runs: 1w 159.6/152.0, 157.1/155.8, 162.7/153.9; 2w 154.8/151.1, 154.3/152.8, 159.8/157.7; 4w 163.7/161.1, 160.0/159.5, 167.4/162.9
    The spread of the runs of one branch (noise) is 3.4 to 17.8 ms per row. s-find-4 minus main (mean) is -1.5 to +2.6 ms. → **s-find-4 is not slower than main by more than the noise.** For the max of all 14 queries (habriguJo failed): main 196.5 (spread 1.3), s-find-4 199.7 (spread 10.8). +3.2 is more than main's spread but less than s-find-4's spread, and s-find-4 run 2 (192.7) is below each main run.
    Found: the first exclusive attempt failed in the build in seconds (before any timed run). The nested copy must be in a folder named FoundationModelsMetadataRegistry (the package identity), and I corrected that. A stale folder sah-remote/4551893bad/FoundationModelsMetadataRegistry/sfind4-main-copy/Benchmarks (.build of the failed build) stays on m5u1 because rsync could not delete it.
    Files: Benchmarks/Results/2026-12-10-plural-candidates/s-find-4-cost/ and the README section "s-find-4: the cost". The worktree is removed.
  timestamp: 2026-12-10T17:45:35.642917+00:00
- actor: claude-code
  id: 01m9ggz1qp9at4g021v6vkj1b3
  text: |-
    ### implement — changed
    - evidence: cand/43pw642-s-find-4 74b8c73 (on main 6d46310): review fixes a790b61, 52c123a, b6a1f44; rebase test a4ccaf9; results 8c5513b, ad478bd, 74b8c73. Registry 589 pass, Benchmarks 104 pass (m3u1). The cells after the rebase are the same. The cost is within the noise (m5u1, 3+3 runs).
    - next: a person decides on s-find-4 and on the gate; then /review.
  timestamp: 2026-12-10T17:45:37.270702+00:00
position_column: done
position_ordinal: e880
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