#!/usr/bin/env bash
# The release bake as one recipe (docs/current/bake-pipeline.md, "The release bake"). It prints each step's command and, with --run,
# runs it and prints its wall time. It never commits: the last line says what to commit.
#
#   bake/release.sh [--run|--dry-run] [--map=MAP] [--out=DIR] [--no-found] [--no-push] [--no-verify]
#   bake/release.sh --run --resume=DIR [--from=TAG] [the same options]
#
#   (none)      a dry run: the steps' commands, nothing run, each under its tag [TAG] (bake/recipe.py RELEASE_STEPS)
#   --run       run them, in order, stopping at the first that fails (its log named)
#   --resume=DIR  continue the failed run kept in DIR from its failed step: the steps before it are not run
#   --from=TAG  with --resume: start at the earlier step TAG instead
#   --manual    with --resume and --from: the operator's override; every reason the resume would be refused for is printed and kept in
#               failed.json "overrides", and the run continues from TAG anyway, the steps before it taken as the kept folder holds them
#   --kept-record=FILE  a failed run writes its kept folder's path into FILE (a package's record); a run that ends well removes FILE
#   --map=MAP   the map seed folder (default: map.conf's, data/map)
#   --out=DIR   place the release into DIR instead of data/world: a trial (no found refresh, no store push)
#   --no-verify leave out the verify: only with --out (tools/preview_bake.sh --verify runs it later on the placed folder)
#   --no-found  leave out the found refresh (step 1)
#   --no-push   leave out tools/store.sh push (step 12)
#
# Every step writes into one scratch folder: its inputs/ (the reading facts, the people, the edge table, the settle input, the
# census, the ledges, the ways) and world/, the release folder the world bake fills. Nothing is written under data/world until the
# release is verified; then bake/place.py copies its outputs into DIR (data/world), manifest.json and verified.json last. A run that
# ends well removes its folder. A failed one is kept with failed.json under <scratch>/bake-failed/ (bake/release_resume.py) and never
# places or pushes; --resume refuses when the code or the inputs of a step before its start changed, naming the step to start from;
# else it makes the folder what it was at that step's start (bake/release_resume.py rewind) and runs the steps from there as any run.
# Whether a release is needed is bake/needs.py's one answer.
#
# Exit: 0 every step ran (or the dry run), 1 a step failed, 4 a resume refused, 5 usage, 75 refused beside a landing package.
set -uo pipefail
cd "$(dirname "$0")/.."
export PYTHONHASHSEED=0
source ./map.conf
source tools/machine.sh
pf_set="$(env | sed -n 's/^\(PF_[A-Za-z0-9_]*\)=.*/\1/p' | tr '\n' ' ')"
[[ -z "$pf_set" ]] || { echo "release.sh: refusing to run with $pf_set set in the environment (unset it; the bake's tuning lives in code)" >&2; exit 5; }
run=0 map="$MUME_MAP" out="" found=1 push=1 verify=1 resume="" from="" manual="" kept_record=""
argv=("$@")
for argument in "$@"; do
  case "$argument" in
    --run) run=1 ;;
    --dry-run) run=0 ;;
    --no-verify) verify=0 ;;
    --map=*) map="${argument#--map=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --no-found) found=0 ;;
    --no-push) push=0 ;;
    --resume=*) resume="${argument#--resume=}" ;;
    --from=*) from="${argument#--from=}" ;;
    --manual) manual="--manual" ;;
    --kept-record=*) kept_record="${argument#--kept-record=}" ;;
    -h|--help) awk 'NR > 1 && !/^#/ { exit } NR > 1' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "release.sh: unknown argument $argument (--help)" >&2; exit 5 ;;
  esac
