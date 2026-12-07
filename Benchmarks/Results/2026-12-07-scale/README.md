# Scale benchmark run of 2026-12-07

This folder has the result of one run of the `ScaleBenchmark` executable at commit
`f02427f`, with a new section: the cost of `canSeeTarget`. The measurements and the
limits are those of `../2026-11-19-scale/README.md`.

## Command

The run used one of the three build slots of the machine, so at most two other builds
ran beside it:

```sh
swift run -c release --package-path Benchmarks ScaleBenchmark Benchmarks/Results/2026-12-07-scale
```

## The load of the machine

Machine: 30 cores, 96 GiB. Load average (1, 5 and 15 minutes):

| When | 1 min | 5 min | 15 min |
|---|---:|---:|---:|
| start (09:55:37) | 30.9 | 42.0 | 36.0 |
| end (09:56:14) | 25.9 | 39.6 | 35.4 |

The machine was not quiet: approximately one process for each core. A load can only
make a time longer, and each limit is met with a large margin:

| Limit | Value | Limit |
|---|---:|---:|
| search, slowest of 14 | 170.7 ms | 300 ms |
| update of 20 items, slowest of 10 | 6.0 ms | 100 ms |
| start from the stored catalog | 0.94 s | 5 s |

Thus each limit is met. The medians are not those of a quiet machine.

## `canSeeTarget`

The cost of `canSeeTarget` is 0 to 7.4 ms (0 to 15 %) at 100,000 items. This is one
run under load, so it is not a firm number.
