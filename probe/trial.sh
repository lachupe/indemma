#!/usr/bin/env bash
out="$1"
export PATH=/workspace/trial-bin:/workspace/venv/bin:$PATH GODOT_SLOTS=4 WORKTREE_READY_SKIP=1 GODOT_SILENCE_ROOT_WARNING=1
export CMAKE_PREFIX_PATH=/workspace/qt BAKE_LOCK=/workspace/storage/bake.lock MUME_BAKE_STORE=/workspace/scratch/fix-2151-store3/pieces.sqlite
mkdir -p "$(dirname "$MUME_BAKE_STORE")"
say() { echo "trial: $(date +%H:%M:%S) $*"; }
restore() { git checkout -q -- bake/inputs/landform_facts.py data/overlays/found.json data/overlays/readings_sides.json; }
trap restore EXIT
say "started at $(git rev-parse HEAD)"
python3 -m bake.far.far_levels --machine || exit 1
if ! python3 -m bake.layout_py.found_fresh --map="$PWD/data/map"; then
  say "found refresh"
  tools/found_refresh.sh --map="$PWD/data/map" > "$out/found_refresh.log" 2>&1 || { say "found refresh failed"; exit 1; }
fi
kept=()
land() {
  local name="$1" attempt code names last
  python3 tools/readings_sides.py --map="$PWD/data/map" > "$out/$name.readings_sides.log" 2>&1 || { say "$name: sides layer failed"; return 1; }
  git diff --stat -- data/overlays/readings_sides.json
  for attempt in 1 2 3 4; do
    say "$name: land run $attempt ${kept[*]}"
    bake/release.sh --run --out="$out/world-$name" "${kept[@]}" > "$out/$name.release.log" 2>&1
    code=$?
    say "$name: exit $code"
    last="$(sed -n -e 's/.*the finished run is kept in \(.*\); restart any step.*/\1/p' -e 's/.*continue it: .*--resume=\(.*\)$/\1/p' "$out/$name.release.log" | tail -n 1)"
    [[ -z "$last" ]] || kept=("--resume=$last")
    for log in "$last"/5/step.log "$last"/7y/step.log; do
      [[ ! -f "$log" ]] || cp "$log" "$out/$name.step$(basename "$(dirname "$log")").log"
    done
    names="$(sed -n 's/.*NoPlot: no plot house of [0-9]* designs: python3 -m tools.house_lab.plot_houses //p' "$out/$name.release.log" | tail -n 1)"
    [[ -n "$names" && -n "$last" ]] || break
    say "building missing plot designs: $names"
    python3 -m tools.house_lab.plot_houses $names || return 1
  done
  tail -n 15 "$out/$name.release.log"
  grep -h '^P2151' "$out/$name.step5.log" "$out/$name.step7y.log" > "$out/$name.p2151.txt" 2>/dev/null
  say "$name: $(wc -l < "$out/$name.p2151.txt") probe lines"
  local h; h="$(find "$out/world-$name" "$last"/5h -name heights.json 2>/dev/null | head -n 1)"
  [[ -z "$h" ]] || gzip -c "$h" > "$out/$name.heights.json.gz"
  cp "$out/$name.step5.log" "$out/$name.step5.full.log" 2>/dev/null
  local seats; for seats in $(find "$out/world-$name" "$last" data/world -name mouth_seats.json 2>/dev/null | head -n 3); do cp "$seats" "$out/$name.seats.$(echo "$seats" | md5sum | cut -c1-6).json"; echo "$seats" >> "$out/$name.seats.txt"; done
  rm -rf "$out/world-$name"
}
land rule
cp probe/landform_facts.main bake/inputs/landform_facts.py
land main
say "done"
