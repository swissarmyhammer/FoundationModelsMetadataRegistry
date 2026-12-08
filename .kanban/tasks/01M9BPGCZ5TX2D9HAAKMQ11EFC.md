---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m9bqjv637wwwa5ssa0nwq6f0
  text: |-
    ### commit — changed
    - evidence: main 5799f29. PublicNameClashTests: a compile check (imports registry + Extras + Ranker, names each public type with no module; the deprecated `Weights` in a function marked deprecated, so no warning) and a source check (each public type is in the list). With Extras 3c82ed2 (SearchRowPage) 501 tests pass, no warning; review 0 findings. Proof of the guard: Extras 2749bfe gave "ambiguous use of 'SearchPage'".
  timestamp: 2026-12-08T21:05:05.219018+00:00
position_column: done
position_ordinal: e280
title: A public type of the registry has no name of Extras or the Ranker (compile guard)
---
## What
The coordinator (2026-12-08), after Extras' public `SearchPage` clashed with the registry's: a test in the registry that fails when a public registry type has the name of a public type of FoundationModelsExtras or FoundationModelsRanker.

## Done
Branch name-clash-guard 91ab038: PublicNameClashTests imports the three modules and names each of the 30 public types with no module (a clash = a compile error); a second test reads the sources so the list stays whole. Proof: Extras 2749bfe fails ("ambiguous use of 'SearchPage'"); Extras 5078c03 builds.

## Waiting
Extras' rename to `SearchRowPage` on its main. Then: move the pin, a full run, review, merge, the id to the coordinator.