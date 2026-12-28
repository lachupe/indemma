#!/usr/bin/env bash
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
  python3 tools/place_reading.py recheck --map="$map" --found=.found/found.next.json | grep -E "^FAILS|^recheck:" ; code=${PIPESTATUS[0]}
  [[ "$code" == 0 ]] || { echo "place_readings_land: a reading fails against the found layer this batch would make; take its rows out of the accept list" >&2; exit 1; }
  echo "place_readings_land: the batch holds (dry run; nothing written)"
  exit 0
fi
tools/found_refresh.sh --map="$map" || exit $?
python3 tools/place_reading.py recheck --map="$map" || { echo "place_readings_land: a reading fails its check after the refresh" >&2; exit 1; }
python3 -m unittest tests.test_place_reading 2>&1 | tail -n 3
exit "${PIPESTATUS[0]}"
