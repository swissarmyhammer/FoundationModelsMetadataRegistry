---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9b0t54775f78vhmxtagac87
  text: |-
    ### commit — changed
    - evidence: main e090360 (the result, Benchmarks/Results/2026-12-07-prefix), b0d1d33 (review fixes; the release build of the benchmarks has no warning).
    - decision: no change for the prefixes. The result gives no reason to add a query prefix or a document prefix.
    - next: the low paraphrase rank (MRR 0.19) goes to a new investigate-only card. It changes no ranking.
  timestamp: 2026-12-08T14:27:07.527599+00:00
position_column: done
position_ordinal: d980
title: Measure the query prefix and the document prefix of the embedder
---
## What

This package calls only `PooledEmbedding.embed(texts:)`, for the items and for the query. A model that wants a prefix for a query or for a document gets none. We do not know what this costs.

Measure it before any change of the code:

- The embedder that the hosts use, on the labeled catalog of `Benchmarks`.
- With no prefix (today), with the query prefix only, and with the two prefixes when the model has a document prefix.
- Take the prefixes from the card of the model, and name the source.

## Acceptance Criteria

- [ ] `Benchmarks` has a benchmark that a person can run again. Its result is in `Benchmarks/Results`, with the embedder, the catalog and the date.
- [ ] The result gives the mean reciprocal rank and the part of the targets in the first 5, for each kind of query.
- [ ] The card has a recommendation: no change, or a design for the prefixes. The design must also say how the embedder identity and the stored vectors depend on the kind of the text.

## Tests

- [ ] The benchmark builds with the `Benchmarks` package.

This is not a part of Search 5 or Search 6.