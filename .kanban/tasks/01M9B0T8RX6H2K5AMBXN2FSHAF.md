---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9bc8zstw46dr099ee74mc2s
  text: |-
    ### Finding — main f177c0a (Benchmarks/Results/2026-12-08-paraphrase-signals)
    Paraphrase MRR / first 5, no prefix, 62 items: cosine only 0.950/1.00; bm25+cosine 0.197/0.20; trigram+cosine 0.833/1.00; all three 0.191/0.20. Lexical 1.000 in each set.
    BM25 is the cause, not the rare-word rule (that rule is off without trigram, and bm25+cosine is as low). The long value is the MEAN of the BM25 and cosine values (k/(k+rank), k=60). A paraphrase target has no BM25 rank, so it gets at most 0.5, also at the first cosine place; each item that BM25 finds by any query word ("my", "for") with any cosine rank gets more.
    No ranking change here. Follow-up card for a change of the long value, measured before and after.
  timestamp: 2026-12-08T17:47:27.930742+00:00
position_column: done
position_ordinal: dd80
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