done
(( run == 0 )) || [[ -f "$map/map.txt" ]] || { echo "release.sh: no map at $map (map.conf, --map)" >&2; exit 5; }
trial=0
if [[ -n "$out" && "$(realpath -m "$out")" != "$(realpath -m data/world)" ]]; then trial=1 found=0 push=0; fi
(( verify || trial )) || { echo "release.sh: --no-verify is for a trial (--out=DIR); a release always verifies" >&2; exit 5; }
[[ -z "$manual" ]] || [[ -n "$resume" && -n "$from" ]] || { echo "release.sh: --manual goes with --resume=DIR --from=TAG" >&2; exit 5; }
[[ -z "$from" || -n "$resume" ]] || { echo "release.sh: --from=TAG goes with --resume=DIR" >&2; exit 5; }
[[ -z "$resume" ]] || (( run )) || { echo "release.sh: --resume=DIR goes with --run" >&2; exit 5; }
[[ -z "$resume" || -f "$resume/failed.json" ]] || { echo "release.sh: --resume=$resume holds no failed.json (a failed run release.sh kept)" >&2; exit 5; }
left_out=""
(( found )) || left_out+="1 1s "
(( verify )) || left_out+="10 "
(( push )) || left_out+="12 "
if (( run )); then
  python3 tools/preflight.py map-lineage "--map=$map" || exit 1
fi
target="${out:-data/world}"
if (( run )) && ! refusal="$(python3 -m bake.far.far_levels --machine 2>&1)"; then echo "release.sh: refused before step 1 (8f draws the far levels): $refusal" >&2; exit 5; fi
if (( run )) && [[ "${LANDING_QUEUE_HELD:-}" != 1 ]] && busy="$(tools/godot_slot.sh --package-status)"; then
  echo "release.sh: refused, $busy; run it again after the package's ENDED line" >&2; exit 75
fi
if (( run )) && [[ "${BAKE_LOCK_HELD:-}" != 1 ]]; then
  lock="${BAKE_LOCK:-$(python3 tools/store_paths.py storage)/bake.lock}"
  exec 9>>"$lock" || { echo "release.sh: cannot open the bake lock $lock" >&2; exit 5; }
  flock -n 9 || { echo "release.sh: waiting for the bake lock $lock (another bake runs)"; flock 9; }
  export BAKE_LOCK_HELD=1
