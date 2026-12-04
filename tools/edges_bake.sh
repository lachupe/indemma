#!/usr/bin/env bash
# The edge bake (borders design §1/§7, slice P1.1): EdgeWays run once headless on the map (bake/steps/bake_edges.gd), every side of
# every room one edge with its kind, written to data/world/edges.json.gz, plus the report (edges by kind, T0 as a report).
# No land bytes: it needs the map and the overlays alone and runs apart from the land bake. About a minute.
#
#   tools/edges_bake.sh [--map=/path/to/adra.xml] [--out=FILE] [--report=FILE] [--people=FILE]
#
# --people: the people step's record (bake/folk.py write; default data/world/people.json): who built each room, read through PlacePeople
# (the kits and arches follow it; O1 slice 2).
#
# Exit 0 written, 1 a rule (EdgeTable.problems) failed or the map did not load, 2 usage, 75 no Godot slot came.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
map="" report=() out="" people=()
for argument in "$@"; do
  case "$argument" in
    --map=*) map="${argument#--map=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --report=*) report=("$argument") ;;
    --people=*) people=("$argument") ;;
    *) echo "edges_bake.sh: unknown argument $argument" >&2; exit 2 ;;
  esac
done
[[ -n "$map" ]] || map="$(python3 tools/store_paths.py map)"
[[ -f "$map" ]] || { echo "edges_bake.sh: no map at $map (--map=...)" >&2; exit 2; }
exec tools/godot_slot.sh ./run.sh --headless --script bake/steps/bake_edges.gd -- "--map=$map" "--out=${out:-$PWD/data/world/edges.json.gz}" "${report[@]}" "${people[@]}"
