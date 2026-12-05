#!/usr/bin/env bash
# The edge step (borders design §1/§7, slice P1.1; FEAT.516, ADR 0257): python3 -m bake.transform_edges runs the producer
# (bake/steps/bake_edges.gd: EdgeWays once headless on the whole map, every side of every room one edge with its kind) through a Godot
# slot into a scratch file, puts the table into the piece store as pieces (read-on-write: the journal names what changed) and exports
# edges.json.gz from them, plus the producer's report (edges by kind, T0 as a report). No land bytes: it needs the map and the
# overlays alone and runs apart from the land bake. About 4-5 minutes.
#
#   tools/edges_bake.sh [--map=/path/to/adra.xml] [--out=FILE] [--report=FILE] [--people=FILE] [--facts=FILE --census=FILE --bake-input=FILE]
#
# --facts, --census, --bake-input: the bake facts of the producer's layout (story off, no land), written by the same Godot run (the
# release's step 3, bake/recipe.py inputs(): one Godot run per layout; bake_edges.gd write_facts()).
# --people: the people step's record (bake/transform_people.py; default data/world/people.json): who built each room, read through PlacePeople
# (the kits and arches follow it; O1 slice 2).
#
# Exit 0 written, 1 a rule (EdgeTable.problems) failed or the map did not load, 2 usage, 75 no Godot slot came.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
map="" report=() out="" people=() facts=()
for argument in "$@"; do
  case "$argument" in
    --map=*) map="${argument#--map=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --report=*) report=("$argument") ;;
    --people=*) people=("$argument") ;;
    --facts=*|--census=*|--bake-input=*) facts+=("$argument") ;;
    *) echo "edges_bake.sh: unknown argument $argument" >&2; exit 2 ;;
  esac
done
[[ -n "$map" ]] || map="$(python3 tools/store_paths.py map)"
[[ -f "$map" ]] || { echo "edges_bake.sh: no map at $map (--map=...)" >&2; exit 2; }
exec python3 -m bake.transform_edges "--map=$map" "--out=${out:-$PWD/data/world/edges.json.gz}" "${report[@]}" "${people[@]}" "${facts[@]}"
