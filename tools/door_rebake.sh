#!/usr/bin/env bash
# The door re-bake of a hand edit (FEAT.207 step 3; the user, 2026-11-09: a hand door edit re-bakes the touched doors at once, so the
# editor shows the baked look, never a client guess). Runs the edge bake's rooms mode (bake/steps/bake_edges.gd --rooms=...) through a
# Godot slot: the door and edge records of the faces touching those rooms, made by the same EdgeWays/EdgeTable code as the full bake,
# written as a patch to the machine's local layer (EdgeWays.PATCH_PATH, user://door_patch.json by default: never data/world) that the
# client lays over the kept data/world/edges.json.gz while its stamp (`base`) matches. The overlay of the hand edit is laid over the
# shipped layers (--overlay). The map editor runs this in the background on a save that changed a room's door fields (DoorRebake).
#
#   tools/door_rebake.sh --rooms=ID,ID,... [--map=MAP.xml] [--overlay=FILE] [--out=PATCH.json] [--base=EDGES.gz] [--sides=KEPT.json] [--dry-run]
#
# --dry-run prints the Godot command and exits 0. Exit 0 patch written, 1 the step failed, 2 usage, 75 no Godot slot came.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
rooms="" map="" overlay="" out="user://door_patch.json" base="" sides="data/world/sides.json" dry=0
for argument in "$@"; do
  case "$argument" in
    --rooms=*) rooms="${argument#--rooms=}" ;;
    --map=*) map="${argument#--map=}" ;;
    --overlay=*) overlay="${argument#--overlay=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --base=*) base="${argument#--base=}" ;;
    --sides=*) sides="${argument#--sides=}" ;;
    --dry-run) dry=1 ;;
    *) echo "door_rebake.sh: unknown argument $argument" >&2; exit 2 ;;
  esac
done
[[ -n "$rooms" ]] || { echo "door_rebake.sh: give --rooms=ID,ID,..." >&2; exit 2; }
[[ "$rooms" =~ ^[A-Za-z0-9_.:-]+(,[A-Za-z0-9_.:-]+)*$ ]] || { echo "door_rebake.sh: --rooms is a comma list of room ids, got '$rooms'" >&2; exit 2; }
if [[ -z "$map" ]]; then
  map="$(python3 tools/store_paths.py map 2>/dev/null)" || map=""
fi
if [[ -z "$overlay" && -f data/world_overlay.json ]]; then overlay="$PWD/data/world_overlay.json"; fi
cmd=(tools/godot_slot.sh ./run.sh --headless --script bake/steps/bake_edges.gd -- "--map=$map" "--rooms=$rooms" "--out=$out")
[[ -z "$overlay" ]] || cmd+=("--overlay=$overlay")
[[ -z "$base" ]] || cmd+=("--base=$base")
if (( dry )); then printf '%s\n' "${cmd[*]}"; exit 0; fi
[[ -f "$map" ]] || { echo "door_rebake.sh: no map at '$map' (--map=...)" >&2; exit 2; }
[[ -z "$overlay" || -f "$overlay" ]] || { echo "door_rebake.sh: no overlay at $overlay" >&2; exit 2; }
"${cmd[@]}" || exit $?
# The entrances' refit (FEAT.207 3d, FEAT.217): the kept plan's entrances of the patch's edges, re-fitted to the new door looks by P2.2's
#   python3 -m bake.side_compose refit --sides=KEPT --doors=PATCH.json --edges=K1,K2 --out=OUT.json
# (run from the repository root; KEPT is the kept sides.json, --sides=). OUT (records only: `relay` true means the frame's pieces stand as the
# last full bake laid them) is laid beside the patch as PATCH.refit.json, which the client reads (EdgeWays.refit_path(), lay_refit()).
# Without a kept sides.json (it is the bake's work file, not shipped) the refit is skipped and the doors keep their baked entrance looks.
patch="$out"
if [[ "$patch" == user://* ]]; then
  name="$(sed -n 's/^config\/name="\(.*\)"/\1/p' project.godot | head -1)"
  patch="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/$name/${patch#user://}"
fi
[[ -f "$patch" ]] || exit 0
if [[ ! -f "$sides" ]]; then
  echo "door_rebake.sh: sides refit skipped: no kept sides.json at $sides (--sides=...)" >&2
  exit 0
fi
edges="$(python3 -I -c 'import json,sys; print(",".join(sorted(json.load(open(sys.argv[1])).get("edges", {}))))' "$patch")" || exit 1
[[ -n "$edges" ]] || exit 0
refit="${patch%.json}.refit.json"
python3 -m bake.side_compose refit "--sides=$sides" "--doors=$patch" "--edges=$edges" "--out=$refit" || exit 1
exit 0
