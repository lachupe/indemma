#!/usr/bin/env bash
source ./map.conf
out="$1"; mkdir -p "$out/files" "$out/today" "$out/new"
echo "HEAD $(git rev-parse HEAD)"
cp assets/house_parts/dwarven/{causeway,white-rock}*.import src/runtime/rooms/chasm_well.gd.uid src/shared/rooms/bridge_catalogue.gd.uid "$out/files/"
shot() { GODOT_SLOT_TIMEOUT=2400 CAUSEWAY_TRIAL="$1" tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 --fixed-fps 30 --script tools/causeway_view.gd -- --map="$MUME_MAP" --out="$2" --size=1280x800 --capture-script=none; }
shot 1 "$out/new"
shot 0 "$out/today"
for test in scripts_compile_smoke bridge_placeholders_smoke dry_bridge_floor_smoke architecture_smoke stand_ins_smoke cave_mouths_smoke chasm_smoke lighting_smoke prop_floor_clear_smoke meshy_looks_smoke; do
  echo "SMOKE $test"; tools/godot_slot.sh ./run.sh --headless --script "tests/$test.gd" -- --map="$MUME_MAP" 2>&1 | tail -25
done
cp data/render/model_stand_ins.json "$out/files/before.json"
tools/godot_slot.sh ./run.sh --headless --script tools/model_stand_ins.gd 2>&1 | tail -3
cp data/render/model_stand_ins.json "$out/files/"
git diff --stat
