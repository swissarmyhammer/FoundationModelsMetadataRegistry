#!/bin/sh
# One exclusive sitting on m5u1: build ScaleBenchmark (release) of main (sfind4-main-copy, main
# 6d46310 + the benchmark commits, d714908) and of s-find-4 (this folder, ad478bd); record the
# load; then run main 3 times and s-find-4 3 times, one after the other.
out=sfind4-scale; rm -rf $out; mkdir -p $out
swift build -c release --package-path sfind4-main-copy/FoundationModelsMetadataRegistry/Benchmarks --product ScaleBenchmark > $out/build-main.log 2>&1 || { echo "build main failed"; tail -20 $out/build-main.log; exit 1; }
swift build -c release --package-path Benchmarks --product ScaleBenchmark > $out/build-s4.log 2>&1 || { echo "build s-find-4 failed"; tail -20 $out/build-s4.log; exit 1; }
main=$(swift build -c release --package-path sfind4-main-copy/FoundationModelsMetadataRegistry/Benchmarks --show-bin-path)/ScaleBenchmark
s4=$(swift build -c release --package-path Benchmarks --show-bin-path)/ScaleBenchmark
echo "load before the first timed run: $(uptime)" | tee $out/load-before.txt
for i in 1 2 3; do
  $main $out/main-$i > $out/main-$i.log 2>&1; echo "main run $i status $? ($(uptime))"
done
for i in 1 2 3; do
  $s4 $out/s-find-4-$i > $out/s-find-4-$i.log 2>&1; echo "s-find-4 run $i status $? ($(uptime))"
done
echo "load after: $(uptime)" | tee $out/load-after.txt
echo SCALE-DONE
