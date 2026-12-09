# The typo set, the common-word probes and the sets A, B and C (2026-12-09)

This folder has the measurement of card 01M9BEG0X2B4M0XHEMN8ADAWV4 for candidate 1d. This commit
has step 1 only: the new query sets and the numbers of main. The numbers of 1c-dice and 1d come
in a later commit.

- `main/prefix-report.md`, `main/prefix-report.json`: `PrefixBenchmark`, the rule of main.
- `main/prefix-places.txt`: the place of each target of each logged query, and the items before it.
- `main/mixed-catalog.md`: `MixedCatalogBenchmark`, with the columns "typo" and "common word".
- `main/commit.txt`, `main/benchmark-test-summary.txt`: the commit, and `swift test` of the
  Benchmarks package.

The rules of the sets are in `Benchmarks/Sources/BenchmarkSupport/BenchmarkProbes.swift`.
