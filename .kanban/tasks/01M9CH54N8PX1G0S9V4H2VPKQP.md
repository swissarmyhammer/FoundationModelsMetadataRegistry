---
assignees:
- claude-code
position_column: done
position_ordinal: e380
title: A public replacingTerms that puts an expression where a term was
---
Request of TestudoApp (card ^y3qbc35 there, 2026-12-08, not urgent; after the registry session's help cards). The app must turn `@name` into `@id1 || @id2 …` in place, also under `not` and `or`, when two sessions share a name. The registry has no public way to put an expression where a term was: `replacingTerms` is one term to one term, and `Expression.steps` is internal. So the app reads the postfix `Codable` form and rebuilds it with the public builders (TestudoApp Sources/TestudoKit/State/SearchExpressionStep.swift).

Work: add a public `SearchQuery.Expression.replacingTerms(with: (Term) -> Expression)` (or the same in the registry's naming), flat (no recursion, as QUERY.md says), with tests: a term under `not`, under `or`, a term that becomes an or-group keeps the binding (`!@x` becomes `!(@a || @b)`), and a term that stays. Add the name to PublicNameClashTests if it is a new type (it is a method, so likely not). Tell testudoapp-a4 the commit; the app drops its reader at a later pin.

#search #api