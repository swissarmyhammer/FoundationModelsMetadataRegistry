# Scale benchmark run of 2026-12-06

This folder has the result of one run of the `ScaleBenchmark` executable after the
change of the ranking (plan.md decision #18) and of the stored format to version 3.
The measurements and the limits are those of `../2026-11-19-scale/README.md`.

## Command

```sh
swift run -c release --package-path Benchmarks ScaleBenchmark Benchmarks/Results/2026-12-06-scale
```

## The load of the machine

Other builds used the machine during all runs: the load average was 63 to 155 on 18
cores. This run meets each limit. Two earlier runs of the same code did not: the
slowest search took 547 ms and 789 ms, and the start 5.1 s and 6.6 s. The code before
the change (commit `8820f49`) ran in turn with it:

| Run | Search, median | Search, slowest | Start |
|---|---:|---:|---:|
| before the change, round 1 | 1,226 ms | 1,488 ms | 6.2 s |
| after the change, round 1 | 336 ms | 789 ms | 6.6 s |
| before the change, round 2 | 606 ms | 838 ms | 3.7 s |
| after the change, round 2 (this folder) | 100 ms | 109 ms | 1.1 s |

The load was not the same in each run, so the table shows no exact factor.
