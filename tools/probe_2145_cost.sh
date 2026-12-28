#!/usr/bin/env bash
out="${1:?}"
cd "$(dirname "$0")/.."
mkdir -p "$out"
out="$(cd "$out" && pwd)"
source ./map.conf

run_x() {
  GODOT_SLOT_TIMEOUT=1200 tools/xvfb.sh -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY tools/godot_slot.sh ./run.sh --display-driver x11 --resolution 1920x1080 "$@"
}

cost() {
  local name="$1" old="$2"; shift 2
  mkdir -p "$out/$name"
  if [[ -n "$old" ]]; then export PROBE_2145_OLD=1; else unset PROBE_2145_OLD; fi
  run_x --script res://tools/frame_cost_probe.gd -- --map="$MUME_MAP" --rooms=3885,3894,8048 --settle=5 --measure=6 \
    --only=base,sun_shadow_off --shot="$out/$name" "$@" > "$out/$name.log" 2>&1
  echo "PROBE2145 cost $name exit $?"
  grep -E '^FC (adapter|place|room=|delta)' "$out/$name.log"
  unset PROBE_2145_OLD
}

for round in 1 2; do
  cost "old-street-$round" 1 --fps
  cost "new-street-$round" "" --fps
  cost "old-over-$round" 1
  cost "new-over-$round" ""
done

fixed() {
  local name="$1"; shift
  tools/batch_captures.sh "$out/$name" fp --views=none "$@" > "$out/$name.log" 2>&1
  echo "PROBE2145 fixed $name exit $? shots $(ls "$out/$name"/*.png 2>/dev/null | wc -l)"
}
for found in unfound found; do
  fixed "8033-$found" '#hour 13' "#discovery $found" '#view u8031:8031:eyes:0' '#view s180:8033:eyes:180' \
    '#view s90:8033:eyes:90' '#view s270:8033:eyes:270' '#view s0:8033:eyes:0'
done
fixed 8048 '#hour 12.5' '#weather clear' '#view cleric:8047:eyes:0:0' '#view mage:8048:eyes:0:0' '#view above:8048:orbit:12.6:0.95:60'

mkdir -p "$out/played"
printf '%s\n' '#hour 13' '#discovery unfound' '#goto 8031' '#cam eyes 0' '#wait settled 600' \
  '#goto 8033' '#cam eyes 180' '#wait frames 3000' '#cam eyes 90' '#wait frames 600' \
  '#cam eyes 270' '#wait frames 600' '#cam eyes 0' '#wait frames 600' '#echo SURVIVED' '#quit' > "$out/played/capture-script.txt"
run_x --script tools/capture_console.gd -- --map="$MUME_MAP" --out="$out/played" --size=1280x800 \
  --capture-script="$out/played/capture-script.txt" > "$out/played.log" 2>&1
echo "PROBE2145 played exit $? survived $(grep -c SURVIVED "$out/played.log")"
