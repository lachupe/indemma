#!/usr/bin/env bash
# The quick bake of the world beside data/world's release bake, for the height-field invariant checks run on both bake
# modes (docs/tasks/archive/height-field/tests.md; the surface's two solves, docs/tasks/archive/height-field/surface-bake.md).
#
#   tools/height_quick_world.sh [--dir=DIR] [--force] [--check]
#
# DIR (default: $MUME_QUICK_WORLD, else the common git directory's height-quick-world/, shared by every worktree) gets
# the same bake as data/world's stage 1 (bake/recipe.py: the inputs, then `world_bake.py --settle --census --story-passes 3`)
# with `--surface quick` instead of release, and the release's last stage, planes and faces over the whole map
# (`--planes-faces=all`, as data/world's release bake since 2026-10-20: the land both modes ship is the stage's, so they agree). It is made again only when its stamp differs: bake/shared/manifest.py's
# key over every bake input, the code of the Python steps (BAKE.2) and the map, and for the Godot steps the outputs they made (manifest.stamp_code(): the sums data/world/manifest.json records; the outputs themselves would need Godot run inside the stamp), with data/world/heights.json (the release's
# floors: a rebake of data/world changes it). --check only says whether DIR
# is current (exit 0) or not (exit 1); --force bakes whatever the stamp. About 10 minutes at full speed (the bake 3:10,
# the stage 5:30).
#
# The tests read DIR through test_support.gd's `--bake=quick` (MUME_WORLD_FINE=DIR: every bake file from DIR, a complete
# bake as world_bake.py --out writes it; BakeFolder, a bake is one folder). Exit 0 when DIR is
# current at the end, 1 when a step failed (its log is named), 5 for a usage error.
set -uo pipefail
cd "$(dirname "$0")/.."
source ./map.conf
source tools/machine.sh
dir="${MUME_QUICK_WORLD:-$(python3 tools/store_paths.py common)/height-quick-world}"
force=0 check=0
for argument in "$@"; do
  case "$argument" in
    --dir=*) dir="${argument#--dir=}" ;;
    --force) force=1 ;;
    --check) check=1 ;;
    *) echo "height_quick_world.sh: unknown argument $argument" >&2; exit 5 ;;
  esac
done
map="$MUME_MAP"
[[ -f "$map/map.txt" ]] || { echo "height_quick_world.sh: no map at $map (map.conf)" >&2; exit 1; }
[[ -f data/world/height_fine.bin ]] || { echo "height_quick_world.sh: data/world/height_fine.bin is missing (tools/store.sh pull)" >&2; exit 1; }
stamp="$(python3 -m bake.bake_inputs stamp --map "$map" --manifest data/world/manifest.json data/world/heights.json | cut -c1-16)"
[[ -n "$stamp" ]] || { echo "height_quick_world.sh: no stamp (bake/bake_inputs.py stamp failed)" >&2; exit 1; }
if (( ! force )) && [[ -f "$dir/quick.stamp" && "$(cat "$dir/quick.stamp")" == "$stamp" && -f "$dir/height_fine.bin" ]]; then
  echo "height_quick_world: $dir is current ($stamp)"
  exit 0
fi
if (( check )); then
  echo "height_quick_world: $dir is not current (run tools/height_quick_world.sh)"
  exit 1
fi
work="$dir.work"
rm -rf "$work"
mkdir -p "$work"
began=$(date +%s)
echo "height_quick_world: baking the quick surface into $dir (logs in $work)"
# The bake's inputs (recipe.py inputs, BAKE.7): the readings' facts map-wide, made anew into the work folder with every rebake (the
# stamp above covers the readings' code, so a changed reading rebakes the world; the file in data/world is not read, it may be
# stale), the people of every room (bake/inputs/folk.py, O1), then the story-off settle input and census, one Godot start (INDEMMA_HEIGHTS=off
# reads no heights.json: the unlifted layout), and the edge table.
mkdir -p "$work.try-logs"
for tag in 1m 1t 1r 2 2p 3l 3 4; do
  python3 -m bake.step_folders try "$tag" "--work=$work" "--map=$map" > "$work.try-logs/step$tag.try.log" 2>&1 \
    || { echo "height_quick_world: FAILED: step $tag ($work/$tag/step.log, $work.try-logs/step$tag.try.log)" >&2; exit 1; }
done
# The Arda inputs: the one resolver (tools/store_paths.py arda)
arda="$(python3 tools/store_paths.py arda)"
mapfile -t command < <(python3 bake/recipe.py command quick "--map=$map" "--arda=$arda" "--settle=$work/4/out/settle_input.json" \
  "--census=$work/4/out/census_storyoff.json" "--readings=$work/2/out/reading_facts.json" "--people=$work/2p/out/people.json" \
  "--edges=$work/3/out/edges.json.gz" "--front-stairs=$work/3l/out/front_stairs.json" "--pandora-match=$work/1m/out/pandora_match.json" \
  "--facts=$work/1t/out/terrain_facts.json" "--relief=$work/1r/out/relief.json" "--out=$work/world")
"${command[@]}" > "$work/bake.log" 2>&1 \
  || { echo "height_quick_world: FAILED: world_bake.py --surface quick ($work/bake.log)" >&2; exit 1; }
# The two bakes share the story: the rooms' floors are the release's, but for the few the rivers' drain after the solve
# lets down by its own amount in each mode (8 rooms, at most 0.34, on 2026-10-17). More, or more than 0.5, is a fault.
python3 - "$work/world/heights.json" data/world/heights.json <<'EOF' || { echo "height_quick_world: FAILED: the quick bake's floors are not the release's" >&2; exit 1; }
import json, sys
quick = json.load(open(sys.argv[1]))["rooms"]
release = json.load(open(sys.argv[2]))["rooms"]
differ = sorted(((abs(float(quick[key]["floor"]) - float(release[key]["floor"])) if key in quick else 99.0, key) for key in release), reverse=True)
differ = [(round(d, 3), key) for d, key in differ if d > 0.001]
print("height_quick_world: %d rooms, %d floors differ from the release's: %s" % (len(release), len(differ), differ[:10]))
sys.exit(1 if len(differ) > 50 or (differ and differ[0][0] > 0.5) or len(quick) != len(release) else 0)
EOF
cp "$work/4/out/settle_input.json" "$work/4/out/census_storyoff.json" "$work/world/"
mv "$work"/*.log "$work.try-logs"/*.log "$work/world/"
rmdir "$work.try-logs"
chmod -R u+w "$work"
find "$work" -mindepth 1 -maxdepth 1 ! -name world -exec rm -rf {} +
rm -rf "$dir"
mv "$work/world" "$dir"
rmdir "$work" 2>/dev/null
echo "$stamp" > "$dir/quick.stamp"
echo "height_quick_world: done in $(( $(date +%s) - began )) s: $dir ($stamp)"
