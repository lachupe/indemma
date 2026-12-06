#!/usr/bin/env bash
# The place readings' batch check and landing steps (archive: tasks/place-readings/APPLY-PLAN.md (git tag docs-archive-2026-10-21), "At every batch").
#
#   tools/place_readings_land.sh --map=/path/to/adra.xml            a session's check before it hands a batch over
#   tools/place_readings_land.sh --map=/path/to/adra.xml --refresh  the found layer's owner, at the merge
#
# Without --refresh nothing tracked is written: (1) data/overlays/readings_places.json is what tools/readings_places.py
# writes from the accept list; (2) the found refresh's dry run explains every entry (tools/found_refresh.sh --dry-run);
# (3) every stored place reading still checks against the found layer the dry run would write (.found/found.next.json):
# a line that makes the rules find a place without one of its rooms fails here ("is no room of the place"), and its row
# is to leave the accept list. On 2026-10-08 the Half-flooded Cavern's sky took the room out of Below the Cliff Wall.
#
# With --refresh: the refresh itself (data/overlays/found.json is written; commit it by name), then each stored
# reading's bundle_hash restamped where its check still passes (a bundle carries what the rules find, so every batch
# changes some hashes: tools/place_reading.py restamp), then tests.test_place_reading.
# Exit 0 when every step passed, else the first failing step's code; 75 when no Godot slot came (run it again).
set -uo pipefail
cd "$(dirname "$0")/.."
map="" refresh=0
for argument in "$@"; do
  case "$argument" in
    --map=*) map="${argument#--map=}" ;;
    --refresh) refresh=1 ;;
    *) echo "place_readings_land.sh: unknown argument $argument" >&2; exit 2 ;;
  esac
done
[[ -n "$map" && -f "$map/map.txt" ]] || { echo "place_readings_land.sh: --map=<the map seed> is needed" >&2; exit 2; }
export MUME_MAP="$map"
python3 tools/readings_places.py --check >/dev/null || { echo "place_readings_land: the layer is not what the tool writes" >&2; exit 1; }
if [[ "$refresh" == 0 ]]; then
  tools/found_refresh.sh --map="$map" --dry-run | grep -E "^found (run: the diff|refresh: a dry run)|UNEXPLAINED" ; code=${PIPESTATUS[0]}
  [[ "$code" == 0 ]] || { echo "place_readings_land: the refresh's dry run did not pass (exit $code)" >&2; exit "$code"; }
  python3 tools/place_reading.py restamp --list --map="$map" --found=.found/found.next.json | grep -E "^FAILS|^restamp:" ; code=${PIPESTATUS[0]}
  [[ "$code" == 0 ]] || { echo "place_readings_land: a reading fails against the found layer this batch would make; take its rows out of the accept list" >&2; exit 1; }
  echo "place_readings_land: the batch holds (dry run; nothing written)"
  exit 0
fi
tools/found_refresh.sh --map="$map" || exit $?
python3 tools/place_reading.py restamp --map="$map" || { echo "place_readings_land: a reading fails its check after the refresh" >&2; exit 1; }
python3 -m unittest tests.test_place_reading 2>&1 | tail -n 3
exit "${PIPESTATUS[0]}"
