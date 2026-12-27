#!/usr/bin/env bash
set -uo pipefail
out="$(realpath -m "$1")"; mkdir -p "$out"
source ./map.conf
for method in forward_plus mobile gl_compatibility; do
  for preset in minimum laptop balanced full; do
    run="$out/$method-$preset"; mkdir -p "$run"
    STAGGER=0 INDEMMA_TOUR_DATA="$run/data" timeout 1500 tools/godot_slot.sh tools/headless_gpu_run.sh --out="$run" --data="$run/data" --method=$method --gpu=auto --size=1920x1080 --deco=0 --timeout=900 --done='^Capture console: done' -- \
      --fixed-fps 30 --script res://tools/capture_console.gd -- --map="$MUME_MAP" --out="$run" --size=1920x1080 --preset=$preset --capture-script="$PWD/tools/probe_1964.capture"
    echo "PROBE $method $preset exit $?"
    grep -E "^(LEAF|PRESET)|OpenGL .*Using Device|Vulkan .*Using Device" "$run/godot.log"
    rm -rf "$run/data" "$run/cache"
  done
done
python3 tools/probe_1964.py "$out" | tee "$out/diff.txt"
