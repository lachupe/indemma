#!/usr/bin/env bash
# The one runner of room prints (FIX.791 step 5; the tied feed, FEAT of "the verification feed" slice 1): the rooms as built
# (tools/room_fingerprint.gd --rooms, one headless Godot through tools/godot_slot.sh), then each room's baked sides from
# side_pieces.bin (tools/room_changes.py sides: a world layer the room build alone does not see; a sides-only fix was judged
# unchanged, MAPEDIT.1322 on recs2).
#
#   tools/room_prints.sh ROOMS OUT [WORLD_DIR]
#
# ROOMS comma-joined MMapper ids; OUT the print file (JSON, room -> lines). WORLD_DIR: a bake folder other than data/world
# (a trial bake's OUT, a kept world pack): read through MUME_WORLD_FINE (src/shared/map/bake_folder.gd) and its own
# side_pieces.bin. Used by tools/land_package.sh (before and after a package), tools/room_changes.py trial and backfill.
# Exit: the Godot's or the sides step's code (nonzero: no usable print).
set -uo pipefail
cd "$(dirname "$0")/.."
[[ $# -ge 2 ]] || { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 5; }
rooms="$1" out="$2" world="${3:-}"
env_args=()
bin="data/world/side_pieces.bin"
if [[ -n "$world" ]]; then
  [[ -d "$world" ]] || { echo "room_prints.sh: no world folder $world" >&2; exit 5; }
  env_args=("MUME_WORLD_FINE=$world")
  bin="$world/side_pieces.bin"
fi
env "${env_args[@]+"${env_args[@]}"}" tools/godot_slot.sh ./run.sh --headless --no-header --script tools/room_fingerprint.gd -- \
  "--map=$(python3 tools/store_paths.py map)" "--rooms=$rooms" "--out=$out" || exit $?
python3 tools/room_changes.py sides "--print=$out" "--bin=$bin"
