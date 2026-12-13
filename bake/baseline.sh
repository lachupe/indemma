#!/usr/bin/env bash
# The bake's behaviour baseline (docs/tasks/optimize/B0.md): frozen Godot inputs, two tiers of tools/world_bake.py run on
# them, and a byte-for-byte comparison with a stored reference, so that a refactor of the Python bake (B1-B8 of
# docs/tasks/optimize/PLAN.md) can show it changes nothing.
#
#   bake/baseline.sh freeze [--force]     the frozen inputs, once, into $BASE/inputs-<sha8>/ (sha8: HEAD's)
#   bake/baseline.sh run fast|full OUT    bake the frozen inputs into OUT/world (logs, wall time in OUT)
#   bake/baseline.sh ref fast|full        run into $BASE/ref-<tier>-<sha8>/ (the reference; refuses to overwrite)
#   bake/baseline.sh check fast|full      bake into a scratch dir, --verify it and
#                                               compare it (bake/tools/compare.py) with the reference
#
# $BASE is MUME_BAKE_BASELINE, else storage/bake-baseline beside the main checkout. <sha8> is the commit the inputs
# were frozen at, read from $BASE/CURRENT (written by freeze) unless MUME_BAKE_INPUTS=<sha8> names another; the
# references carry the same sha8, so a check always compares a bake of the same inputs.
#
# Tiers. fast (about 3 min): --surface quick --story-passes 1 --planes-faces off, with --surface-dump OUT/inputs.pkl
# (`python3 tools/surface_bake.py --inputs OUT/inputs.pkl` reruns the surface alone). full (about 10 min): the release
# bake's settings in ONE stage (--story-passes 3 --surface release --planes-faces=all, no --ledges; the shipped two-stage recipe is
# bake/release.sh's, and the arguments of both tiers are bake/recipe.py's). Both with a fixed --surface-workers (MUME_BAKE_WORKERS,
# 8 by default: the tiles' order of work must not depend on the machine) and PYTHONHASHSEED=0 (world_bake.py re-execs
# with it anyway). Everything at NICE (machine.conf); the Godot runs of freeze go through ./run.sh --headless (tools/godot_slot.sh).
#
# The bake reads the frozen reading_facts.json through --readings everywhere, the planes stage's orders included
# (tools/room_planes.py story_orders(), B4): data/world/reading_facts.json is not read. Exit: 0 ok / equal, 1 a step
# failed or the bakes differ, 3 no reference or no frozen inputs, 5 usage.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # NICE, SCRATCH; BAKE_WORKERS is NOT read here: the baseline pins 8 (MUME_BAKE_WORKERS)
root="$PWD"
base="${MUME_BAKE_BASELINE:-$(python3 tools/store_paths.py storage)/bake-baseline}"
workers="${MUME_BAKE_WORKERS:-8}"
# A PF_* name in the shell is a hidden input of the planes stage (a tuning number, an off switch, a path): a bake that obeys it is no
# reference (BAKE.9). Refused, not unset, so that the bake the manifest records is the bake that ran.
pf_set="$(env | sed -n 's/^\(PF_[A-Za-z0-9_]*\)=.*/\1/p' | tr '\n' ' ')"
[[ -z "$pf_set" ]] || { echo "baseline.sh: refusing to run with $pf_set set in the environment (unset it; the bake's tuning lives in code)" >&2; exit 5; }
export PYTHONHASHSEED=0