fi
arda="$(python3 tools/store_paths.py arda)"
resume_line() {
  local kept="$1" word words=()
  for word in "${argv[@]}"; do [[ "$word" == --resume=* || "$word" == --from=* || "$word" == --manual ]] || words+=("$word"); done
  printf 'bake/release.sh'; printf ' %q' "${words[@]}" "--resume=$kept"
}
finish() {
  local code=$? kept
  keep_logs
  if (( code == 0 )); then
    rm -rf -- "$work"
    [[ -z "$kept_record" ]] || rm -f -- "$kept_record"
    return
  fi
  if kept="$(python3 -m bake.release_resume keep "--work=$work" "--tag=$current_tag" "--title=$current_title" "--done=${done_tags[*]}" \
    "--map=$map" "--label=$(basename "$(realpath -m "$target")")" "--left-out=$left_out" ${kept_record:+"--record=$kept_record"} -- "${argv[@]}")"; then
    echo "release bake: the failed run is kept in $kept (failed.json); nothing placed, nothing pushed; continue it: $(resume_line "$kept")" >&2
  else
    echo "release bake: the failed run could not be kept; its folder is $work" >&2
  fi
}
keep_logs() {
  local kept="$logs/$stamp-$(basename "$(realpath -m "$target")")"
  compgen -G "$work/step*.log" > /dev/null || return 0
  mkdir -p "$kept" && cp "$work"/step*.log "$kept/" || { echo "release bake: the step logs were not kept" >&2; return 0; }
  ls -1dt "$logs"/*/ | tail -n +6 | xargs -r rm -rf --
  echo "release bake: step logs kept in $kept" >&2
}
if (( run )); then
  for dead in "$SCRATCH"/release-bake.*/; do
    [[ -d "$dead" ]] || continue
    echo "release.sh: removing $dead, the scratch of a release that did not end"
    rm -rf -- "$dead"
  done
  python3 -m bake.release_resume sweep ${resume:+"--except=$resume"}
  logs="$(python3 tools/store_paths.py storage)/bake-logs" stamp="$(date +%Y%m%d-%H%M%S)"
  if [[ -n "$resume" ]]; then
    work="$(realpath "$resume")"
    resumed="$(python3 -m bake.release_resume check "--work=$work" "--from=$from" "--map=$map" "--left-out=$left_out" ${manual:+"$manual"})" || exit 4
    { read -r from; read -r began_in; } <<< "$resumed"
    echo "release bake: resuming the failed run in $work from step $from"
    python3 -m bake.release_resume rewind "--work=$work" "--from=$from" ${manual:+"$manual"} || exit 4
  else
    work="$(mktemp -d "$SCRATCH/release-bake.XXXXXX")"
  fi
  trap finish EXIT
else
  work="$SCRATCH/release-bake.XXXXXX"
fi
release="$work/world" inputs="$work/inputs" land="$work/land"
settle="$inputs/settle_input.json" census="$inputs/census_storyoff.json" ledges="$inputs/ledges.json" people="$inputs/people.json"
facts="$inputs/reading_facts.json" edges_file="$inputs/edges.json.gz" edges_land="$inputs/edges_land.json.gz"
ways="$inputs/ways.json.gz" shell_rooms="$inputs/shell_rooms.json"
(( run )) && mkdir -p "$release" "$inputs"
began=$(date +%s) current_tag="" current_title="" began_in="${began_in:-}"
declare -a times=() done_tags=()

step() {
  local tag="$1" title="$2"; shift 2
  local line; printf -v line '%q ' "$@"
  echo "[$tag] $title"
  if [[ -n "$from" && "$tag" != "$from" ]]; then
    echo "    kept from the failed run"
    done_tags+=("$tag")
    return 0
  fi
  from=""
  echo "    nice -n $NICE $line"
  (( run )) || return 0
  current_tag="$tag" current_title="$title"
  local log="$work/step$tag.log" start=$(date +%s) code
  rm -f "$work/.store/kept-$tag" "$work/.store/why-$tag"
  nice -n "$NICE" python3 -m bake.step_run run "--tag=$tag" "--work=$work" "--log=$log" -- "$@" > "$log" 2>&1
  code=$?
  local wall=$(( $(date +%s) - start ))
  times+=("[$tag] $title: $wall s")
  if (( code != 0 )); then
    echo "    FAILED (exit $code after $wall s); the end of its log:" >&2
    tail -n 25 "$log" | sed 's/^/      /' >&2
    exit 1
  fi
  done_tags+=("$tag")
  local why; why="$(cat "$work/.store/why-$tag" 2>/dev/null)"
  echo "    step $tag: ${why:-ran, no reason written} ($wall s)"
}

skip() { echo "[$1] $2: left out ($3)"; }

run_of() { sed -n 's/^  snapshot run: //p' "$1"; }

bake_command() {
  local tier="$1"; shift
  mapfile -t command < <(python3 bake/recipe.py command "$tier" "--map=$map" "--settle=$settle" "--census=$census" "--edges=$edges_file" \
    "--people=$people" "--arda=$arda" "--front-stairs=$inputs/no_land/front_stairs.json" "--rooms=$inputs/rooms.json.gz" \
    "--readings=$facts" "$@")
}

if (( run )); then
  python3 -m bake.bake_store_driver begin "--map=$map" "--work=$work" "--out=$release" || exit 1
fi
echo "release bake of $target from $map$( (( run )) || echo ' (a dry run: --run runs it)'), in $work"
if (( found )); then
  step 1 "found pass 1" tools/found_refresh.sh "--map=$map"
  step 1s "found pass 1: the readings' sides on its layer" python3 tools/readings_sides.py "--map=$map"
else skip 1 "found pass 1" "$( (( trial )) && echo "a trial --out" || echo "--no-found")"; fi
while IFS=$'\t' read -r tag title line; do
  eval "words=($line)"
  case "$tag" in 2|2p|3l|3r) words+=(--no-ingest) ;; esac
  step "$tag" "$title" "${words[@]}"
done < <(python3 bake/recipe.py inputs "--map=$map" "--work=$inputs" "--facts-out=$facts")
bake_command release-land "--out=$land"
step 5 "land bake (stage 1, no ledges)" env "MUME_BAKE_RUNS=$work/runs" "${command[@]}"
if (( run )); then
  for file in world.json heights.json height_fine.bin surface.json; do
    [[ -s "$land/$file" ]] || { echo "release.sh: stage 1 left no $land/$file, which the ledges step reads" >&2; exit 1; }
  done
