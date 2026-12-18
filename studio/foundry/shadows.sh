#!/usr/bin/env bash
set -eu
out=${1:-/tmp/forge}
g++ -fopenmp -O3 -std=c++17 studio/foundry/shadows.cpp -o "$out/shadows"
for n in "$out"/*.kf3; do
  OMP_NUM_THREADS=6 "$out/shadows" "$n" "${n%.kf3}.shade"
done
node studio/foundry/shadows.cjs "$out"
