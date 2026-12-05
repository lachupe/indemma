#!/usr/bin/env bash
# The door re-bake of a hand edit (FEAT.207 step 3; the user, 2026-11-09: a hand door edit re-bakes the touched doors at once, so the
# editor shows the baked look, never a client guess). Runs the edge step's producer (bake/steps/bake_edges.gd) whole, through a Godot
# slot, with the hand edit's overlay laid over the shipped layers (--overlay), into a scratch file; then bake/edge_patch.py marks it as the land bake marks the kept file (gem fronts) and writes the
# patch: every face whose edge or door differs from the kept edges file (--base, data/world/edges.json.gz by default; its coarse marks
# ignored), so it is exact by construction, also where a room moved (FEAT.516, ADR 0257 D8: a difference of two tables, no declared
# reach). The patch goes to the machine's local layer (EdgeWays.PATCH_PATH, user://door_patch.json by default: never data/world), which
# the client lays over the kept file while its stamp (`base`, the sha256 of that file) matches. It does not touch the piece store (a
# hand overlay is not the checkout's state). The props editor runs this in the background on a save that changed a room's door
# fields (DoorRebake). About 4 minutes (the whole map).
#
#   tools/door_rebake.sh --rooms=ID,ID,... [--map=MAP.xml] [--overlay=FILE] [--out=PATCH.json] [--base=EDGES.gz] [--sides=KEPT.json] [--dry-run]
#
# --rooms names the edit's rooms in the patch (`rooms`). --dry-run prints the two commands (Godot, the patch) and exits 0. Exit 0 patch written, 1 the step failed, 2 usage, 75 no Godot slot came.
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
[[ -n "$base" ]] || base="$PWD/data/world/edges.json.gz"
patch="$out"
if [[ "$patch" == user://* ]]; then
  name="$(sed -n 's/^config\/name="\(.*\)"/\1/p' project.godot | head -1)"
  patch="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/$name/${patch#user://}"
fi
emit="$SCRATCH/edge_emit/door-$$.json.gz"
cmd=(tools/godot_slot.sh ./run.sh --headless --script bake/steps/bake_edges.gd -- "--map=$map" "--emit=$emit")
[[ -z "$overlay" ]] || cmd+=("--overlay=$overlay")
cmd_patch=(python3 -m bake.edge_patch "$base" "$emit" "$patch" "--rooms=$rooms" "--map=$map")
if (( dry )); then printf '%s\n' "${cmd[*]}" "${cmd_patch[*]}"; exit 0; fi
[[ -f "$map" ]] || { echo "door_rebake.sh: no map at '$map' (--map=...)" >&2; exit 2; }
[[ -z "$overlay" || -f "$overlay" ]] || { echo "door_rebake.sh: no overlay at $overlay" >&2; exit 2; }
[[ -f "$base" ]] || { echo "door_rebake.sh: no kept edges file at $base (--base=...)" >&2; exit 2; }
mkdir -p "$(dirname "$emit")" "$(dirname "$patch")" || exit 1
trap 'rm -f "$emit"' EXIT
"${cmd[@]}" || exit $?
"${cmd_patch[@]}" || exit 1
# The entrances' refit (FEAT.207 3d, FEAT.217): the kept plan's entrances of the patch's edges, re-fitted to the new door looks by P2.2's
#   python3 -m bake.side_compose refit --sides=KEPT --doors=PATCH.json --edges=K1,K2 --out=OUT.json
# (run from the repository root; KEPT is the kept sides.json, --sides=). OUT (records only: `relay` true means the frame's pieces stand as the
# last full bake laid them) is laid beside the patch as PATCH.refit.json, which the client reads (EdgeWays.refit_path(), lay_refit()).
# Without a kept sides.json (it is the bake's work file, not shipped) the refit is skipped and the doors keep their baked entrance looks.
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