fi
step 6e "edges on the land (the edge table answered by stage 1's land)" python3 -m bake.edge_land.transform_edge_land "--map=$map" "--land=$land" --stage=land "--out=$edges_land"
step 6c "the cave shell's rooms (for the way records)" python3 -m bake.cave_shell.shell_members "--edges=$edges_land" "--map=$map" "--out=$shell_rooms"
mapfile -t ways_command < <(python3 bake/recipe.py ways "--map=$map" "--land=$land" "--out=$inputs/.ways.json.gz" "--shell=$shell_rooms" "--edges=$edges_land" \
  "--people=$people" "--ledges=$ledges")
step 6w "ledge courses and the way records on that land (one Godot run)" "${ways_command[@]}"
step 6m "way records on that land, put in place" mv -f "$inputs/.ways.json.gz" "$ways"
landrun="$work/runs/<stage 1's run>"
if (( run )); then
  landrun="$(run_of "$work/step5.log")"
  [[ -d "$landrun" || -z "$began_in" ]] || landrun="$work${landrun#"$began_in"}"
  [[ -d "$landrun" ]] || { echo "release.sh: no land snapshot run named in $work/step5.log" >&2; exit 1; }
fi
bake_command release-world "--out=$release" "--ledges=$ledges" "--ways=$ways" "--edge-land=$edges_land" "--shell-rooms=$shell_rooms" "--snapshot-run=$landrun"
step 7 "world bake (stage 2, the ledges notched)" env "MUME_BAKE_RUNS=$work/runs" "${command[@]}"
mapfile -t seat_command < <(python3 bake/recipe.py seat "--map=$map" "--world=$(realpath -m "$release")" "--out=$inputs/.ways_seated.json.gz" \
  "--shell=$shell_rooms" "--edges=$edges_land" "--people=$people")
step 8s "the ground ways seated on the final land (one Godot run)" "${seat_command[@]}"
step 8r "the seated ground ways put into the world's records" python3 -m bake.ways.way_records seat-ground "--world=$release" "--seated=$inputs/.ways_seated.json.gz"
step 8 "found land (the layout into the store, one Godot run)" python3 -m bake.layout.transform_layout step "--map=$map" "--world=$(realpath -m "$release")"
step 8o "who draws the ground at every point" python3 -m bake.ground_owners.ground_owners "--world=$release"
step 8i "the land's inputs: country, regions' rock, owned cells, palette" python3 -m bake.land_inputs.land_inputs "$release" "--map=$map"
step 8x "the game's layout binary from the store" python3 -m bake.layout.transform_layout export "--world=$release"
step 8f "the far levels drawn and packed (one Godot run where a tile changed; machine.conf FAR_TILES)" python3 -m bake.far.far_levels "$release" "--map=$map"
step 8t "the rooms' ground produced and packed (room_tiles.bin, Godot shards)" python3 -m bake.room_tiles.step "$release" "--map=$map"
step 9 "manifest again" "${command[@]}" --manifest-only
if (( verify )); then
  step 10 "verify" python3 -m bake.tools.verify "$release" --layout-exported --ledges "$ledges"
  if (( run )); then python3 tools/store_check.py verified "$release" || { echo "release: the verify stamp was not written" >&2; exit 1; }; fi
else skip 10 "verify" "--no-verify: tools/preview_bake.sh --verify runs it later"; fi
step 11 "place the release into $target" python3 -m bake.place "$release" "$target"
if (( run && verify && ! trial )); then python3 tools/preflight.py sides-save "$target" || echo "release: warning: the side probe's copy was not kept"; fi
if (( push )); then step 12 "store push" tools/store.sh push ${RELEASE_PUSH_ARGS:-}; else skip 12 "store push" "$( (( trial )) && echo "a trial --out" || echo "--no-push")"; fi
(( run )) && python3 tools/entrance_report.py "$target" || true
if (( run )); then
  echo "release bake: every step ran in $(( $(date +%s) - began )) s"
  printf '  %s\n' "${times[@]}"
  (( trial )) || echo "release bake: nothing is committed; commit by name: $(python3 -m bake.bake_inputs commits)"
  python3 -m bake.bake_store_driver end "--work=$work"
fi
exit 0
