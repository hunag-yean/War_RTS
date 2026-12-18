#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
if [ "$#" -eq 0 ]; then
    for unit in godot/units/*.tres; do
        name=$(basename "$unit" .tres)
        if [ "$name" != blue_guard ]; then set -- "$@" "$name"; fi
    done
fi
for id in "$@"; do
    test -f "godot/units/$id.tres" && test "$id" != blue_guard || exit 1
    blender -t 2 -b --factory-startup --python-exit-code 2 -P studio/army/build.py -- "$id"
done
