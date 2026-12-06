---
position_column: todo
position_ordinal: '8480'
title: 'Search 5: a long item text is cut for the embedder by the registry, from the real limit'
---
## Context

Decision of the user (2026-12-06): search is general and is in this package. The session search cuts a long text into pieces of 2,000 characters in its own package (`FoundationModelsACP`, `SessionSearchChunker.maximumChunkLength = 2_000`). The number has no source: decision D207 (a) of TestudoApp says only 'A chunk has at most 2,000 characters', with no reason, and the commit dd3a981 of FoundationModelsACP gives none. It is not derived from the embedder (the `embedding` slot is embeddinggemma-300m, D189). The user called it a made-up value. A noun package must not cut text for the embedder; that is a general job of the search.

## What

- First report the facts, with file and line: what this package does today with an item text that is longer than the input limit of the embedder (does it cut it, does the embedder cut it silently, is the end of the text not searched?), and what the real input limit of the embedder is, in tokens, and where the code can read it (the embedder, the profile, or a constant with a source).
- Then: an item stays one item for the caller, whatever its length. When its embedded text is longer than the limit of the embedder, the index makes parts inside itself, sized from the real token limit of the embedder that is in use, cut at a paragraph, a line or a sentence end. Each part gets a vector. A match of a part is a match of the item; the item is given one time, with the snippet of the best part.
- The keyword signals read the whole text of the item; they need no cut.
- No constant for a size without a source. If a number is necessary, the code names its source in a comment and a test holds it.
- Embedding reuse: a change of a text embeds again only the parts that changed.

## Design first

Send the coordinator (session `swissarmyhammer-92`) the facts of the first point and the design of the parts, before code. This task and 'Search 3' touch the same code; say how they fit together.

## Tests

- An item with a text of three times the limit: a query that matches only its last third finds the item, one time.
- A short item has one part and the same result as before.
- With a fake embedder that has a small limit, the part sizes follow that limit.

## Effect on other packages

FoundationModelsACP removes `maximumChunkLength` from its chunker in its task 'Session search: one search item for each message': a message is one item, and this package cuts it for the embedder. #search-consistency