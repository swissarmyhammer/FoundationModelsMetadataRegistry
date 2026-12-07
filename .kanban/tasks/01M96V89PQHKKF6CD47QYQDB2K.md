---
assignees:
- claude-code
position_column: doing
position_ordinal: '8280'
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