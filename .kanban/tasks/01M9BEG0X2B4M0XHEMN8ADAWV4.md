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
position_column: todo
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