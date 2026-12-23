#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
out="$1"; mkdir -p "$out"
source ./map.conf
export GODOT_SLOT_UNCAPPED=1 GODOT_SLOT_TIMEOUT=2400
xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 \
  --rendering-method forward_plus --fixed-fps 30 --script tools/capture_console.gd -- --map="$MUME_MAP" --out="$out" \
  --size=1280x800 --shipped --watchdog=900 --capture-script="$PWD/shots/${2:-views.txt}"
