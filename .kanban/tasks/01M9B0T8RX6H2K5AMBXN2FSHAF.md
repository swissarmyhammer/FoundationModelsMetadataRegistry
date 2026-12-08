---
assignees:
- claude-code
position_column: todo
position_ordinal: '8580'
title: 'Investigate: the low rank of a paraphrase query (MRR 0.19)'
---
## What
Investigate only. Find why a paraphrase query (no word of the query in the item) ranks low: MRR 0.19 in the prefix benchmark (Benchmarks/Results/2026-12-07-prefix, main e090360). The prefix had no effect, so the cause is elsewhere.

## Questions
- Does the embedding find the item, and the fusion puts it low (the rule "each rare word first")?
- Or does the embedding itself rank it low?
- Which part of the text (block, body) does the embedding read for these items?

## Done when
A written finding on this card, with the measured numbers. No ranking change on this card; a change, if any, is a new card.