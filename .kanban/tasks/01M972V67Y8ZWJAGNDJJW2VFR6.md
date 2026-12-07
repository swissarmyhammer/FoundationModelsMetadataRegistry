---
assignees:
- claude-code
position_column: todo
position_ordinal: '8880'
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