usage() { sed -n '6,11p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 5; }
say() { echo "baseline: $*"; }

inputs_id() {
  if [[ -n "${MUME_BAKE_INPUTS:-}" ]]; then echo "$MUME_BAKE_INPUTS"
  elif [[ -f "$base/CURRENT" ]]; then cat "$base/CURRENT"
  else echo ""; fi
}

freeze() {
  local force=0
  [[ "${1:-}" == "--force" ]] && force=1
  source ./map.conf
  local map="$MUME_MAP" sha8 dir work began
  sha8="$(git rev-parse --short=8 HEAD)"
  dir="$base/inputs-$sha8"
  if [[ -d "$dir" && $force == 0 ]]; then
    say "$dir exists (freeze --force to make it again)"; echo "$sha8" > "$base/CURRENT"; return 0
  fi
  [[ -f "$map/map.txt" ]] || { say "no map at $map (map.conf)" >&2; return 1; }
  local arda
  arda="$(python3 tools/store_paths.py arda)"
  [[ -d "$arda/arda-dem" && -d "$arda/me-gis" ]] || { say "no Arda inputs at $arda" >&2; return 1; }
  work="$dir.work"
  chmod -R u+w "$work" 2>/dev/null; rm -rf "$work"; mkdir -p "$work"
  began=$(date +%s)
  say "freezing the bake's inputs at $sha8 into $dir"
  cp -r "$map" "$work/$(basename "$map")"
  local tag
  rm -rf "$work.try-logs" "$work.store"; mkdir -p "$work.try-logs" "$work.store"
  for tag in 1m 1t 1r 2 2p 3l 3 3r 4; do
    nice -n "$NICE" env "MUME_BAKE_STORE=$work.store/pieces.sqlite" python3 -m bake.step_folders try "$tag" "--work=$work" "--map=$work/$(basename "$map")" > "$work.try-logs/step$tag.try.log" 2>&1 \
      || { say "FAILED: step $tag ($work/$tag/step.log, $work.try-logs/step$tag.try.log)" >&2; return 1; }
  done
  echo "$arda" > "$work/arda.path"
  ( cd "$work" && sha256sum "$(basename "$map")" 1m/out/pandora_match.json 1t/out/terrain_facts.json 2p/out/people.json 3l/out/front_stairs.json 3/out/edges.json.gz > SHA256SUMS )
  cat > "$work/README.md" <<EOF
# Frozen bake inputs $sha8

Made $(date -Is) by \`bake/baseline.sh freeze\` in $root at commit $(git rev-parse HEAD)
($(git log -1 --format=%s HEAD)). Used by \`bake/baseline.sh run|ref|check\` (docs/tasks/optimize/B0.md).

- $(basename "$map"): a copy of $map (map.conf's map).
- 2/out/reading_facts.json, 4/out/settle_input.json and 4/out/census_storyoff.json: the step folders of bake.step_folders try 2, 2p, 3l, 3, 3r, 4 (each step's in/, out/, step.log; the story off for 4, one Godot start, BakeFacts).
- arda.path: the Arda inputs (arda-dem/, me-gis/) read in place, not copied: $arda.
- No --ledges (tools/height_quick_world.sh's recipe has none); found.json's \`bake\` section is read from the checkout
  (data/overlays/found.json, tracked), so a check on a branch whose found.json changed is not comparable.
- SHA256SUMS: the files above. Logs: try-logs/step*.try.log and the step.log in each step folder.
EOF
  chmod -R u+w "$work" "$dir" 2>/dev/null; rm -rf "$dir"; mv "$work" "$dir"; mv "$work.try-logs" "$dir/try-logs"; mv "$work.store/pieces.sqlite" "$dir/pieces.sqlite"; rm -rf "$work.store"
  echo "$sha8" > "$base/CURRENT"
  say "frozen in $(( $(date +%s) - began )) s: $dir"
}

bake() {  # bake TIER OUT
  local tier="$1" out="$2" id inputs map arda began code
  id="$(inputs_id)"
  inputs="$base/inputs-$id"
  [[ -n "$id" && -f "$inputs/SHA256SUMS" && -f "$inputs/pieces.sqlite" ]] || { say "no frozen inputs ($base/CURRENT; run: bake/baseline.sh freeze)" >&2; return 3; }
  map="$(ls "$inputs"/*.xml | head -n 1)"
  arda="$(cat "$inputs/arda.path")"
  case "$tier" in fast|full) ;; *) usage ;; esac
  mkdir -p "$out"
  [[ ! -e "$out/world" ]] || { say "$out/world exists; give an empty OUT" >&2; return 5; }
  say "$tier bake of inputs-$id into $out/world (workers $workers, log $out/bake.log)"
  began=$(date +%s)
  local -a command
  mapfile -t command < <(python3 -m bake.recipe command "baseline-$tier" "--map=$map" "--arda=$arda" "--edges=$inputs/3/out/edges.json.gz" \
    "--people=$inputs/2p/out/people.json" "--front-stairs=$inputs/3l/out/front_stairs.json" "--pandora-match=$inputs/1m/out/pandora_match.json" \
    "--facts=$inputs/1t/out/terrain_facts.json" "--workers=$workers" "--dump=$out/inputs.pkl" "--out=$out/world")
  cp "$inputs/pieces.sqlite" "$out/pieces.sqlite" || return 1
  nice -n "$NICE" env "MUME_BAKE_STORE=$out/pieces.sqlite" "${command[@]}" > "$out/bake.log" 2>&1
  code=$?
  local wall=$(( $(date +%s) - began ))
  printf 'tier %s\ninputs %s\nworkers %s\ncommit %s\nwall_seconds %s\nexit %s\n' "$tier" "$id" "$workers" "$(git rev-parse HEAD)" "$wall" "$code" > "$out/run.txt"
  (( code == 0 )) || { say "FAILED: world_bake.py exit $code after $wall s ($out/bake.log)" >&2; return 1; }
  say "$tier bake done in $wall s"
}

command="${1:-}"; shift || true
case "$command" in
  freeze) freeze "$@" ;;
  run)
    [[ $# == 2 ]] || usage
    bake "$1" "$2" ;;
  ref)
    [[ $# == 1 ]] || usage
    id="$(inputs_id)"; ref="$base/ref-$1-$id"
    [[ ! -e "$ref" ]] || { say "$ref exists; remove it first to make it again" >&2; exit 1; }
    bake "$1" "$ref" ;;
  check)
    [[ $# == 1 ]] || usage
    tier="$1"; id="$(inputs_id)"; ref="$base/ref-$tier-$id"
    [[ -d "$ref/world" ]] || { say "no reference $ref (bake/baseline.sh ref $tier)" >&2; exit 3; }
    status=0
    mkdir -p "$base/scratch"
    scratch="$(mktemp -d "$base/scratch/$tier-XXXXXX")"
    bake "$tier" "$scratch" || exit $?
    nice -n "$NICE" python3 -m bake.tools.verify "$scratch/world" > "$scratch/verify.log" 2>&1 && say "bake.tools.verify ok" \
      || { say "FAILED: bake.tools.verify ($scratch/verify.log)"; status=1; }
    python3 -m bake.tools.compare --quiet "$ref/world" "$scratch/world" || status=1
    say "reference $(sed -n 's/^wall_seconds //p' "$ref/run.txt") s, this run $(sed -n 's/^wall_seconds //p' "$scratch/run.txt") s; scratch kept in $scratch"
    (( status == 0 )) && say "check $tier: EQUAL" || say "check $tier: FAILED"
    exit $status ;;
  *) usage ;;
esac
