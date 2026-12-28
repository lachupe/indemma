#!/usr/bin/env bash
out="${1:?}"
cd "$(dirname "$0")/.."
mkdir -p "$out"
out="$(cd "$out" && pwd)"

fixed() {
  local name="$1" mode="$2"; shift 2
  PROBE_2145="$mode" tools/batch_captures.sh "$out/$name" fp --views=none "$@" > "$out/$name.log" 2>&1
  echo "PROBE2145 variant $name exit $? shots $(ls "$out/$name"/*.png 2>/dev/null | wc -l)"
}

played() {
  local name="$1" mode="$2"
  source ./map.conf
  mkdir -p "$out/$name"
  printf '%s\n' '#hour 13' '#discovery unfound' '#goto 8031' '#cam eyes 0' '#wait settled 600' \
    '#goto 8033' '#cam eyes 180' '#wait frames 3000' '#cam eyes 90' '#wait frames 600' \
    '#cam eyes 270' '#wait frames 600' '#cam eyes 0' '#wait frames 600' '#echo SURVIVED' '#quit' > "$out/$name/capture-script.txt"
  PROBE_2145="$mode" GODOT_SLOT_TIMEOUT=900 tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY \
    tools/godot_slot.sh ./run.sh --display-driver x11 --script tools/capture_console.gd -- \
    --map="$MUME_MAP" --out="$out/$name" --size=1280x800 --capture-script="$out/$name/capture-script.txt" > "$out/$name.log" 2>&1
  echo "PROBE2145 variant $name exit $? survived $(grep -c SURVIVED "$out/$name.log")"
}

v8033=('#hour 13' '#discovery unfound' '#view u8031:8031:eyes:0' '#view u8033:8033:eyes:180')
v8048=('#hour 12.5' '#weather clear' '#view cleric:8047:eyes:0:0' '#view mage:8048:eyes:0:0' '#view above:8048:orbit:12.6:0.95:60')

fixed asis-8033 "" "${v8033[@]}"
for i in 1 2 3; do fixed "noshadow-8033-$i" noshadow "${v8033[@]}"; done
played played-asis ""
played played-noshadow noshadow
fixed asis-8048 "" "${v8048[@]}"
fixed noshadow-8048 noshadow "${v8048[@]}"
grep -h 'PROBE2145 short' "$out"/*.log | sort | uniq -c > "$out/short-meshes.txt"
head -60 "$out/short-meshes.txt"
