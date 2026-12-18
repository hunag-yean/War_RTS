#!/usr/bin/env bash
set -eu
out=${1:-/tmp/forge}
mkdir -p "$out"
blender -b -t 6 --python-exit-code 1 -P studio/foundry/forge.py -- "$out"
g++ -fopenmp -O3 -std=c++17 studio/foundry/bake.cpp -o "$out/bake"
g++ -fopenmp -O3 -DHD=2 -std=c++17 studio/foundry/bake.cpp -o "$out/bake2"
for n in "$out"/*.kf3; do
  case "$n" in
   */rider.kf3|*/cyclopsR.kf3) bin=bake2 ;;
   *) bin=bake ;;
  esac
  OMP_NUM_THREADS=6 "$out/$bin" "$n" "${n%.kf3}.rgba"
done
node studio/foundry/pack.cjs "$out"
bash studio/foundry/shadows.sh "$out"
