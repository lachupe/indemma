#!/usr/bin/env bash
source ./map.conf
out="$1"; base=ef74a46d43; mkdir -p "$out/today" "$out/game" "$out/baked" "$out/shell"
export GODOT_SLOT_TIMEOUT=2400 PYTHONDONTWRITEBYTECODE=1
echo "HEAD $(git rev-parse HEAD)"
shot() { tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 --fixed-fps 30 --script tools/cave_joins_view.gd -- --map="$MUME_MAP" --out="$1" --size=1280x800 --capture-script=none 2>&1 | grep -v '^SHADER'; }
smoke() { echo "SMOKE $1"; tools/godot_slot.sh ./run.sh --headless --script "tests/$1.gd" -- --map="$MUME_MAP" 2>&1 | grep -v '^SHADER' | tail -"${2:-25}"; }
echo "PYTHON on the branch"
python3 -m unittest tests.test_cave_joins tests.test_cave_shell tests.test_cave_shell_closed tests.test_cave_shell_census tests.test_cave_shell_ways tests.test_cave_shell_blocks tests.test_cave_owner_census tests.test_door_fit tests.test_bake_rules_page tests.test_step_folders 2>&1 | tail -60
for test in side_one_drawer_smoke instance_surround_smoke closed_bays_smoke hidden_house_side_smoke house_door_smoke cave_mouths_smoke town_sides_smoke side_kinds_smoke stairs_smoke door_leaf_fit_smoke scripts_compile_smoke architecture_smoke; do smoke "$test" 60; done
shot "$out/game"
echo "OLD SHELL CODE"; git checkout -q $base -- bake/cave_shell/mesh.py
python3 -m unittest tests.test_cave_joins 2>&1 | grep -E '^(FAIL|ERROR|Ran|OK|FAILED)'
git checkout -q HEAD -- bake/cave_shell/mesh.py
echo "OLD GAME CODE"; git checkout -q $base -- src
smoke side_one_drawer_smoke 60
shot "$out/today"
git checkout -q HEAD -- src
echo "TRIAL SHELL"
echo '["space:the-ancient-broken-road-2","space:goblin-town","space:front-entrance-of-a-tower","space:the-dungeons-of-tharbad","space:old-mine","space:moria"]' > "$out/shell/frames.json"
python3 -m bake.cave_shell.step --out "$out/shell" --frames "$out/shell/frames.json" --edges data/world/edges.json.gz --jobs 8 && python3 tools/cave_joins_patch.py data/world/cave_shell.bin "$out/shell/cave_shell.bin" && shot "$out/baked"
rm -f "$out/shell/cave_shell.bin"
smoke cave_mouths_smoke 25
git diff --stat
