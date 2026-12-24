#!/usr/bin/env bash
source ./map.conf
out="$1"; mkdir -p "$out/today" "$out/game"
export GODOT_SLOT_TIMEOUT=2400 PYTHONDONTWRITEBYTECODE=1
echo "HEAD $(git rev-parse HEAD)"
shot() { tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 --fixed-fps 30 --script tools/cave_joins_view.gd -- --map="$MUME_MAP" --out="$1" --size=1280x800 --capture-script=none 2>&1 | grep -v '^SHADER'; }
smoke() { echo "SMOKE $1"; tools/godot_slot.sh ./run.sh --headless --script "tests/$1.gd" -- --map="$MUME_MAP" 2>&1 | grep -v '^SHADER' | tail -"${2:-25}"; }
for test in closed_bays_smoke hidden_house_side_smoke architecture_smoke side_one_drawer_smoke; do smoke "$test" 40; done
shot "$out/game"
git checkout -q origin/main -- src
shot "$out/today"
git checkout -q HEAD -- src
