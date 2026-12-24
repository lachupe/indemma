#!/usr/bin/env bash
source ./map.conf
out="$1"; mkdir -p "$out/new"
echo "HEAD $(git rev-parse HEAD)"
GODOT_SLOT_TIMEOUT=2400 CAUSEWAY_TRIAL=1 tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 --fixed-fps 30 --script tools/causeway_view.gd -- --map="$MUME_MAP" --out="$out/new" --size=1280x800 --capture-script=none 2>&1 | tee "$out/probe.log" | grep -E "PROBE|^   |ROOM|^  |wrote|Capture console|SCRIPT ERROR|ERROR" 
