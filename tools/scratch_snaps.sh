#!/usr/bin/env bash
set -uo pipefail
source ./map.conf
out="$1"; shift
export SNAP_DIR="$out/snaps"; mkdir -p "$SNAP_DIR"
for pair in "$@"; do
  name="${pair%%:*}" size="${pair##*:}"
  tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out/run-$name" --method=forward_plus --gpu=auto --size="$size" --timeout=420 '--done=^NEVER$' -- \
    --script "res://tests/${name}_smoke.gd" -- --map="$MUME_MAP" > "$out/$name.txt" 2>&1
  echo "$name rc=$? pictures=$(ls "$SNAP_DIR" | wc -l)"
  grep -hE '^(SNAP|FAIL|FAILED|SCRIPT ERROR|ERROR)' "$out/$name.txt" "$out/run-$name/godot.log" 2>/dev/null | sort | uniq -c | head -20
done
