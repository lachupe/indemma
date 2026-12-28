#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
out="$1"
mkdir -p "$out"
tests=(face_opening_smoke outdoor_ways_rule_smoke)
tests/run_all.sh --out="$out/green" "${tests[@]}"
TEST_TIMEOUT=900 tests/run_all.sh --out="$out/probe" passage_shadow_probe_smoke
log="$(find "$out/probe" -name 'passage_shadow_probe_smoke.log' | head -1)"
grep -E '^(WAYS|DONE|SUM|GATHER|PICK)|WAY 11118|^RAY|SCRIPT ERROR' "$log"
views=('#view a-111187-n:111187:eyes:0' '#view b-111188-n:111188:eyes:0')
degrees=(270 0 90 180)
while read -r _ kind room side; do
  name=c-other
  [[ $kind == hidden ]] && name=d-wall
  views+=("#view $name:$room:eyes:${degrees[$side]}")
done < <(grep '^PICK' "$log")
views+=('#doors shut' '#view e-111187-n-shut:111187:eyes:0' '#view f-111188-n-shut:111188:eyes:0')
printf '%s\n' "${views[@]}"
shoot() {
  tools/batch_captures.sh "$out/$1" fp --views=none '#hour 13' '#discovery unfound' '#doors open' "${views[@]}"
}
shoot after
git checkout -q 3d310cc70b -- src/runtime/rooms/map_room_view.gd || exit 1
shoot before
tests/run_all.sh --out="$out/red" "${tests[@]}"
git checkout -q HEAD -- src/runtime/rooms/map_room_view.gd
