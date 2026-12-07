# Plan: FoundationModelsMetadataRegistry — hybrid metadata search for FM sessions

A Swift package providing **one generic ability: search over a catalog of metadata** —
Swift values rendered to text blocks (YAML, JSDoc, plain prose) — on behalf of a
Foundation Models session, without the catalog ever entering that session's context.
It is the extraction of a pattern that already exists twice and is about to exist twice
more: the Skills plan's `SkillSearchAgent`, the Multitool's shipped `Librarian`, and the
coming needs of [`../FoundationModelsAgents`](../FoundationModelsAgents/plan.md) and MCP
tool/resource catalogs. Retrieval rides the rank-fusion engine ported in
[`CodeContextKit`](../CodeContextKit/plan.md) (BM25 + trigram + cosine → RRF); selection
rides a **dynamic Router session** (the librarian pattern, lifted from
[`../FoundationModelsMultitool`](../FoundationModelsMultitool/plan.md)). Models and
embedders come from [`../FoundationModelsRouter`](../FoundationModelsRouter/plan.md).
**Primary target: macOS 27+, on-device.**

> **Status: implemented.** The library (M1–M4), the gated Router integration
> suite (M7), and the full `Examples/` suite (M8) are shipped in this repo;
> §14 tracks per-milestone status. M5 (Multitool migration) and M6 (Skills
> adoption) are pending and land in their own repos. Where the implementation
> refined the original design, the sections below describe what shipped and
> mark the superseded idea inline.
>
> **Update 2026-08-30 — decision #14.** The `FoundationModelsRouter` dependency
> and the gated integration suite (M7) are removed; the package depends on
> `FoundationModelsRanker` alone. The library (M1–M4) and the `Examples/` suite
> (M8) still ship, now GPU-free throughout. The summary above and every section
> below that describes a Router-backed path — the Router dependency itself,
> `RoutedSession`/`RoutedEmbedder`, `RoutedEmbedderAdapter`/`RoutedAgentSession`,
> `Grammar`/`idEnumGrammar`, `LiveRouterSupport`, the `IntegrationTests/`
> package — is history, and says so where it stands.
>
> **Update 2026-08-30 — decision #15.** The nested `IntegrationTests/` package
> is back, and M7 with it in a narrower shape. It is a SwiftPM package of its
> own that the root manifest never names, holding five tests in four suites,
> and it drives Apple Intelligence through `LanguageModelSession` — no Router,
> no MLX, no tiny `mlx-community` model, and one path dependency on this
> package. `ci.yml` passes the shared `swift-ci.yaml` an
> `integration-package-path` input again. Everything decision #14 says about
> the Router removal still holds; the one line of it that no longer does is
> "the repository has no integration suite", and decision #15 says what stands
> there instead. Since 2026-09-30 (decision #16), one suite of the package,
> `PooledEmbedderRealModelTests`, loads the MLX embedding model
> `mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ` through a `PooledEmbedder`, so
> "no MLX, no tiny `mlx-community` model" above is history.
>
> **Update 2026-09-26 — decision #16.** The package now has two dependencies:
> `FoundationModelsRanker` and the core `FoundationModelsExtras` product, which
> holds the process-wide model pool. "Depends on `FoundationModelsRanker`
> alone" above is history. The rule of decision #14 that no MLX product and no
> Hugging Face product belongs in this graph stays true.

---

## 1. Guiding principles

- **Extract, don't invent.** The Multitool `Librarian` (shipped: cached-root +
  fork-per-call prefix reuse, capacity fallback, guided output, `AgentSession` seam) is
  the selection tier; CodeContextKit's `RRF`/`BM25`/`Trigram`/`TextEmbedding` (shipped:
  three ranked signals fused by rank) is the retrieval tier. This package is those two
  proven halves composed behind one generic surface.
