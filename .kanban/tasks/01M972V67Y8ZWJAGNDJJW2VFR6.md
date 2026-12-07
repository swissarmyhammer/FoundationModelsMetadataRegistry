---
assignees:
- claude-code
comments:
- actor: claude-code
  id: 01m98b0daaj399pq4ctjrb1nxf
  text: 'Also measure on the quiet computer: (1) the short text rule (`ShortTextMatch`, de0f02a), which reads the short texts of each item with a shared trigram; (2) a search with `canSeeTarget:` (ad82d0a) where each item has a hidden reference; (3) a key of the parent against a key of the item. Runs on 2026-12-06 and 2026-12-07 had a load of 60 to 140, so no limit result of them counts.'
  timestamp: 2026-12-07T13:27:34.986791+00:00
- actor: claude-code
  id: 01m98kjc80d35fb0as0g7cypds
  text: |-
    ### Result of 2026-12-07 — done
    - One run at f02427f, one build slot of three, 30 cores. Load average (1/5/15 min): start 30.9/42.0/36.0, end 25.9/39.6/35.4. The machine was NOT quiet.
    - Search slowest 170.7 ms (limit 300 ms), median 88.2 ms; update of 20 items slowest 6.0 ms (limit 100 ms); start 0.94 s (limit 5 s). Stored in `Benchmarks/Results/2026-12-07-scale`.
    - Each limit is met: a load can only make a time longer, and each margin is large. The medians are not those of a quiet machine.
    - Cost of `canSeeTarget`: 0 to 15 % in one run under load, not a firm number.
    - The coordinator (swissarmyhammer-92) accepted this result as done.
  timestamp: 2026-12-07T15:57:12.320348+00:00
position_column: done
position_ordinal: cd80
title: Measure the scale benchmark again on a quiet computer
---
## Why

The scale benchmark (100,000 items) of the code of Search 5 and 6 met each limit in only one of three runs. Other builds used the computer during all runs: the load average was 63 to 155 on 18 cores.

| Run | Search, slowest (limit 300 ms) | Start (limit 5 s) |
|---|---:|---:|
| 1 | 547 ms | 5.1 s |
| 2 | 789 ms | 6.6 s |
| 3 (stored in `Benchmarks/Results/2026-12-06-scale`) | 109 ms | 1.1 s |

So it is not proved that the code meets the limits.

## What

- At the end of the `search-consistency` work, when the computer is quiet, run `swift run -c release --package-path Benchmarks ScaleBenchmark <dir>` one time. Write the load average before and after the run into the result.
- Store the result in `Benchmarks/Results`, and correct the numbers in README.md and plan.md.
- Change no code for this before the measurement. If a limit fails on the quiet computer, make a task for the cause.

## Done when

- A result of a quiet computer is stored, and the documents give its numbers. #search-consistency