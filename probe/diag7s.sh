#!/usr/bin/env bash
out="$1"
export PATH=/workspace/trial-bin:/workspace/venv/bin:$PATH GODOT_SLOTS=4 WORKTREE_READY_SKIP=1 GODOT_SILENCE_ROOT_WARNING=1
export CMAKE_PREFIX_PATH=/workspace/qt BAKE_LOCK=/workspace/storage/bake.lock MUME_BAKE_STORE=/workspace/scratch/joint-1228j-store/pieces.sqlite
run=/workspace/out/runs/fix-bugfixing-bake-1228j-1229-022857-1809889
kept=/workspace/scratch/manual/fix-bugfixing-bake-1228j/general/bake-failed/20261229-024701-world
python3 -m bake.far.far_levels --machine || exit 1
cp "$run/found.refreshed.json" data/overlays/found.json
cp "$run/readings_sides.refreshed.json" data/overlays/readings_sides.json
cp "$run"/plots/*.json data/house_kit/plots/
cat >> bake/side_pieces/side_one_wall.py <<'PY'


_diag_failing = failing


def failing(meshes, faces):
    import json
    import sys
    why = _diag_failing(meshes, faces)
    if why:
        print("T11-DIAG", why, json.dumps(faces, default=str), json.dumps(sorted(meshes)), file=sys.stderr, flush=True)
    return why
PY
mkdir -p "$out/7s-out"
python3 -m bake.side_pieces.side_pieces --map="$PWD/data/map" --in="$kept/7s/in" --out="$out/7s-out" > "$out/step.log" 2>&1
echo "diag: step exit $?"
grep -n "T11\|1 in frames\|Traceback\|Error" "$out/step.log" | cut -c1-3000
rm -rf "$out/7s-out"
while read -r f; do rm -f "data/house_kit/plots/$(basename "$f")"; done < <(ls "$run"/plots/*.json)
git checkout -q -- bake/side_pieces/side_one_wall.py data/overlays/found.json data/overlays/readings_sides.json
git status --short | head
