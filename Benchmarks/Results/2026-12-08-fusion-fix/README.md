# A list can raise an item, never remove it or put it behind a tie (2026-12-08)

This folder has the measurement of the fix forward of card 01M9BEG0X2B4M0XHEMN8ADAWV4.

## Why

The rule of `2026-12-08-long-value` was reverted (main 0dc87ee): its rule (B), BM25 of the rare
words of the query only, lost each hit of a real catalog (FoundationModelsAgents). Before the
first embed no item has a vector, and when the rare words of the query were only in a hidden item,
each visible item got no place in any list. A second defect: a cosine tie (a constant embedding)
put an item with no word of the query first. `NoLostHitTests` and `AgentSearchReproTests` keep
both cases.

## The rule

- BM25 reads each word of the query (no rule (B)).
- The long value is the mean over the lists that RANK the item.
- The cosine list is also a kind of its own: a weak BM25 place does not lower an item below its
  cosine value (`2026-12-08-cosine-floor`).
- Equal scores share one place, and at the same value the item with more evidence (the sum of
  its values over each list) is first.

## Commands

The embedder of the hosts, `erjigit17/embeddinggemma-300m-ane-coreml`, from the local cache (no
download); deterministic runs; each run in a build slot (`/tmp/sah-build`); each report has the
load of the machine.

```sh
swift run -c release --package-path Benchmarks PrefixBenchmark --output <folder> --signals bm25,trigram,cosine
swift run -c release --package-path Benchmarks MixedCatalogBenchmark \
  --coreml-embedder erjigit17/embeddinggemma-300m-ane-coreml
```

| File | What |
|---|---|
| `prefix.md` | the prefix report of the fix |
| `prefix-places.txt` | the place of each paraphrase and multi-step target, each condition |
| `mixed-catalog.md` | the mixed catalog; the fix is the variant "S2, I, long: the mean of the lists that rank it, or cosine". This benchmark has its own copy of the rule, without the shared places and the evidence key. |

## Result

Each cell is the mean reciprocal rank / the part of the targets in the first 5.

PrefixBenchmark, each signal, paraphrase (no prefix | query prefix | both prefixes):

| Rule | paraphrase |
|---|---|
| main before (the rule of 7dcd617) | 0.191/0.20 \| 0.191/0.20 \| 0.186/0.20 |
| **the fix** | **0.653/1.00 \| 0.683/1.00 \| 0.658/1.00** |
| (A)+(B)+(C), which lost hits (not used) | 0.825/1.00 \| 0.900/1.00 \| 0.833/1.00 |
| cosine alone | 0.950/1.00 \| 1.000/1.00 \| 0.950/1.00 |

The lexical intents are 1.000/1.00 and the multi-step intents 1.000/1.00 in each condition (main
before: multi-step 1.000/0.95 with no prefix).

MixedCatalogBenchmark with the embedder, "all other queries":

| Rule | one half has a long text | each item has a long text |
|---|---|---|
| main before | 0.91/0.95 | 0.91/0.95 |
| the fix | 0.88/0.97 | 0.94/1.00 |

## In plain words

The place of the right item for the 10 paraphrase intents, no prefix, with the fix
(`prefix-places.txt`): 4 at place 1; 5 at place 2 or 3; one (`gitRevert`) at place 5, where
cosine alone puts it at place 2. Each right item is in the first 5. With the rule before, only 2
of the 10 were in the first 5 (`2026-12-08-paraphrase-signals`).

## The cost, and the later look

An item that is first in BM25 or in trigram ties with a cosine-first target at the top value, and
the evidence key puts it first, so several right items are at place 2 or 3 in place of place 1.
Card 01M9BEG0X2B4M0XHEMN8ADAWV4 keeps this as a later look (low).

## The package runs

Each package ran its search tests one time against the branch (commit 38ebfe1), with its own pin
on main unchanged. None fails:

| Package | Tests |
|---|---|
| FoundationModelsAgents | 34 (with the two FindAgentsTests that failed at 7b6da5a) |
| FoundationModelsRules | 571, the full suite |
| FoundationModelsMarketplaces | 39 (search, filter, page and group) |
| FoundationModelsSkills | 1152, the full suite |
| FoundationModelsKanban | 34 (`--filter Search`) |

## Decision

The coordinator, 2026-12-08: merge when the search tests of FoundationModelsAgents, Rules,
Marketplaces, Skills and Kanban pass against the branch. They pass.
