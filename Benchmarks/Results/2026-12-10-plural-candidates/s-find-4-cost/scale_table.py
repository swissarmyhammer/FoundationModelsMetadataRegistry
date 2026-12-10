"""Per-run max and median of the ScaleBenchmark searches by word count (card 43pw642)."""
import re, statistics, sys, pathlib

root = pathlib.Path(sys.argv[1])
rows = {}
for branch in ["main", "s-find-4"]:
    for run in [1, 2, 3]:
        md = (root / f"{branch}-{run}" / "scale-report.md").read_text()
        searches = md.split("## Searches", 1)[1]
        times = [(q, float(t)) for q, t in re.findall(r"^\| `(.*)` \| ([0-9.]+) ms \|", searches, re.M)]
        # ScaleCorpus.queries: 3 queries of 1, 2, 3 and 4 random words, then 2 fixed queries.
        groups = {n: [t for _, t in times[3 * (n - 1):3 * n]] for n in (1, 2, 3, 4)}
        rows[(branch, run)] = {n: (max(v), statistics.median(v)) for n, v in groups.items()}
print("| Branch | Run | " + " | ".join(f"{n} words max / median" for n in (1, 2, 4)) + " |")
print("|---|---:|" + "---:|" * 3)
for (branch, run), r in rows.items():
    print(f"| {branch} | {run} | " + " | ".join(f"{r[n][0]:.1f} / {r[n][1]:.1f}" for n in (1, 2, 4)) + " |")
print()
print("| Words | Value | main: min–max of the 3 runs (spread) | s-find-4: min–max (spread) | s-find-4 mean − main mean |")
print("|---|---|---|---|---:|")
for n in (1, 2, 4):
    for k, name in ((0, "max"), (1, "median")):
        m = [rows[("main", i)][n][k] for i in (1, 2, 3)]
        s = [rows[("s-find-4", i)][n][k] for i in (1, 2, 3)]
        print(f"| {n} | {name} | {min(m):.1f}–{max(m):.1f} ({max(m)-min(m):.1f}) | {min(s):.1f}–{max(s):.1f} ({max(s)-min(s):.1f}) | {statistics.mean(s)-statistics.mean(m):+.1f} |")
