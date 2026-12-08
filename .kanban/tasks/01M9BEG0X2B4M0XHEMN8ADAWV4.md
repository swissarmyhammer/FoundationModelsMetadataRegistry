---
assignees:
- claude-code
position_column: todo
position_ordinal: 8a80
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