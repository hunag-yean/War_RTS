#!/bin/sh
set -eu
"${ZIG:-zig}" cc -target wasm32-freestanding -std=c99 -O3 -ffast-math -nostdlib -fno-builtin -Wl,--no-entry -Wl,--export-memory -Wl,--strip-all -o studio/sentinel/iron.wasm studio/sentinel/raster.c
