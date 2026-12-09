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