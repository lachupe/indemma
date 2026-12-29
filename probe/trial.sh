#!/usr/bin/env bash
out="$1" probe="$2"
export PATH=/workspace/trial-bin:/workspace/venv/bin:$PATH GODOT_SLOTS=4 WORKTREE_READY_SKIP=1 GODOT_SILENCE_ROOT_WARNING=1
export CMAKE_PREFIX_PATH=/workspace/qt BAKE_LOCK=/workspace/storage/bake.lock MUME_BAKE_STORE=/workspace/scratch/joint-1228j-store/pieces.sqlite
mkdir -p "$(dirname "$MUME_BAKE_STORE")"
say() { echo "trial: $(date +%H:%M:%S) $*"; }
say "started at $(git rev-parse HEAD)"
python3 -m bake.far.far_levels --machine || exit 1
say "model doors"
python3 tools/model_doors.py > "$out/model_doors.log" 2>&1
code=$?
say "model doors exit $code"; head -n 2 "$out/model_doors.log"
(( code == 0 )) || exit "$code"
git diff --stat -- data/model_doors.json data/model_skins.json
cp data/model_doors.json data/model_skins.json "$out/"
if ! python3 -m bake.layout_py.found_fresh --map="$PWD/data/map"; then
  say "found refresh"
  tools/found_refresh.sh --map="$PWD/data/map" > "$out/found_refresh.log" 2>&1
  code=$?
  say "found refresh exit $code"; tail -n 8 "$out/found_refresh.log"
  (( code == 0 )) || exit "$code"
  git diff --stat -- data/overlays/found.json
  cp data/overlays/found.json "$out/found.refreshed.json"
  say "sides layer"
  python3 tools/readings_sides.py --map="$PWD/data/map" > "$out/readings_sides.log" 2>&1 || exit 1
  cp data/overlays/readings_sides.json "$out/readings_sides.refreshed.json"
  git diff --stat -- data/overlays/readings_sides.json
  python3 -m bake.layout_py.found_fresh --map="$PWD/data/map" || exit 1
fi
say "found_fresh ok"
resume=()
for attempt in 1 2 3 4 5 6; do
  say "bake attempt $attempt"
  bake/release.sh --run --out="$out/world" --no-verify "${resume[@]}" 2>&1 | tee "$out/release.log"
  code=${PIPESTATUS[0]}
  say "bake exit $code"
  (( code )) || break
  names="$(sed -n 's/.*NoPlot: no plot house of [0-9]* designs: python3 -m tools.house_lab.plot_houses //p' "$out/release.log" | tail -n 1)"
  kept="$(sed -n 's/.*continue it: .*--resume=\(.*\)$/\1/p' "$out/release.log" | tail -n 1)"
  cp "$out/release.log" "$out/release.$attempt.log"
  [[ -n "$names" && -n "$kept" ]] || exit "$code"
  say "building missing plot designs: $names"
  python3 -m tools.house_lab.plot_houses $names || exit 1
  mkdir -p "$out/plots"
  for name in $names; do cp "data/house_kit/plots/$name.json" "$out/plots/"; printf '%s\n' "$name" >> "$out/plots.names"; done
  resume=("--resume=$kept")
done
(( code == 0 )) || exit "$code"
say "smokes on the trial world"
MUME_WORLD_FINE="$out/world" tests/run_all.sh "--out=$out/tests" --no-cache side_draw_smoke face_rows_smoke warm_kinds_smoke ceilings_smoke
say "smokes exit $?"
say "warm list"
MUME_WORLD_FINE="$out/world" tools/warm_kinds.sh > "$out/warm_kinds.log" 2>&1
say "warm list exit $?"; tail -n 8 "$out/warm_kinds.log"
cp data/render/warm_kinds.json "$out/warm_kinds.json"
git diff --stat -- data/render/warm_kinds.json
git diff -- data/render/warm_kinds.json > "$out/warm_kinds.diff"
git checkout -q -- data/render/warm_kinds.json
say "posts and joints"
kept="$(sed -n 's/^release bake: the finished run is kept in \(.*\); restart any step.*/\1/p' "$out/release.log" | tail -n 1)"
say "kept run $kept"
mkdir -p "$out/in" "$out/count"
for name in "$out"/world/* "$kept"/7s/in/*; do ln -sfn "$(realpath "$name")" "$out/in/$(basename "$name")"; done
ls "$kept/7s/in"
DRY_WORLD="$out/in" python3 "$probe/dry_posts.py" "$out/count" > "$out/count.log" 2>&1
say "count exit $?"
cat "$out/count/joints.txt"
python3 -I "$probe/analyze_posts.py" "$out/count/posts.jsonl" > "$out/posts.txt" 2>&1
grep -v '^  ' "$out/posts.txt" | head -n 14
rm -rf "$out/in" "$out/count/frames" "$out/count/world"
say "pictures"
MUME_WORLD_FINE="$out/world" timeout 900 tools/batch_captures.sh "$out/pics" fp --views=none '#hour 13' '#doors shut' \
  '#view farm-eyes:588209:eyes:270' '#view farm-orbit:588209:orbit:45:50:30' \
  '#view grass-115023:115023:eyes:0' '#view grass-4748:4748:eyes:0' > "$out/pics.log" 2>&1
say "pictures exit $?"; ls "$out/pics"
if [[ -f "$out/plots.names" ]]; then
  say "rooms of the built designs"
  while read -r name; do grep -rlF "$name" "$out/world" | head -n 5; done < "$out/plots.names"
  while read -r name; do rm -f "data/house_kit/plots/$name.json"; done < "$out/plots.names"
fi
git checkout -q -- data/overlays/found.json data/overlays/readings_sides.json data/model_doors.json data/model_skins.json
say "done"