- **The rendered block IS the search context.** A domain conforms its metadata to
  `SearchableMetadata` (`id` + `renderBlock()`); the package indexes, retrieves, and
  seeds sessions with those blocks and **never interprets their contents**. YAML for
  skills, TS+JSDoc for tools, frontmatter summaries for agents — all the same to us.
  *(Extended 2026-12-06 — decision #18.)* The block stays opaque text. The metadata
  that an item gives beside it is the structure that the package reads (§4).
- **Verbatim by construction, not by prompt.** The selection model returns **ids only**;
  the searcher maps ids back to catalog entries and returns the catalog's own blocks.
  No model ever re-types a block it selected. (Upgrades Multitool's prompt-enforced
  "pick, don't paraphrase" to a structural guarantee.)
- **Rank fusion before language models.** Cheap ranked signals (BM25, trigram, cosine)
  retrieve; the LLM only ever *selects among already-retrieved candidates*. On big
  catalogs the LLM never sees more than a page of candidates; on small ones it can hold
  the whole catalog as a cached prefix.
- **Hot reload is load-bearing, not a nicety.** Skills hot-reload from a file watcher;
  **MCP catalogs churn at runtime** (`listChanged` notifications for tools, resources,
  and prompts). `update(items:)` is a first-class operation with defined costs, not an
  afterthought.
- **In-memory index, no database.** Catalogs are metadata, not documents: skills and
  agents are 10¹–10², a fused tool surface is 10² — **we are not expecting 10⁴+
  items**. The entire `MetadataIndex` (tokenized fields, trigram sets, embeddings)
  lives in memory, rebuilt from the caller's items on `update(items:)`; nothing is
  persisted — no SQLite, no vector store. Retrieval is still a first-class product
  (not just an over-budget fallback) because it is free: no session, no tokens.
- **Graceful degradation.** No embedder → keyword-only retrieval (BM25 + trigram). No
  LLM → retrieval-only results. A signal absent for an item contributes nothing to its
  fused score (never zero-filled). Every degradation is reported, never silent.
- **Seams for testability.** `AgentSession` (session) and `TextEmbedding` (vectors) are
  narrow protocols; production conformers wrap Router (`RoutedSession`,
  `RoutedEmbedder`); unit tests run scripted fakes with zero GPU.
  *(Superseded 2026-08-30 — decision #14: both seams are unchanged and still the whole
  contract, but this package ships no production conformer for either — a caller brings
  its own. The scripted fakes and the zero-GPU unit tier are unchanged.)*

## 2. Prior art in-tree — what each contributes

| Where | Status | Contributes |
|---|---|---|
| Multitool `Librarian` + `AgentSession` | **shipped** | selection tier: cached root session seeded with the full surface, `fork()` per call for KV-prefix reuse, capacity budget (chars ≈ tokens×4), guided `@Generable` output, diagnostics-callback pattern (`onPrefilterCut`), session seam + `RoutedAgentSession` |
| CodeContextKit `Search/` + `Embedding/` | **shipped** | retrieval tier: `BM25` (field-weighted), `Trigram` Dice, cosine, `RRF.fuse`/`normalize` (k=60, 0-based ranks, absent-signal graceful), `Hit`/`Signals` explainability, `TextEmbedding` seam + `RoutedEmbedderAdapter` |
| Skills `SkillSearchAgent` (plan §7) | planned | the reload requirement (registry re-injection), visibility pre-filtering as the caller's job, `search skill` as the consuming op |
| Agents plan | opted out (small catalogs, descriptions baked into `AgentsTool`) | a future opt-in consumer when agent catalogs outgrow the baked-in surface — this plan must not contradict theirs |
| FoundationModelsMCP | planned | the churn case: tool catalogs hot-load (`listChanged`) — hundreds of entries appearing mid-session |

*(Superseded in part, 2026-08-30 — decision #14: the two production conformers this
table credits to the prior art — `RoutedAgentSession` on the session seam and
`RoutedEmbedderAdapter` on the embedding seam — are deleted upstream and ship nowhere
in this package. Everything else each row lists is still what that prior art
contributed.)*

Multitool's `lexicallyFilter` (substring keep/drop) is the one piece deliberately **not**
lifted — it is superseded by real ranked retrieval (§5).

## 3. Architecture

```
┌ MetadataSearcher<Item> (actor) ────────────────────────────────────────────┐
│   search(query, limit) → SearchPage<Item>      update(items:) — hot reload │
│   mode: .retrieval | .selection | .auto (budget decides)                   │
├ Selection tier (LLM — the "dynamic session") ──────────────────────────────┤
│   under budget: cached root seeded with ALL blocks, fork() per call        │
│   over budget:  retrieval top-M candidates → one-off session               │
│   output: ids only, xgrammar-constrained to the candidate id enum          │
├ Retrieval tier (ranked signals → rank fusion) ─────────────────────────────┤
│   BM25 (id ×5, block ×1) · char-trigram Dice · cosine (TextEmbedding)      │
│   → RRF.fuse (k = 60) → normalize [0,1] → [Hit(id, score, signals)]        │
├ Catalog ───────────────────────────────────────────────────────────────────┤
│   SearchableMetadata: id + renderBlock()   (domain renders; we never parse)│
│   MetadataIndex: entries, tokenized fields, trigram sets, embeddings       │
└────────────────────────────────────────────────────────────────────────────┘
     Session substrate:  AgentSession seam → RoutedSession   (Router)
     Vector substrate:   TextEmbedding seam → RoutedEmbedder (Router .embedding)
```

*(Superseded 2026-08-30 — decision #14: the two substrate lines are history. Both
seams stand exactly as drawn, but no `RoutedSession` or `RoutedEmbedder` conformer
ships here — the caller supplies each one. Everything inside the box is current.)*

## 4. The catalog contract

```swift
public protocol SearchableMetadata: Sendable {
  var id: String { get }              // stable, unique within one catalog
  func renderBlock() -> String        // the text that IS this item's search surface
  var searchMetadata: SearchMetadata { get }  // the keys and values that a query can name
}

public struct Match<Item: SearchableMetadata>: Sendable {
  public let id: String
  public let block: String            // VERBATIM from the catalog, never model output
  public let score: Double            // fused, [0,1]
  public let signals: Signals?        // bm25/trigram/cosine — nil only when no signal ranked the item
  public let item: Item
}
```

*(Superseded as shipped: `score`/`signals` are no longer a fixed `1.0`/`nil` for
selection results. FoundationModelsRanker's `SelectionTier` ranks the whole
catalog per call — under budget as well as over — so every selected id carries
the same real fused `score`/per-signal `signals` the retrieval tier would
compute for it, plan.md §3a of `FoundationModelsRanker`'s own plan.)*

*(Changed — Search 7: `Match` is internal, and `score` and `signals` are `rankScore` and
`rankSignals` for the tiers and the tests of this package. A public search result is a
`SearchHit` in a `SearchPage`, and has no score.)*

- **`id` is the join key** across every tier: BM25 field, trigram target, selection-enum
  member, verbatim-lookup key. Domains already have one (skill directory name, tool
  `path`, agent `name`, MCP tool name / resource URI).
- *(Superseded 2026-12-06 — decision #18.)* **Two-field indexing, mirroring CodeContextKit**: the `id` is indexed as its own field
  at weight ×5 (the `symbol_path` treatment), the block at ×1 — so `"deploy"` finds the
  `deploy` skill lexically even when its description never says the word.
- Optional `renderSummaryBlock()` (default = `renderBlock()`) lets a domain seed the
  *selection prefix* with something shorter than what retrieval indexes — relevant for
  MCP resources whose full description is large.

### The metadata of an item *(2026-12-06 — decision #18)*

The rule was: the package never interprets an item. The new rule has two parts. The
**block stays opaque text**: the package tokenizes it, embeds it and gives it back, and
never parses it. The **metadata is the structure that the package reads**, the same for
each noun. A domain gives it; the package does not get it from the block.

- `searchMetadata` is a `SearchMetadata`: a map from a key to one or more plain values
  (text, number, true or false, date). A domain gives the YAML metadata of its item as
  it is, and the facts that it has as data, for example a layer or a folder.
- `SearchMetadata` has the one rule for the YAML shapes. A key has no letter case. A
  list gives one value for each element. A map gives the keys `outer.inner`. A null
  gives no key.
- The keys `name`, `description`, `tags`, `created` and `updated` have one meaning for
  each noun. A domain maps its own names to them.
- `references` are the cross references: the other items that this item refers to. Each
  one has the noun, the id and the moniker of the other item, and an optional role. The
  role `parent` is the item that this item is a part of, for example the session of a
  message. The id of the item itself is general metadata, and the index has it.
- [`QUERY.md`](QUERY.md) is the one definition of the query syntax that reads this
  metadata.
- The default is no metadata. Such an item is searched through its texts, as before.
- The metadata changes no rendered text. A change of only the metadata is a content
  change (§8): the entry is replaced, and it keeps its vector.
- The requirement has the name `searchMetadata`, not `metadata`, because a domain type
  can have a property `metadata` of its own type (Skills has one).

## 5. Retrieval tier — signals & rank fusion *(from CodeContextKit)*

> *(Superseded in part, 2026-08-30 — decision #14. The three signals, the RRF rule,
> the absent-signal rule and the [0,1] normalization are all current.
> `RoutedEmbedderAdapter` is not, and this section names it three times: as the
> cosine seam's production wiring, in the "port, don't depend" file list, and in the
> re-export list of the shipped-refinement note below. It is deleted upstream, so the
> cosine seam has no production conformer in this package — a caller supplies its own
> `TextEmbedding` — and what the re-export keeps visible to consumers unchanged is
> `RRF`/`BM25`/`Trigram`/`Tokenizer`/`Hit`/`Signals`/`TextEmbedding` alone.)*

> *(Superseded in part, 2026-12-06 — decision #18. The fields of the signals, the sum of
> the reciprocal ranks and the weights below are not current. Trigram reads each short
> text. BM25 and the embedding read the long text. The items with each rare word of the
> query are first, and then the rule "best kind" fuses the signals.)*

Three independent signals per query, each producing a **ranking**, fused by rank —
never by raw score (the scales are incomparable: BM25 unbounded, Dice aggregate can
exceed 1, cosine in [-1,1]):

1. **BM25** over tokenized text, two weighted fields (`id` ×5, block ×1).
2. **Character-trigram Dice** — typo and partial-identifier tolerance
   (`"kuberntes deploy"` still finds `deploy-k8s`).
3. **Cosine** between the query embedding and block embeddings, via the `TextEmbedding`
   seam (production: Router's `.embedding` slot through `RoutedEmbedderAdapter`).

**The pooled embedder** *(added 2026-09-27 — decision #16; changed 2026-09-30)*.
FoundationModelsRanker makes the `PooledEmbedder` of `FoundationModelsExtras` a
`TextEmbedding`, so a searcher takes it as its `embedder:` directly. The registry has
no adapter type of its own: the `PooledTextEmbedding` adapter and the
`init(items:mode:weights:embeddingModel:footprintBytes:loader:pool:selection:
onDiagnostic:)` initializer are deleted. `PooledEmbedder(ref:pool:)` loads nothing.
Its first embed acquires the model from its `ModelPool` (the default is
`ModelPool.shared`, which loads with the Extras `MLXModelLoader`), and it keeps that
hold while it exists. Each embed call goes through the one work queue of the model,
so two searchers whose embedders name one model in one pool share one loaded model,
and their embed calls reach the model one at a time. The registry adds no queue of
its own. **The first loader of a key wins:** the pool gives the container that the
first loader made to each later caller, and `PooledEmbedder` uses that container only
through the Extras `PooledEmbedding` protocol.

**Fusion is Reciprocal Rank Fusion**, ported intact:

```
score(item) = Σ_signal  weight_signal / (K + rank_signal(item))      K = 60, ranks 0-based
```

- An item **absent from a signal contributes nothing** for that signal — an un-embedded
  item still ranks by BM25 + trigram; a catalog with no embedder degrades to
  keyword-only with a diagnostic, exactly CodeContextKit's graceful-degradation rule.
- Fused scores normalize to [0,1] (divide by the best-possible: rank 0 in every
  weighted signal); each `Hit` carries its raw per-signal `Signals` for explainability
  and threshold-tuning.
- Per-signal `weights` are configuration (default 1.0 each), so a domain can, e.g.,
  damp trigram for prose-heavy resource catalogs.

**Port, don't depend.** `RRF.swift`, `BM25.swift`, `Trigram.swift`, `Tokenizer.swift`,
`Hit.swift`, `TextEmbedding.swift`, `RoutedEmbedderAdapter.swift` are small,
self-contained files (themselves ports of the Rust `swissarmyhammer-search` crate);
CodeContextKit's remaining mass (tree-sitter, LSP, chunking) is dead weight here. Copy
them with attribution. *(Superseded as shipped: the third copy appeared and the escape
hatch was exercised — the ported files were replaced by a dependency on the shared
[`FoundationModelsRanker`](../FoundationModelsRanker) package (the "SwiftRankFusion"
micro-package under its real name), re-exported via
`FoundationModelsRankerReexport.swift` so `RRF`/`BM25`/`Trigram`/`Tokenizer`/`Hit`/
`Signals`/`TextEmbedding`/`RoutedEmbedderAdapter` remain visible to this package's
consumers unchanged. Ranker also ships the selection tier: the selection-tier
migration is complete — this package's local `Selection`/`SelectionTier`/
`SelectionConfig`/`AgentSession` copies are deleted, `MetadataIndex` conforms to
Ranker's `SelectionCatalog`, and §6's tier resolves through the same re-export.
The retrieval tier is migrated too: `MetadataIndex` stores one Ranker
`RankedDocument` per item (the per-document BM25/trigram precompute) and
`MetadataSearcher` delegates this section's per-signal scoring, RRF fusion, and
normalization to Ranker's `HybridRanker` (`topMatches` for `search`, `fullOrdering`
for the over-budget candidate ranking); only cosine scoring against the stored
embeddings (`CosineScoring.cosineSimilarity`) and the `.embeddingUnavailable`/
zero-weight gating stay local, with `Weights` now a typealias of Ranker's
`SignalWeights`. *(Changed 2026-11-19: the index keeps compact columns, and
`RetrievalScorer` computes what `HybridRanker.topMatches` computes from them; see
"Scale" below.)*)*

**Scale.** *(Changed 2026-11-19 — D207 of TestudoApp: the session search has a
catalog of about 100,000 items.)* The first design expected catalogs of 10¹–10³
items and kept one Ranker `RankedDocument` per item. At 10⁵ items of up to 2,000
characters, three `Set<String>` and one `[String: Double]` per item take some GB,
and `HybridRanker` builds a `BM25Corpus` over each document at each search. The
`MetadataIndex` API was the seam, and the change is behind it:

- **Compact columns.** Each entry keeps its terms and its character trigrams as
  sorted `UInt32` ids of two interned vocabularies (`Lexicon`), in one array per
  entry (`DocumentFeatures`): the same data as its `RankedDocument`, made with the
  same `Tokenizer` and the same canonical trigram rule. The document frequencies and
  the total length are counters that each add and each removal keep current.
- **A contiguous matrix.** The vectors go into a row-major `[Float]` matrix in blocks
  of 1,024 rows (`EmbeddingMatrix`), with the squared magnitude of each row. A copy of
  the index that changes one vector copies one block, not the matrix.
- **Slots.** Each entry lives in a slot; a removed entry frees its slot for a later
  entry. A change of some items changes only their slots.
- **An exact scorer.** *(The comparison with `HybridRanker` is superseded by decision
  #18: `RetrievalScorerReferenceTests` compares the scorer with a direct form of its rule.)*
  `RetrievalScorer` scans the entries on all cores and computes
  the same three signals, the same RRF arithmetic and normalization, and the same
  order (ties by catalog position) as `HybridRanker.topMatches`. The cosine of a row
  uses the sequential `Float` arithmetic of `CosineScoring.cosineSimilarity`, not a
  vDSP product, so each cosine score is the same bit for bit. The ranking does not
  change: `RetrievalScorerParityTests` compares the scorer with `HybridRanker` over
  random catalogs, queries and vectors. The one difference is the order in which a
  BM25 sum adds the query terms (`BM25Corpus` adds them in the order of a `Set`,
  which changes from process to process), so a BM25 score can differ in its last
  bits.
- **No snapshot across a suspension.** A search embeds the query first, then ranks
  the live index with no suspension, and an embed batch keeps the digests of its
  entries, not a copy of the index. Thus no copy of a large index is alive while the
  searcher changes it.

Measured at 100,000 items of 500 to 2,000 characters with vectors of 768 dimensions
(`Benchmarks/Results/2026-11-19-scale/`): a `.retrieval` search with a limit of the
catalog size takes at most 85 ms, an update of 20 items 11 ms, a start
from the stored catalog 1.1 s, and the searcher uses about 1,650 MiB.
*(2026-12-06: `Benchmarks/Results/2026-12-06-scale/`, also with the load of the machine.)*
*(2026-12-07: `Benchmarks/Results/2026-12-07-scale/`, at a load of 26 to 31 on 30 cores:
a search takes at most 171 ms (median 88 ms), an update of 20 items 6 ms, a start 0.94 s,
and the searcher uses about 1,450 MiB after a start. Each limit is met with a large margin,
and a load can only make a time longer. The cost of `canSeeTarget` is 0 to 15 % in one run
under load, not a firm number.)* There
is still no vector store and no ANN: the scan is exact. Embedding is the *slow*
path — it happens at `update()` time, incrementally (§8), never at query time (only
the query itself is embedded per search).

## 6. Selection tier — the dynamic session *(from Multitool's Librarian)*

> *(Superseded in part, 2026-08-30 — decision #14. The tier's mechanics are current:
> cached root plus fork per call, the capacity budget, the over-budget top-M cut,
> ids-only grammar-enforced output, verbatim lookup, and the one diagnostics channel.
> Every Router-named detail below is history — `idEnumGrammar(ids:)` is now
> `idEnumSchema(ids:) throws -> String`, `SelectionConfig.model` takes the assembled
> prefix alone with no `Grammar` parameter, and `RoutedAgentSession` and
> `LiveRouterSupport` are gone, so the caller's own factory does the wiring. Grammar
> ownership still sits with the tier.)*

The LLM's job is **selection among candidates, never retrieval**: given an intent and a
set of rendered blocks, return the fewest items that suffice, in call order when order
matters (the librarian's selection guidance, kept verbatim as the default preamble;
domains can override it).

Mechanics, lifted from the shipped `Librarian` and generalized:

- **Under budget** (assembled prefix ≤ `capacityCharacterLimit`, default 32,000 chars ≈
  the 8K-token default context at ~4 chars/token): a **cached root session** is seeded
  once with preamble + every block; each `search()` **forks a child** and asks it — the
  prefix's KV cache is prefilled once and inherited per call (`AgentSession.fork()`,
  Router `KVCache.copy()` underneath). Reload is the only thing that invalidates it.
- **Over budget**: the retrieval tier ranks the catalog and the top-M candidates
  (default 24) seed a **one-off session** — no stable prefix exists, so nothing is
  cached. This *replaces* Multitool's `lexicallyFilter` keep/drop with real ranked
  retrieval; the cut is still reported, as `.retrievalCut(considered:kept:)` on the
  unified diagnostics channel (below).
- **Ids only, grammar-enforced.** The guided output type is
  `@Generable struct Selection { var ids: [String] }`;
  `SelectionTier.idEnumGrammar(ids:)` derives the xgrammar JSON Schema constraining
  `ids` to an **enum of the candidate ids** (per-element `enum` + `uniqueItems`, plus —
  *as shipped* — a `maxItems` cap of the candidate count: the xgrammar pipeline
  enforces `minItems`/`maxItems` but silently ignores `uniqueItems`, so without the
  cap the compiled grammar permits an unbounded array of repeated enum members —
  observed as a ~6,150-token runaway on an off-topic intent).
  Router's xgrammar enforcement is real (unlike Apple's built-in enum path, per Skills
  decision #22), so the selector is structurally incapable of inventing an id.
  *As shipped (post-migration)*, the **tier owns the grammar**: Ranker's
  `SelectionTier` derives `idEnumGrammar(ids:)` itself — over the whole catalog under
  budget, over this round's top-M candidates over budget — and hands it to the session
  factory per call: `SelectionConfig.model` is `(instructions, grammar) -> any
  AgentSession`, and the production factory just wires it through
  (`RoutedAgentSession(session: llm.makeGuidedSession(grammar: grammar,
  instructions:))` — the `LiveRouterSupport.buildSelectionConfig` pattern). Over
  budget the grammar is therefore scoped per call to exactly the candidate ids, with
  the verbatim-lookup filter as the defensive backstop.
- **Verbatim lookup.** Returned ids map back through the catalog to produce `Match`es
  carrying the catalog's own blocks. Unknown ids from the model are impossible by
  grammar; a defensive `allowedIds` filter + `.unknownSelectedId` diagnostic backstops
  it anyway.
- **One diagnostics channel.** Instead of per-event closures (`onPrefilterCut`-style),
  everything reports through `onDiagnostic: (MetadataDiagnostic) -> Void` — cases
  `.duplicateId`, `.embeddingUnavailable`, `.unknownSelectedId`,
  `.retrievalCut(considered:kept:)`, `.embedCatchUp(pending:total:)` — defaulting to a
  swift-log sink (`MetadataDiagnostic.log`).
- The session comes through the **`AgentSession` seam** (`respond(to:)` + `fork()` +
  default `respond(to:generating:)` decoding via `GeneratedContent(json:)`), with
  `RoutedAgentSession` wrapping a session vended by
  `RoutedLLM.makeGuidedSession(_:instructions:)` in production — lifted from Multitool
  and now shipped here, for Multitool to import back (M5).

## 6a. Decision tier — the probability ranker *(added 2026-11-14 — decision #17; changed 2026-11-14: the model scores the whole catalog)*

The decision tier ranks the relevance of catalog items with a
FoundationModelsDecision `DecisionModel`. `SearchMode.decision` selects it. The
model scores the WHOLE catalog, not only the retrieval candidates, so it can
find an item that the retrieval tier does not find. The tier takes the index
snapshot before its first suspension, and then has two steps:

1. **Retrieval.** The retrieval tier (§5) ranks the same snapshot, with the
   catalog size as its limit (BM25, trigram and cosine, fused by RRF). The
   decision tier uses this result only to attach the `Signals` of each match
   and to order equal scores.
2. **Decision.** One `DecisionSession` on the model, whose state is
   `.text(intent)`, answers one yes-or-no `Question` for each catalog item, in
   catalog order. The session gets the questions in batches of at most
   `batchSize`. All batches go to the one session, so a local model reads the
   intent one time and uses it again for each question. The score of each item
   is its probability of "yes", P(yes). The tier removes each item whose P(yes)
   is below `minimumProbability`, sorts the remaining items by P(yes), and
   returns at most `limit` of them. For equal P(yes), the retrieval order comes
   first, and then the catalog order of the items that the retrieval tier does
   not rank. Thus an intent that no item satisfies gives an empty result.

An empty catalog or `limit <= 0` gives an empty result, and the tier asks the
model nothing. Each `Match` keeps the retrieval `Signals` of its item. An item
that the retrieval tier does not rank gets the `Signals` value that the
retrieval tier uses for "no signal": `0.0` for each signal. The `score` of each
`Match` is its P(yes). A `.decision` search on a searcher that has no decision
tier throws `DecisionTierUnavailable`. It does not use a different tier in its
place.

**`DecisionConfig`.** The caller gives the tier to
`MetadataSearcher.init(..., decision:)`. The initializer is:

```swift
public init(
  model: any DecisionModel,
  batchSize: Int = defaultBatchSize,                      // 64
  minimumProbability: Double = defaultMinimumProbability, // 0.5
  question: @escaping @Sendable (String, String) -> Question = DecisionConfig.relevanceQuestion,
)
```

- `model` gives P(yes) for each catalog item.
- `batchSize` is the largest count of questions in one
  `DecisionSession.decide` call. A catalog larger than `batchSize` goes to the
  session in more than one call. A value below 1 becomes 1. The earlier
  `candidateCount` property is gone, with no alias: the model scores the whole
  catalog.
- `minimumProbability` is the lowest P(yes) that a match must have. A value
  outside `0...1` becomes the nearest end of that range.
- `question` makes the yes-or-no question for one catalog item from its id and
  its block. The default, `DecisionConfig.relevanceQuestion(id:block:)`, asks "Does
  this catalog entry do what the request asks?" Its criteria say that "yes"
  means the entry does the requested task, and that "no" means the entry is
  unrelated, or only shares words with the request.

**The `.auto` order.** `.auto` selects the decision tier when the searcher has
a `DecisionConfig`, else the selection tier (§6) when it has a
`SelectionConfig`, else the retrieval tier.

**Telemetry.** The decision tier uses the vocabulary of `RegistryTelemetry`:

- The search span holds `search.mode` `decision` for a `.decision` searcher,
  and `search.tier` `decision` when the decision tier answered.
- `search.rankers` holds the retrieval signals, then `decision`.
- The retrieval step keeps its own rank span, with `rank.ranker` `hybrid`.
  The calls to the model run in one more rank span, with `rank.ranker`
  `decision` and the catalog size as `rank.candidate_count`. The questions of
  all batches go in that one span.
- The `rank.duration` timer records one value with the `ranker` dimension
  `decision` for each search that asks the model, also when the model throws.
- The `search.duration` timer records the `tier` dimension `decision`. A
  `.decision` search on a searcher that has no decision tier records the
  `tier` dimension `none`.
- No span, log record or metric holds the intent, a block or a question.

**Why the library links only the core `FoundationModelsDecision` product.**
That product holds `DecisionModel`, `DecisionSession` and `Question`, and it
has no package dependencies. `DecisionConfig` takes `any DecisionModel`, as
`SelectionConfig` takes `any LanguageModel`, so the library does not need a
model runtime. The `FoundationModelsDecisionPooled` product holds
`PooledDecisionModel`, and it compiles MLX and llama.cpp. A caller that wants a
pooled decision model links that product in its own package and gives the model
to `DecisionConfig`. Thus a caller that uses only the retrieval tier does not
compile a model runtime.

## 7. Modes

*(Extended 2026-11-14 — decision #17: `SearchMode` has a fourth case,
`.decision`, and `.auto` selects the decision tier first. §6a describes the
tier and the `.auto` order. The code block below shows the three cases of the
first design.)*

```swift
public enum SearchMode: Sendable {
  case retrieval          // signals + RRF only; no session, no tokens — cheap & fast
  case selection          // LLM selects; retrieval used only when over budget
  case auto               // default: selection when a model is configured, else retrieval
}
```

- **`.retrieval`** is the whole story for many callers: an MCP resource picker, a UI
  typeahead, Skills' "Spotlight RAG for large catalogs" idea — all are this mode. It
  answers in milliseconds with `signals` attached.
- **`.selection`** is the librarian/search-agent behavior: intent-level matching
  ("the warmest city on my trip" → `tripCities` + `weather`) that lexical/semantic
  ranking alone can't do, because it requires reasoning about *task decomposition*.
- Retrieval ordering is passed to the selection prompt as candidate order (best first)
  — the model sees the ranking but decides membership.

## 8. Hot reload — `update(items:)`

Driven by the caller: `SkillsRegistry` reload publication, MCP `listChanged`
notifications, a Multitool rebuild. Semantics:

1. Re-render blocks; rebuild tokenized/trigram indexes (fast, synchronous).
2. **Re-embed incrementally**: only items whose rendered block changed (keyed by
   `(id, block-hash)`) are re-embedded; embedding runs async and retrieval serves
   keyword-only for not-yet-embedded items in the interim (absent-signal rule, §5).
3. Drop the cached root session; the next under-budget `search()` rebuilds it (one
   prefix re-prefill — the accepted reload cost, stated in Skills §7 already).
4. Rebuild the id-enum grammar with the new id set — `idEnumGrammar(ids:)` is a pure
   function of the ids, and (post-migration, §6) the rebuilt selection tier derives it
   itself and hands it to the session factory per call, so callers refresh nothing
   alongside `update(items:)`. *(Superseded 2026-08-30 — decision #14: the pure
   function is now `idEnumSchema(ids:) throws -> String`; the ownership and the
   callers-refresh-nothing guarantee are unchanged.)*
5. Surface the interim gap: `.embedCatchUp(pending:total:)` diagnostics report how many
   items are still serving keyword-only while embedding catches up.
6. *(2026-12-06, replaces the one of 2026-09-10)* **No search waits for the embed of the
   catalog.** An initializer with an embedder is synchronous and embeds nothing. The first
   search starts the embed and answers at once. Until the first vectors are there, the
   keyword signals rank, and each such search reports `.embeddingUnavailable`. No tier
   needs the vectors. A caller that needs them calls `waitForEmbeddings()`, which also
   starts the embed of a new searcher. When the catalog has some vectors, a search embeds
   its query on the same model, and can wait for the embed chunk in flight.
7. *(2026-09-27)* Coalesce bursts. The embed of `update(items:)` runs in one
   single-flight loop for each searcher. When an embed is in flight, a new call assigns
   its keyword index at once, marks that a newer catalog is pending, and starts no embed
   of its own. When the embed in flight ends, the loop reads the pending ids of the
   current index and embeds them one more time. A burst of N calls thus causes at most
   two embed calls: the one in flight and one for the newest catalog. The catalogs
   between them are never embedded. The hash check of the merge still discards a stale
   vector. Each real embed call reports `.embedCatchUp` one time; a call that joins the
   loop reports nothing of its own. This works with any `TextEmbedding`, and it removes
   the queue of stale calls that an embedder which runs one call at a time (the pooled
   embedder, decision #16) would otherwise build.
   **Decision (2026-12-06, replaces the one of 2026-09-27):** an update returns when the
   new catalog is searchable with the keyword signals. Each search that starts after that
   has the new state. This is a promise of the API. The embed continues in the
   background. `waitForEmbeddings()` returns when the embed of the newest catalog is
   done. The embed of a searcher that nobody uses stops after the chunk in flight. An
   embed that fails leaves its items pending, and the loop does not repeat on a failure;
   the next `update(items:)` retries them.

8. *(2026-11-19 — D207)* **An update of some items.** `update(upserting:removing:)`
   adds, replaces and removes items by id. A replaced item keeps its place in the
   catalog order; a new item goes to the end; an id in both lists is an upsert. Only
   the items in the call are rendered and tokenized: the cost follows the count of
   items in the call, not the size of the catalog. It has the same hash guard, the
   same reuse of vectors by the digest of the embedded text, the same reload embed
   loop and the same selection-tier rule as `update(items:)`. `update(items:)` stays,
   and it also keeps each entry whose digests did not change, with its vector.
9. *(2026-11-19 — D207)* **Embed chunks.** A catch-up embeds the pending entries in
   chunks of 256, and merges each chunk into the live index when it arrives, so a
   search during a long catch-up already ranks the embedded part with cosine. Each
   embedder call reports `.embedCatchUp` one time, with the count that still waits.
   A burst of updates still causes at most two embed calls for a catalog that fits
   in one chunk.
10. *(2026-11-19 — D207)* **Saves.** A searcher with persistence (decision #10) saves
    after each change and each embed chunk, on a background queue.
11. *(2026-12-06)* **The index is the cache.** The live searchers with the same content
    hold one `LiveCatalog`: the tokens, and for each `EmbeddingIdentity` the embed that
    runs or the complete vectors. The match is exact: the same ids in the same order, and
    the same digests of each item. One searcher embeds and the others wait. When it fails,
    goes away or changes its content, the next one embeds. The process has only weak
    references, so there is no capacity. Each searcher keeps its own items, and an update
    of one searcher does not change another one. An embedder with no identity shares no
    vectors.

`update` is cheap to call redundantly (hash-guarded), so callers may forward every
upstream change notification without coalescing — the searcher coalesces a burst
itself (item 7). MCP's churn rate is the design target:
a server connecting mid-session dumps hundreds of tools/resources into the catalog and
they must be searchable immediately (keyword tiers) and semantically shortly after
(embed catch-up), with a progress/diagnostic surface for the gap.

## 9. Consumers & migration

- **FoundationModelsSkills** — `SkillSearchAgent` becomes
  `MetadataSearcher<SkillMetadata>` (blocks: YAML-ish id/description/params; visibility
  filtering stays the caller's job — pass the model-visible subset). The `search skill`
  op delegates to it; registry reload forwards to `update(items:)`. *(The plan side is
  done: Skills decision #26 records the delegation and its #17 accepts the Router
  dependency package-wide; the code lands with Skills M4 / our M6.)*
- **FoundationModelsMultitool** — `Librarian` becomes a thin wrapper over
  `MetadataSearcher<APISurface.Entry>` (blocks: the existing `Entry.block`); `FoundAPIs`
  becomes formatting in `FindAPITool` over verbatim `Match.block`s; `AgentSession` +
  `RoutedAgentSession` have **moved here (shipped, §6)** for Multitool to re-import.
  Behavior deltas Multitool gains: ids-only selection, id-enum grammar, RRF instead of
  `lexicallyFilter`. *(Superseded 2026-08-30 — decision #14: only the `AgentSession`
  seam waits here, by way of `FoundationModelsRanker`'s re-export;
  `RoutedAgentSession` is deleted upstream, so the migration re-imports the seam and
  brings its own conformer. The behavior deltas are unchanged.)*
- **FoundationModelsMCP** — tool catalogs and **resource catalogs** as
  `SearchableMetadata` (id = tool name / resource URI; block = rendered
  name+description+schema/mime summary). Hot-loads on `listChanged`; churn, not
  scale, is the demand it puts on us (§8). Likely first `.retrieval`-mode consumer.
- **FoundationModelsAgents** — no change now (its plan deliberately bakes descriptions
  into `AgentsTool`; catalogs are small). When a deployment's agent catalog outgrows
  that, `MetadataSearcher<AgentListing>` is the opt-in, and their plan's "no separate
  search agent" decision gets revisited *there*, not preempted here.

## 10. Dependencies & packaging

> *(Superseded in part, 2026-08-30 — decision #14. The `FoundationModelsRouter`
> bullet below no longer holds: that dependency is gone, and with it
> `RoutedEmbedderAdapter` from the list of what `FoundationModelsRanker`
> supplies, and with it `RoutedAgentSession` from the naming note's list of what
> this package ships — only the `AgentSession` half of that pair still exists. The
> macOS 27 floor is unchanged but now stands on FoundationModelsRanker's own, which
> is identical. The rest of this section is current.)*
>
> *(Extended 2026-08-30 — decision #15. This section describes one package, and the
> repository now holds two: `IntegrationTests/` is a SwiftPM package of its own,
> declaring the same macOS 27 floor and a single path dependency on this one. The
> root manifest never names it, so it is no part of the library's own graph and a
> bare `swift test` cannot see it. Nothing above changes — the library is still one
> target on `FoundationModelsRanker` alone, and the "gated integration suite" the
> Router bullet names is still gone; what stands in that directory now drives Apple
> Intelligence.)*
>
> *(Changed in part, 2026-09-26 — decision #16. The library target is no longer
> "on `FoundationModelsRanker` alone", as the two notes above say. It depends on
> two packages: `FoundationModelsRanker` and `FoundationModelsExtras`, of which
> it uses the core `FoundationModelsExtras` product only. The
> `FoundationModelsExtras` bullet below is new. `FoundationModelsExtras`
> declares the same macOS 27 floor. The rule "no MLX product and no Hugging Face
> product" stays true.)*

- **Single SwiftPM library target `FoundationModelsMetadataRegistry`**, macOS 27+ (the
  Router floor; same platform commitment as Multitool/Agents, no fallback paths), plus
  the `Examples/` executable targets (§13) — demos only, never a dependency of the
  library.
- **Depends on `FoundationModelsRouter`** for `RoutedLLM`/`RoutedSession` (selection),
  `RoutedEmbedder` (cosine), and `Grammar` (xgrammar id enums). The *core* — catalog,
  signals, RRF, both seams — compiles and unit-tests with no Router at runtime (fakes
  conform to the seams); Router is exercised only by production conformers and the
  gated integration suite.
- **Depends on `FoundationModelsRanker`** *(shipped refinement — supersedes §5's
  "port, don't depend"; decision #9)* for the retrieval primitives (`BM25`, `Trigram`,
  `Tokenizer`, `RRF`, `Hit`/`Signals`) and the embedding seam (`TextEmbedding`,
  `RoutedEmbedderAdapter`), re-exported so the public surface is unchanged.
- **Depends on `FoundationModelsExtras`** *(2026-09-26 — decision #16)* for the
  process-wide model pool (`ModelPool`, `ModelRef`, `PooledEmbedder`,
  `GenerationQueue`). The library target uses the core `FoundationModelsExtras`
  product only, never `Operations`, `OperationsCLI` or `Marketplace`. The
  build also compiles what the core target needs: Stencil, Yams, ULID.swift and
  swift-distributed-tracing. SwiftPM also resolves the other dependencies of the
  Extras manifest (swift-argument-parser, swift-syntax, swift-libgit2), but the
  build does not compile them. `PackageManifestTests` pins the two packages and
  the one Extras product.
- **No dependency on** Skills, Multitool, Agents, MCP, or CodeContextKit (consumers
  depend on us; the CodeContextKit-derived search files now arrive via
  `FoundationModelsRanker`, §5).
- **Naming note:** in the sibling plans "Registry" means a *file-backed source of
  truth* (`SkillsRegistry`, `AgentRegistry`). This package holds a **derived index over
  someone else's registry** — hence the central types are `MetadataSearcher` /
  `MetadataIndex`, and only the package keeps the user-chosen `MetadataRegistry` name.
  Second collision to know about: our shipped `AgentSession` / `RoutedAgentSession`
  (the selection-session seam, §6) are **unrelated to FoundationModelsAgents'** sub-agent
  vocabulary (`AgentRun`, `AgentsTool`) — and that package reaches us transitively via
  Skills. The Agents plan avoids the `AgentSession` name for its own types (its §10), so
  the overlap stays a documentation footnote rather than an API ambiguity.

## 11. Resolved decisions

1. **Extraction, two tiers** — selection = Multitool's `Librarian` skeleton
   (cached-root + fork-per-call, capacity budget, diagnostics callbacks); retrieval =
   CodeContextKit's signal + RRF stack. Both lifted, composed, generalized.
2. **Catalog contract → `SearchableMetadata`** (`id` + `renderBlock()`, optional
   `renderSummaryBlock()`); the package never interprets block contents; two-field
   indexing (id ×5, block ×1).
3. **Fusion → RRF**, k = 60, 0-based ranks, absent-signal-contributes-nothing,
   [0,1] normalization, `Hit`/`Signals` explainability — ported unchanged.
4. **Selection output → ids only**, xgrammar-constrained to the candidate id enum;
   blocks returned verbatim from the catalog by lookup. Supersedes the
   reproduce-the-block shape of Multitool's `FoundAPIs` (which becomes formatting).
5. **Over-budget path → retrieval top-M + one-off session**, replacing lexical
   keep/drop filtering; cuts reported as `.retrievalCut(considered:kept:)` diagnostics.
6. **Modes → `.retrieval` / `.selection` / `.auto`**; retrieval is a first-class
   product, not a fallback (free to call: no session, no tokens).
7. **Hot reload → `update(items:)`**: hash-guarded, incremental re-embedding, async
   embed catch-up with keyword-only interim service, root-session + grammar rebuild.
   Required by Skills (file watch) *and* MCP (`listChanged`).
8. **Seams → `AgentSession` + `TextEmbedding`**, production conformers wrap Router;
   both lifted from the shipped implementations (Multitool, CodeContextKit).
   *(Superseded 2026-08-30 — decision #14: the two seams stand; the production
   conformers that wrapped Router are deleted, and a caller supplies its own.)*
9. **Port, don't depend** for the CodeContextKit search files; extract a shared
   micro-package only if a third copy appears. *(Superseded as shipped: the third copy
   appeared — the ports are replaced by the shared `FoundationModelsRanker`
   dependency, re-exported to keep the public surface unchanged; §5.)*
10. **In-memory index, no DB** — the whole index (tokenized fields, trigram sets,
    embeddings) is rebuilt in memory from the caller's items; nothing is persisted.
    Expected scale is 10¹–10³ items, where brute-force scoring is exact and
    sufficient; the `MetadataIndex` API is the seam to swap in CodeContextKit's
    shipped contiguous-matrix/vDSP design if a catalog ever demands it.
    *(Changed 2026-11-19 — D207 of TestudoApp, the session search: about 100,000
    items.)* The index stays in memory and the search stays an exact scan, but the
    index keeps compact columns and a contiguous matrix (§5 "Scale"), and a searcher
    can **persist** its catalog and its vectors in a folder:
    `CatalogPersistence(folder:embeddingModelID:)`, given to
    `MetadataSearcher.init(persistence:...) async` or to
    `SharedCatalogEmbedding.init(persistence:embedder:onDiagnostic:) async`, with
    `Item: Codable`. Without the option, nothing is persisted, as before.
    - **Start.** The searcher reads the stored items, their keyword statistics and
      their vectors, with no embed and no call to the caller. An entry stored with no
      vector is embedded in the background by the reload embed loop.
    - **Files.** `catalog.snapshot` holds the whole catalog at one generation (the
      vocabularies, then each entry: id, item as JSON, block, metadata, digests,
      features, vector) and ends with its SHA-256. `catalog.journal` holds the changes after it:
      records of removed ids, added or changed entries (with no features: the load
      makes them again), and new vectors, each with its length and its SHA-256. A save
      appends one record; it writes a new snapshot when the catalog order changed in
      another way than appends and removals, when the journal holds more than 4,096
      added or changed entries, or when the journal is larger than the snapshot.
      *(Changed 2026-12-07: `Benchmarks/Results/2026-12-07-journal/`. At 100,000 items a
      start with a journal of 1,000 entries took 4.55 s, and with 4,096 entries 10.0 s,
      against the start limit of 5 s; the old limits, 4,096 entries and 64 MiB, had no
      source. The size of the journal does not make a start long, so its cut is a
      relation to the size of the catalog, with no fixed number.)*
      *(Changed 2026-12-07: `Benchmarks/Results/2026-12-07-journal-replay/`. A replay
      copied the whole index for each record. It now changes the index in place, after
      each check of the record: approximately 8 ms for each record of 20 entries at
      100,000 items. A start with 4,096 entries takes 2.24 s and with 16,000 entries
      7.41 s, so the limit is 4,096 entries again, now with this measurement as its
      source. Measure it again when the size of a record or the replay changes.)*
    - **Crash rule.** A snapshot is written to a temporary file and renamed, so a crash
      leaves the old snapshot or the new one. A journal record that is short or whose
      digest is wrong ends the journal: the load keeps the records before it, cuts the
      file there, and appends after the cut. A journal of another generation is left
      from a crash during a new snapshot, and the load ignores it.
    - **Dropped catalog.** A stored catalog of another format version, of another
      `embeddingModelID`, or that is damaged, is dropped with
      `.storedCatalogDropped(reason:)`: its files are removed, the searcher starts
      empty, and the next update of the caller builds it again. A vector is kept only
      for the digest of the text that it was embedded from, as for the reuse of §8.
    - **Saves.** Each save runs on a background queue, off the path of the caller, and
      writes only what differs from the stored catalog. Saves that wait are joined
      into one. `waitForSaves()` returns when each save so far is written. A failed
      write reports `.catalogSaveFailed`, and the next save writes a new snapshot.
      Searchers that share one `SharedCatalogEmbedding` save to its one folder; when
      they get the same updates, each change is written one time.
11. **Agents stays opted out** — their baked-in-descriptions decision is respected;
    this package is their future option, not a requirement.
12. *(shipped refinement, updated by the selection-tier migration)*
    **`SelectionConfig.model` is a session factory** —
    `@Sendable (String, Grammar) -> any AgentSession`, called with the assembled
    prefix as instructions and the id-enum grammar the tier derived for that call
    (the whole catalog under budget, the round's top-M candidates over budget). The
    library never constructs Router sessions itself; the caller's factory decides the
    model and the wiring (production: `RoutedAgentSession` over
    `makeGuidedSession(grammar: grammar, instructions:)`), while grammar ownership
    now lives with the tier — the party that owns the id set's lifecycle across
    over-budget cuts and `update(items:)` rebuilds.
    *(Superseded in part, 2026-08-30 — decision #14: the factory is now
    `@Sendable (String) -> any AgentSession`, with no `Grammar` parameter, and the
    production conformer named here is deleted. Grammar ownership is unchanged.)*
13. *(shipped refinement)* **One diagnostics channel, not per-event closures** —
    `onDiagnostic: (MetadataDiagnostic) -> Void` with a typed case per event
    (`.duplicateId`, `.embeddingUnavailable`, `.unknownSelectedId`, `.retrievalCut`,
    `.embedCatchUp`), defaulting to a swift-log sink. New diagnostics add a case,
    not a parameter.
14. *(2026-08-30 — supersedes §10's `FoundationModelsRouter` bullet, §1's
    `RoutedSession`/`RoutedEmbedder` seam note, and every "Router-backed" reading of
    the summary above and of §2, §3, §5, §6, §8, §9, §12, §13, decision #8,
    decision #12 and §14's M2, M5, M7 and M8 — each of which carries its own dated
    marker)* **The Router dependency is removed.** This package now
    declares exactly one dependency, `FoundationModelsRanker`, and names Router
    nowhere. Ranker itself declares `dependencies: []`, so that single entry is the
    whole resolved graph, and a clean build takes seconds instead of compiling a
    model runtime.
    *(Superseded in part, 2026-09-26 — decision #16: the package now declares two
    dependencies, `FoundationModelsRanker` and `FoundationModelsExtras`, so the
    one Ranker entry is no longer the whole resolved graph. The rule "no MLX
    product and no Hugging Face product" stays true.)*

    What went with it:

    - **The production conformers.** `RoutedEmbedderAdapter` (the `TextEmbedding`
      seam's) and `RoutedAgentSession` (the `AgentSession` seam's) are deleted
      upstream. Both seams remain, unchanged and still the whole contract — a caller
      supplies its own conformer, as a caller always could. The library never
      constructed a session itself, so nothing in the retrieval or selection tier
      changed shape to lose them.
    - **The live-model examples.** No `LiveRouterSupport` target, and no MLX or
      Hugging Face product anywhere. All five demos are GPU-free: they rank through
      `ExamplesSupport`'s `DeterministicEmbedder` and select through its scripted
      `DemoAgentSession`. That embedder hashes text rather than modelling meaning, so
      `SemanticSearch` now shows how the cosine signal is *wired in*, not how well it
      ranks — read it for the plumbing, not for retrieval quality.
    - **The gated integration suite (M7).** The nested `IntegrationTests/` package is
      gone with the models it drove, so the repository has no integration suite at
      all and `ci.yml` calls the shared `swift-ci.yaml` with no inputs. A bare
      `swift test` at the root is now the whole suite.
      *(Superseded 2026-08-30 — decision #15: the package is back, driving Apple
      Intelligence rather than the models this bullet retired, and `ci.yml` passes
      `integration-package-path: IntegrationTests` again. A bare `swift test` at
      the root is once more the unit tier alone, not the whole suite.)*

    Two API changes came with Ranker's Router-free release, and the signatures in
    §6, §12 and decision #12 predate them: `SelectionConfig` takes a one-argument
    `@Sendable (String) -> any AgentSession` and stores a `sessionSource:
    SelectionSessionSource` (`.factory` / `.session`) — no `Grammar` parameter,
    because `Grammar` was a Router type; and grammar construction is now
    `idEnumSchema(ids:) throws -> String` in place of `idEnumGrammar(ids:) ->
    Grammar`. Ownership is unchanged: the tier still derives the id set per call, and
    the caller's factory still decides the model and the wiring.

    Why: nothing left in the repository resolved a real model. The Router pin, and
    the MLX/Hugging Face graph it dragged behind it, cost every build and every CI run
    for a capability no code exercised. Consumers that do want a real model wire their
    own conformer to the two seams, which is the shape §1 always asked for.
15. *(2026-08-30 — supersedes decision #14's "the gated integration suite (M7)"
    bullet, §14's M7, §15's closing note and §10's one-package reading — each of
    which carries its own dated marker)* **The nested `IntegrationTests/` package
    is reinstated, on Apple Intelligence.** It is a SwiftPM package of its own at
    `IntegrationTests/`, declaring the same macOS 27 floor and one dependency —
    a path dependency on this package. The root manifest never names it, so a
    bare `swift test` runs the unit tier alone and
    `swift test --package-path IntegrationTests` runs this one. `ci.yml` passes
    `integration-package-path: IntegrationTests` to the shared `swift-ci.yaml`,
    whose unit job then builds the nested package on every run and whose
    integration job runs it; `CIWorkflowTests` pins that input from this side. No
    environment variable selects anything — the package boundary carries the
    split, which is the org test contract in swissarmyhammer/workflows' README.

    **Two real-model tests, not eight.** The package holds five tests in four
    suites: `ColdSelectionRealModelTests` and `HotReloadRealModelTests` drive the
    model, and `ModelAvailabilityTests` and `IntegrationCatalogTests` hold up the
    availability gate and the fixture catalog. The exclusions are as deliberate
    as the inclusions:

    - **Ranker's own four real-model tests are not duplicated.** They already
      cover the `LanguageModelSession` seam, guided generation, and Ranker's
      zero-config `Searcher`. A copy here would measure the same code twice.
    - **The over-budget path is excluded.** Its mechanics stand at 97% line
      coverage through fakes, and the model-behaviour half of it is Ranker's to
      measure. Every scenario here therefore stays on the under-budget
      cached-root path.
    - **Real embeddings are excluded.** FoundationModels exposes no embedding API
      at all, so every scenario runs keyword-only and every selection search
      reports `.embeddingUnavailable` — 55 of 55 measured runs.
    - **What is left is the seam only this repository can cover:**
      `MetadataSearcher` and `MetadataIndex`'s `SelectionCatalog` conformance
      feeding Ranker's `assemblePrefix`, under this package's own
      `.librarianDefault` preamble; plus `update(items:)`, which Ranker's own
      facade has no equivalent for.

    **The measurement behind the intents.** `.librarianDefault` was measured over
    125 cold runs and did **not** reproduce the cold-empty behaviour Ranker
    measured against its own neutral `.selectionDefault`. Every intent the suite
    drives is taken verbatim from that measurement rather than invented, the
    off-topic control returned empty on 5 of 5 cold runs, and `.unknownSelectedId`
    fired in none of the 125. The suite is therefore a guard rather than a
    reproduction, and it keeps the fresh-searcher-per-query shape that is what
    makes it able to catch that defect if it ever appears here.

    Why: decision #14 was right that nothing in this repository resolved a real
    model *through Router*, and it is still right that no Router, no MLX and no
    Hugging Face package belongs in this graph — `PackageManifestTests` still
    pins that. FoundationModels ships a real model with the platform this package
    already commits to, so the seam can be measured against one at no cost to the
    dependency graph.
16. *(2026-09-26 — supersedes decision #14's "exactly one dependency,
    `FoundationModelsRanker`" and "that single entry is the whole resolved
    graph", the summary's "depends on `FoundationModelsRanker` alone", and §10's
    one-dependency reading in the decision #14 and decision #15 notes — each of
    which carries its own dated marker)* **The registry now gets
    `FoundationModelsExtras`.** The manifest declares two packages,
    `FoundationModelsRanker` and `FoundationModelsExtras`, and the library
    target uses the core `FoundationModelsExtras` product only, through
    `.product(name: "FoundationModelsExtras", package: "FoundationModelsExtras")`
    and `import FoundationModelsExtras`. It never uses the `Operations`,
    `OperationsCLI` or `Marketplace` products. There is no separate `ModelPool`
    product or package: the pool, the work queue and the embedder handle are in
    the core `FoundationModelsExtras` product. This change adds no new target,
    product or package in any repository.

    **The accepted cost.** The registry build also compiles what the core
    `FoundationModelsExtras` target needs: Stencil, Yams, ULID.swift and
    swift-distributed-tracing (Extras uses it for tool hosting), each with its
    own dependencies. SwiftPM also resolves the other package dependencies of the
    Extras manifest (swift-argument-parser, swift-syntax, swift-libgit2), but the
    registry build does not compile them. The user accepted this cost on
    2026-09-26. `PackageManifestTests` pins the two packages, and pins
    `FoundationModelsExtras` as the only product of the `FoundationModelsExtras`
    package that the manifest names.

    **What stays true.** The rule of decision #14 that no MLX product and no
    Hugging Face product belongs in this graph stays true, and
    `PackageManifestTests` still pins it. The core `FoundationModelsExtras`
    target has no MLX. The MLX loader stays in the router or in the application.

    Why: `FoundationModelsExtras` owns one process-wide model pool (user decision,
    2026-09-26). In one process, each model loads one time only, and all users
    share it, with a work queue for each model. The router and the registry both
    use the pool, so the registry cannot load a second copy of a model that the
    router already holds.
17. *(2026-11-14 — extends decision #6 and §7: `SearchMode` gets a fourth case)*
    **The registry gets a decision tier.** `SearchMode.decision` ranks the
    whole catalog by the P(yes) that a FoundationModelsDecision
    `DecisionModel` gives for one yes-or-no question about each catalog item,
    in batches of at most `DecisionConfig.batchSize` questions. A
    `DecisionConfig` configures the tier, and `.auto` selects it before the
    selection tier. §6a describes the tier. The manifest declares a third
    family package, `FoundationModelsDecision`, and the library target uses its
    core product only.

    **The decision tier and the selection tier stay together for a short
    time.** The `Benchmarks/` package compares the retrieval, selection and
    decision tiers on a labeled fixture. When the benchmark result is
    available, the tier that loses is deleted. ARCHITECTURE.md says that the
    package keeps no backward compatibility, so the deletion keeps no
    deprecated alias and no shim for the tier that loses.

    Why: the selection tier asks a model to write the ids of the matches. The
    decision tier asks a model one yes-or-no question for each candidate and
    reads the probability of "yes". That probability gives a score for each
    item, and a threshold removes the items that do not satisfy the intent.
    The benchmark tells which tier ranks the catalog better.

    *(2026-11-14)* After the first benchmark run, the user chose the
    whole-catalog scope: the decision model scores each catalog item, not only
    the first 20 retrieval candidates, because retrieval recall@5 on
    paraphrase intents was 0.20. `DecisionConfig.batchSize` (default 64)
    replaces `candidateCount`, which is gone with no alias.

    **The first benchmark run (2026-11-14).** The run measured all six
    configurations on an Apple M5 Max with macOS 27.2, at commit `65dc2a0`,
    with 3 repeats of each intent. The table gives hit@1 and MRR for each
    kind of intent, the off-topic empty rate, and the p50 and p95 latency of
    a search. The full report, and the machine and the model revisions, are
    in [`Benchmarks/Results/2026-11-14/`](Benchmarks/Results/2026-11-14/report.md).

    | Configuration | lexical hit@1 | lexical MRR | paraphrase hit@1 | paraphrase MRR | multiStep hit@1 | multiStep MRR | offTopic empty rate | p50 ms | p95 ms |
    | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
    | retrieval-keyword | 1.00 | 1.00 | 0.10 | 0.10 | 1.00 | 1.00 | 0.00 | 0.6 | 3.9 |
    | retrieval-semantic | 1.00 | 1.00 | 0.10 | 0.13 | 1.00 | 1.00 | 0.00 | 7.7 | 10.2 |
    | selection-qwen3-4b | 1.00 | 1.00 | 0.20 | 0.20 | 0.50 | 0.50 | 1.00 | 449.7 | 501.9 |
    | selection-apple | 1.00 | 1.00 | 0.83 | 0.83 | 1.00 | 1.00 | 0.93 | 1382.3 | 1511.1 |
    | decision-qwen3-4b | 0.90 | 0.93 | 0.50 | 0.55 | 0.80 | 0.80 | 0.90 | 877.1 | 1014.7 |
    | decision-decider-4b | 1.00 | 1.00 | 0.70 | 0.70 | 0.50 | 0.50 | 1.00 | 1234.7 | 1322.6 |

    **The second benchmark run (2026-11-14, whole catalog).** The run measured
    seven configurations on the same machine, at commit `465c15b` plus the new
    `decision-h2o-lightning-4b` configuration, with 3 repeats of each intent.
    The decision tier scored all 62 catalog items in each search. The full
    report is in
    [`Benchmarks/Results/2026-11-14-whole-catalog/`](Benchmarks/Results/2026-11-14-whole-catalog/report.md).

    | Configuration | lexical hit@1 | lexical MRR | paraphrase hit@1 | paraphrase MRR | multiStep hit@1 | multiStep MRR | offTopic empty rate | p50 ms | p95 ms |
    | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
    | retrieval-keyword | 1.00 | 1.00 | 0.10 | 0.10 | 1.00 | 1.00 | 0.00 | 0.4 | 3.9 |
    | retrieval-semantic | 1.00 | 1.00 | 0.10 | 0.13 | 1.00 | 1.00 | 0.00 | 5.7 | 8.5 |
    | selection-qwen3-4b | 1.00 | 1.00 | 0.20 | 0.20 | 0.50 | 0.50 | 1.00 | 472.4 | 558.4 |
    | selection-apple | 1.00 | 1.00 | 0.83 | 0.83 | 1.00 | 1.00 | 0.90 | 1430.3 | 2058.6 |
    | decision-qwen3-4b | 0.90 | 0.90 | 0.70 | 0.75 | 0.80 | 0.80 | 0.90 | 2993.5 | 3789.5 |
    | decision-decider-4b | 1.00 | 1.00 | 1.00 | 1.00 | 0.60 | 0.60 | 1.00 | 3268.5 | 3335.6 |
    | decision-h2o-lightning-4b | 1.00 | 1.00 | 0.90 | 0.90 | 0.80 | 0.80 | 0.90 | 3782.8 | 3825.3 |

18. *(2026-12-06 — changes the rule of §4 that the package never interprets an item)*
    **Search is general.** This package has the one query syntax and the one search for
    each noun. No noun has a query parser, a key list or a filter of its own: a noun only
    gives the metadata of its items (§4). The stored catalog has the metadata of each
    entry, its features and the vectors of its parts, so its format has version 3. A stored
    catalog of an older version is dropped by the
    rule of decision #10, and the next update of the caller builds it again.

    `QUERY.md` is the one definition of the syntax, and
    `search(query:filter:limit:snippetLength:cursor:visible:)` applies it:

    - The default query of the catalog, the access test and the metadata terms apply
      first, then the phrases and the text tests, and then the tier ranks. The limit is
      last. The ranks are made among the items that passed. The word statistics of BM25
      are those of the whole catalog.
    - A page has the items in their order, the tier that answered and a cursor. It has no
      score: a score is only useful to make an order, and a caller gives it a meaning that
      it does not have (decision of the user). `search(intent:limit:)`, `Match.score` and
      `Match.signals` are removed, and `Match` is internal (Search 7). The tests of this
      package read the scores through the internal `matches(intent:limit:)`.
    - With `.auto`, a model tier that fails gives the retrieval order, and the page says so.
      This is not a `MetadataDiagnostic` case, because a new case breaks each switch of a
      caller. It is a log record with the type of the error.
    - The cursor of a model tier has the ids that remain, because a second answer of the
      model can be different. The cursor of a list or of the retrieval tier has a position.

    **The parsed query is a flat list.** The code that Swift makes for the release, the
    comparison and the encode of a nested `indirect enum` is recursive, so a query of some
    hundred levels stopped the process on the thread of a task. `SearchQuery.Expression` is
    thus a list of steps in postfix order. There is no limit of depth, because no source
    gives its number.

    **An item takes named keys from its parent.** Some thousand messages can be a part of
    one session, and a fact of the session on each message makes each change of the session
    an update of each message. So the searcher has the metadata of the parents one time.
    `keysFromParent` is a list of the type, and not of the reference: a reference is in the
    stored catalog. The parents are not stored, so the format does not change. A searcher
    with such items and no parent reports `.parentMetadataMissing`.

    **An item has two kinds of text.** The short metadata is the id and each text value of
    `searchMetadata`, but not the description. The long text is the description and
    `renderBody(from:)`. Trigram reads only the short texts, one by one, and BM25 and the
    embedding read only the long text. This replaces the two fields of BM25 (id ×5). Over
    a long text, the trigram signal ranks by the size of the text. Multitool found this,
    and had to set the weight of the signal to zero.

    **The fusion is the rule "best kind".** Each list gives `1 / (k + rank)`. The short
    value is the one of the trigram list. The long value is the mean over the BM25 list and
    the cosine list in use. The better one counts. With the sum of the lists, an item with
    only short metadata is in one list and is behind the items in three lists. The
    measurement (`Benchmarks/Results/2026-12-06-mixed-catalog`) gives for a catalog where
    one half of the items has a long text, with the embedding, a mean reciprocal rank of
    0.52 for the sum and 0.90 for "best kind". Where each item has a long text, it is 0.89
    and 0.91. A paraphrase is weak with each rule.

    **The items with each word of the query are before the others.** "Best kind" alone
    reads only ranks, so a first place in the trigram list is equal to a first place in the
    BM25 list. FoundationModelsRules found the fault: for `main branch`, the id
    `keychain-access` (the letters `ain`) was before the text "Never push to the main
    branch." No cell of the measurement is worse with this rule. A count of words at a tie,
    and the rank of the other kind at a tie, were measured too. Each has worse cells, so the
    catalog order decides at a tie. The rule applies when BM25 and trigram are both in use.

    **2026-12-07: a word finds a short text, and only the rare words put an item first.**
    Skills found that `commit` found each skill with `license: MIT`, because one shared
    trigram was sufficient. Now a word of the query must find the text (the word, a word
    that contains it, or one edit of Damerau 1964 with a shared trigram). Multitool found
    that "what time is it" put the long text of `files.read` first, because it has each of
    these common words. Now only the rare words count: a word that fewer than one half of
    the long texts have, where the weight of Robertson and Sparck Jones is above zero. The
    measurement is in `Benchmarks/Results/2026-12-07-short-text-and-order`. With no key at
    all, an item with each word was behind 17 times in the labeled catalog, so the key
    stays.

    `k = 60` is from the pilot test of Cormack, Clarke and Buettcher (SIGIR 2009). Their
    ranks start at 1, and the ranks here start at 0. The ranking does not change for this
    difference.

    A caller can remove a signal with a `Set<SearchSignal>`, which has no number. `Weights`,
    `renderIndexedText(from:)`, `renderEmbeddedText(from:)` and `SharedCatalogEmbedding` are
    deprecated, and go away when their callers have moved. The live searchers with the same
    content share one embed (§8).

## 12. Public API (as shipped)

> *(Superseded in part, 2026-08-30 — decision #14. The searcher, `Match`, the
> modes, `update(items:)` and the three initializers are all current. The
> selection half of the block below is not: `RoutedEmbedderAdapter` and
> `RoutedAgentSession` no longer exist, and `SelectionConfig`'s factory now
> takes the assembled prefix alone. A caller today passes its own
> `TextEmbedding` and `AgentSession` conformers into the same two parameters.)*
>
> *(Changed 2026-12-06 — decision #18. The two `search(intent:limit:)` calls below are
> the old form. The search takes a `SearchQuery` and gives a page with no score. Search 7
> removed `search(intent:limit:)` and made `Match` internal.)*

```swift
// Domain side — e.g. Skills:
extension SkillMetadata: SearchableMetadata {
  var id: String { skillID }                       // directory name
  func renderBlock() -> String { /* YAML-ish id/description/params */ }
}

// Build a searcher (selection + retrieval, Router-backed). The `model`
// parameter is a session factory (§6, decision #12): the tier hands it the
// assembled prefix and the id-enum grammar it derived for this call; the
// caller just wires them into a guided session.
let searcher = MetadataSearcher(
  items: registry.metadata().filter(\.isModelVisible),   // visibility = caller's job
  mode: .auto,
  weights: Weights(bm25: 1, trigram: 1, cosine: 1),
  embedder: RoutedEmbedderAdapter(routedEmbedder: profile.embedding), // omit → keyword-only
  selection: SelectionConfig(
    model: { instructions, grammar in
      RoutedAgentSession(session: profile.standard.makeGuidedSession(grammar: grammar, instructions: instructions))
    },
    preamble: .librarianDefault,                          // "fewest that suffice…"
    capacityCharacterLimit: 32_000,
    candidateLimit: 24),
  onDiagnostic: { MetadataDiagnostic.log($0) }            // the default sink
)

// Search — intent in, verbatim blocks out:
let matches = try await searcher.search(intent: "commit my changes", limit: 5)
// matches[0].id == "commit"; .block is the catalog's own rendered text;
// .signals shows why (bm25/trigram/cosine) when retrieval participated.

// Hot reload — file watcher, MCP listChanged, rebuild — all the same call:
registry.onReload { meta in Task { await searcher.update(items: meta) } }

// Retrieval-only (no session, no tokens, sync init) — e.g. an MCP resource picker:
let picker = MetadataSearcher(items: resources, mode: .retrieval)
let hits = try await picker.search(intent: "quarterly revenue spreadsheet", limit: 10)
```

Three initializers ship: `init(items:...)` (sync, keyword-only index),
`init(items:...embedder:...)` (sync, the first search embeds the catalog), and
`init(index:...)` over a prebuilt `MetadataIndex` for precise control.
`.selection` mode without a `SelectionConfig` throws `SelectionTierUnavailable`.

*(Changed 2026-09-30 — decision #16.)* The `embeddingModel:` initializer of
2026-09-27 is deleted. The async `init(items:...embedder:...) async`, which embedded
the catalog before it returned, is deleted too. The one initializer that takes
`items` and an `embedder:` is synchronous. It builds the index with no embedding,
and the first search embeds the catalog (the first-search catch-up of §8). It takes
a `PooledEmbedder` directly:

```swift
import FoundationModelsExtras

let searcher = MetadataSearcher(
  items: registry.metadata(),
  embedder: PooledEmbedder(ref: "mlx-community/Qwen3-Embedding-0.6B-4bit-DWQ")
)
```

Why one synchronous initializer: two initializers with the same labels, one async and
one sync, make the sync one impossible to reach from async code. In an async context
the compiler always selects the async overload (every `main.swift` is an async
context). A caller that needs the catalog embedded before a step runs one search
first, or builds the index with `MetadataIndex.build(items:embedder:previous:
onDiagnostic:)` and gives it to `init(index:...)`.

*(Added 2026-11-19 — D207.)* An update of some items, and the persistence option
(decision #10):

```swift
// One turn of a session: new chunks, and the changed item of the session.
await searcher.update(upserting: newChunks + [sessionItem], removing: [])
// A deleted session: remove its items.
await searcher.update(upserting: [], removing: idsOfTheSession)

// A searcher whose catalog and vectors persist in a folder (Item: Codable).
let persistent = await MetadataSearcher<TranscriptChunk>(
  persistence: CatalogPersistence(
    folder: home.appending(path: "session-search/server"),
    embeddingModelID: "embeddinggemma-300m"),
  mode: .retrieval,
  embedder: embedder)
await persistent.waitForSaves()   // before the process ends
let stored = await persistent.items()   // the stored catalog, in catalog order
```

## 13. Examples

> *(Superseded in part, 2026-08-30 — decision #14. No example is Router-backed
> any more, and there is no `LiveRouterSupport` target: all five run GPU-free
> on `ExamplesSupport`'s `DeterministicEmbedder` and its scripted
> `DemoAgentSession`, so `swift run <Name>` needs no model. Each example's
> subject — what it demonstrates, and the milestone it proves — is unchanged.)*

Examples are **explicit, runnable deliverables** — each a small executable
target under `Examples/` (`swift run <Name>`), kept compiling in CI (the family
convention, per the MCP plan). Retrieval-only examples run anywhere, GPU-free;
Router-backed ones compile in CI and run locally against tiny `mlx-community`
models (the M7 pattern). Together they are the living documentation of every
capability in this plan.

*As shipped*, each example splits into a thin `<Name>` executable and a
`<Name>Core` library target holding the demo's logic — the cores are exercised
by the main unit-test target, so every example stays correct GPU-free, not just
compiling. Two shared support targets round it out: `ExamplesSupport` (common
fixture catalogs and printing helpers) and `LiveRouterSupport` (live Router
profile resolution and the `RoutedAgentSession` session-factory wiring used
when an example runs against real models). The examples:

1. **`CatalogSearch`** — the ~30-line hello world. A handful of fixture items
   conformed to `SearchableMetadata`, a keyword-only
   `MetadataSearcher(mode: .retrieval)` (no embedder, no model), one query,
   printed `Match`es with their per-signal `Signals` — BM25, trigram, RRF, and
   explainability on one screen. Proves the M1 core.
2. **`SemanticSearch`** — `CatalogSearch` plus `RoutedEmbedderAdapter`: the
   cosine signal joins fusion and a paraphrased query ("save my work" →
   `commit`) now ranks where keywords alone miss. Run with `--no-embedder` to
   watch the graceful keyword-only degradation and its diagnostic. ↔ M2.
3. **`Librarian`** — selection mode end-to-end on a Router model: cached root
   session seeded with the catalog, `fork()` per query, ids-only
   xgrammar-constrained selection, verbatim blocks out. Drives intent-level
   queries ("the warmest city on my trip" → `tripCities` + `weather`) that
   ranking alone can't answer. ↔ M3.
4. **`BigCatalog`** — the headroom story: a synthetic catalog an order of
   magnitude past expectation (~10³ entries, ids = URIs), the in-memory index
   answering retrieval in milliseconds with timings printed, then a selection
   query that overflows the budget → top-M candidates → one-off session, with
   the `.retrievalCut` diagnostic shown. ↔ M3 + decision #10.
5. **`HotReload`** — churn under fire: `update(items:)` bursts (MCP-style
   add/remove), items keyword-searchable immediately, cosine catching up
   asynchronously (hash-guarded incremental re-embed, progress surfaced), root
   session + id-enum grammar rebuilt. ↔ M4.

Each example doubles as the acceptance demo for its milestone (`CatalogSearch`
↔ M1, `SemanticSearch` ↔ M2, `Librarian` ↔ M3, `HotReload` ↔ M4,
`BigCatalog` ↔ decision #10).

## 14. Milestones

- ✅ **M1 — Catalog + retrieval core.** `SearchableMetadata`, `MetadataIndex`, ported
  `Tokenizer`/`BM25`/`Trigram`/`RRF`/`Hit` *(the ports were later replaced by the
  `FoundationModelsRanker` dependency, §5)*, two-field indexing, keyword-only
  `search(mode: .retrieval)`. Pure unit tests, no Router, no GPU.
- ✅ **M2 — Embedding signal.** `TextEmbedding` seam + `RoutedEmbedderAdapter` port
  *(the `TextEmbedding` seam is likewise now supplied by `FoundationModelsRanker`,
  §5; the `RoutedEmbedderAdapter` port went away 2026-08-30 — decision #14, and
  nothing replaced it: a caller supplies its own conformer)*, cosine signal,
  absent-signal degradation, incremental embed keyed by block hash. `FakeEmbedder`
  tests.
- ✅ **M3 — Selection tier.** `AgentSession` seam (lifted), cached-root + fork-per-call,
  capacity budget, ids-only `Selection` decoding, verbatim lookup, id-enum grammar
  construction. Scripted-fake session tests (fork counts, over/under-budget paths,
  grammar id sets).
- ✅ **M4 — Hot reload.** `update(items:)` end-to-end: index rebuild, incremental
  re-embed, root/grammar invalidation, `.retrievalCut`/degradation diagnostics.
- ⬜ **M5 — Multitool migration.** `Librarian` re-based on `MetadataSearcher`;
  `AgentSession` moves here; `FoundAPIs` becomes `FindAPITool` formatting; Multitool's
  existing librarian tests keep passing against the wrapper. *(Lands in the Multitool
  repo — `AgentSession`/`RoutedAgentSession` already ship here, waiting to be
  imported.)* *(Superseded 2026-08-30 — decision #14: only `AgentSession` waits
  here; `RoutedAgentSession` is deleted upstream and Multitool brings its own
  conformer.)*
- ⬜ **M6 — Skills adoption.** `MetadataSearcher<SkillMetadata>` behind the `search skill`
  op *(lands with Skills M4; the Skills plan already records the delegation as its
  decision #26)*.
- ✅ **M7 — Gated integration.** Router-backed suite (tiny `mlx-community` models, the
  Router test pattern): real fork-per-call prefix reuse, xgrammar id-enum enforcement,
  embed + RRF quality smoke over a fixture catalog, reload under churn (MCP-style
  add/remove bursts). Shipped as the nested `IntegrationTests/` package
  (`swift test --package-path IntegrationTests`), per the org test contract in
  swissarmyhammer/workflows' README; CI runs it via the shared `swift-ci.yaml`
  workflow's `integration-package-path` input, not a repo-local job.
  *(Removed 2026-08-30 — decision #14: the `IntegrationTests/` package is
  deleted with the models it drove, and `ci.yml` now passes the shared workflow
  no input at all.)*
  *(Reinstated 2026-08-30 — decision #15: the package stands at
  `IntegrationTests/` again and `ci.yml` passes
  `integration-package-path: IntegrationTests` again, but it drives Apple
  Intelligence through `LanguageModelSession` rather than the tiny
  `mlx-community` models this milestone was written around. The subject narrowed
  with the models: what it measures is cold `.selection` and `update(items:)`
  over this package's own seam. The rest of the list above has no subject left —
  `Grammar` went with Router, so there is no xgrammar enforcement to measure;
  FoundationModels exposes no embedding API, so there is no embed + RRF quality
  smoke to run; and `LanguageModelSession.fork()` returns `self`, so there is no
  fork-per-call prefix reuse to observe.)*
- ✅ **M8 — Examples.** The `Examples/` suite (§13): `CatalogSearch`,
  `SemanticSearch`, `Librarian`, `BigCatalog`, `HotReload` — each a runnable
  executable target (`swift run <Name>`) over a unit-tested `<Name>Core`, compiled
  in CI; the Router-backed ones run locally on the M7 tiny-model setup.
  `CatalogSearch` and `Librarian` double as the human-facing E2E.
  *(Superseded 2026-08-30 — decision #14: no example is Router-backed and there is no
  tiny-model setup; all five run GPU-free, so `swift run <Name>` needs no model, §13.)*

## 15. Testing

Unit tier is GPU-free by construction: signals and RRF are pure functions over injected
corpora (table-driven, plus golden rankings for a fixture catalog); the selection tier
runs against scripted `AgentSession` fakes (assert fork-per-call, one-off-over-budget,
id-enum membership, verbatim lookup); reload asserts hash-guarded re-embeds and cache
invalidation with a counting `FakeEmbedder`. The integration suite (M7) follows
the Router pattern (`.serialized`, tiny real models) and lives in the nested
`IntegrationTests/` package — no env var selects it; the root `swift test`
runs the unit tests only (the org test contract).

*(Superseded 2026-08-30 — decision #14: there is no integration suite. The unit
tier above is the whole suite, and a bare `swift test` at the root runs every
test this repository has. The org test contract is met by there being no second
target to select, not by a package boundary — and still by no env var.)*

*(Reinstated 2026-08-30 — decision #15: there is an integration suite again, and
the paragraph above has the shape of it right — it lives in the nested
`IntegrationTests/` package, `swift test --package-path IntegrationTests` runs
it, the root `swift test` runs the unit tier alone, and no env var selects
either. The substrate is what changed: Apple Intelligence through
`LanguageModelSession`, not the Router pattern, not tiny real models, and no
`.serialized` trait on any of its suites. So the org test contract is met by a
package boundary once more, rather than by there being nothing to select.)*

---

### Sources
- FoundationModelsMultitool — `Librarian`/`AgentSession`/`APISurface` (shipped selection tier) — ../FoundationModelsMultitool
- CodeContextKit — `Search/` + `Embedding/` (shipped retrieval tier; Rust `swissarmyhammer-search` port) — ../CodeContextKit
- FoundationModelsSkills plan §7 (SkillSearchAgent, consumer) — ../FoundationModelsSkills/plan.md
- FoundationModelsAgents plan (deliberate non-consumer, for now) — ../FoundationModelsAgents/plan.md
- FoundationModelsRouter plan (models, embedder, xgrammar, fork/KV) — ../FoundationModelsRouter/plan.md
- Reciprocal Rank Fusion — Cormack, Clarke & Buettcher, SIGIR 2009 (the K=60 constant)
- MCP specification — tools/resources/prompts list + `listChanged` notifications — https://modelcontextprotocol.io/specification
