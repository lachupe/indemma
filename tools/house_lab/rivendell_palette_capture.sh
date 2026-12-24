#!/usr/bin/env bash
set -uo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$1"
cd "$root"
mkdir -p "$out/pics"
views="$(python3 -m tools.house_lab.rivendell_palette --out "$out")"
for look in A B; do
  args=()
  for view in $views; do
    args+=("${view/--view=/--view=$look-}")
  done
  tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out/pics" --method=forward_plus --gpu=auto --size=1920x1080 "--done=CHECK ring_view done" -- --script res://tools/house_lab/ring_view.gd -- --scene="$out/scene-$look.json" --out="$out/pics" "${args[@]}"
done
