#!/usr/bin/env bash
set -uo pipefail
: "${OUT:?the folder for the results}" "${VIEWS:?the capture console lines}"
mode="${1:?new or old}"
source ./map.conf
mkdir -p "$OUT"

capture() {
  local dir="$OUT/$1" count code
  mkdir -p "$dir"
  count="$(grep -c '^#view ' "$VIEWS")"
  STAGGER=0 tools/godot_slot.sh tools/headless_gpu_run.sh --out="$dir/run" --method=forward_plus --gpu=auto --size=1280x800 --done='^Capture console: done' \
    --timeout=$(( 600 + 90 * count )) -- --fixed-fps 30 --script res://tools/capture_console.gd -- --map="$MUME_MAP" --out="$dir" --size=1280x800 --capture-script="$VIEWS"
  code=$?
  echo "land_first_tiles: $1 capture exit $code, $(ls "$dir"/*.png 2>/dev/null | wc -l) pictures of $count"
  echo "land_first_tiles: $1 frame and GPU times (30 frames each)"
  grep -h '^Capture: ' "$dir/run/godot.log" 2>/dev/null | grep -E 'gpu_ms|"text"|"error"'
  echo "land_first_tiles: $1 errors in the log"
  grep -nE 'ERROR|SCRIPT ERROR|shader' -i "$dir"/run/godot*.log 2>/dev/null | head -200
  echo "land_first_tiles: $1 error lines: $(cat "$dir"/run/godot*.log 2>/dev/null | grep -ciE 'ERROR|SCRIPT ERROR|shader')"
}

if [[ "$mode" == new ]]; then
  : "${KEPT:?the kept bake run}" "${STORE:?the pieces store of the bake}" "${DDS:?the folder of land_look.dds and land_slope.dds}"
  trap 'rm -f assets/floors/land_look.dds* assets/floors/land_slope.dds* data/world/land_place.*.bin' EXIT
  git rev-parse HEAD
  python3 tools/land_place_trial.py --in "$KEPT/8f/in" --store "$STORE" --work "$OUT/work" --out "$OUT/place" --tiles "$(python3 tools/land_first_tiles.py tiles)" --without-secret-pairs
  code=$?
  rm -f "$OUT/work/pieces.sqlite"
  (( code == 0 )) || exit 3
  rm -f assets/floors/land_look.dds assets/floors/land_slope.dds
  cp "$DDS/land_look.dds" "$DDS/land_slope.dds" assets/floors/ || exit 4
  ./run.sh --headless --import > "$OUT/import.log" 2>&1
  echo "land_first_tiles: import exit $?"
  grep -nE 'ERROR|SCRIPT ERROR|shader' -i "$OUT/import.log" | head -50
  rm -f data/world/land_place.?.bin
  cp "$OUT"/place/land_place.?.bin data/world/ || exit 5
  ls -la data/world/land_place.?.bin assets/floors/land_look.dds assets/floors/land_slope.dds
  capture new
else
  git rev-parse HEAD
  if [[ -n "${PATCH:-}" ]]; then
    git apply "$PATCH" && echo "land_first_tiles: the #atlas verb applied" || echo "land_first_tiles: THE #ATLAS VERB DID NOT APPLY: the map views of this run fail"
  fi
  trap 'git checkout -q -- tools' EXIT
  capture old
fi
