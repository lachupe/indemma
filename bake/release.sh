#!/usr/bin/env bash
# The release bake as one recipe (docs/current/bake-pipeline.md, "The release bake"). It prints each step's command and, with --run,
# runs it and prints its wall time. It never commits: the last line says what to commit.
#
#   bake/release.sh [--run|--dry-run] [--map=MAP] [--out=DIR] [--no-push] [--no-verify] [--work=DIR]
#   bake/release.sh --run --resume=DIR [--from=TAG] [the same options]
#
#   (none)      a dry run: the steps' commands, nothing run, each under its tag [TAG] (bake/recipe.py RELEASE_STEPS)
#   --run       run them, machine.conf BAKE_STEPS at once (1), stopping at the first that fails (its log named)
#   --resume=DIR  continue the failed run kept in DIR: a step whose done.json still holds is not run again
#   --from=TAG  with --resume: remove step TAG's folder and every later one first, so they run again from nothing
#   --manual    with --resume and --from: the operator's override; the steps before TAG are taken as the kept folder holds them, each
#               reason one would run again for printed, none run
#   --work=DIR  a dry run's work folder (bake/step_folders.py try reads a step's command from it)
#   --kept-record=FILE  a failed run writes its kept folder's path into FILE (a package's record); a run that ends well removes FILE
#   --map=MAP   the map seed folder (default: map.conf's, data/map)
#   --out=DIR   place the release into DIR instead of data/world: a trial (no store push)
#   --no-verify leave out the verify: only with --out (tools/preview_bake.sh --verify runs it later on the placed folder)
#   --no-push   leave out tools/store.sh push (step 12)
#
# Every step runs in its own folder of the work folder (bake/step_folders.py): <work>/<tag>/in/ the links to the earlier steps' files it
# declares (bake/recipe.py Code.reads), <work>/<tag>/out/ what it writes, tmp/ its scratch, step.log, done.json. It reads and writes nowhere
# else; the runner checks that after every step. Nothing is written under data/world until the release is verified; then bake/place.py
# copies the release's files from its in/ into DIR (data/world), manifest.json and verified.json last. A run that ends well is moved
# to <scratch>/bake-kept/ (the newest one kept). A failed one is kept with failed.json under <scratch>/bake-failed/ and never places or pushes.
# Whether a release is needed is bake/needs.py's one answer.
#
# bake/step_schedule.py runs the steps: a step starts when every earlier step it reads from has ended well (bake/step_folders.py waits_for()),
# and with more than one at once the far levels also when the room tiles have (AFTER).
# With more than one at once a step's lines still come whole: those of the step that started first as they are printed, the next step's after
# them. When a step fails no other starts and the one beside it is stopped; what that one finished is in the store.
#
# A stop (SIGTERM, SIGHUP, SIGINT where not ignored) is passed to each running step's runner as SIGTERM and waited for: the step commits what
# it finished (bake/shared/dirty.py), the run is kept as failed and resumes with --resume. A second stop kills the step.
#
# After a red step the look-ahead starts (bake/look_ahead.py): the later steps in a throwaway copy, for the list of what else is wrong. The run
# kept here is not touched by it and resumes as ever; the next --run or landing stops it as soon as its turn comes. A trial (--out) has none.
#
# Exit: 0 every step ran (or the dry run), 1 a step failed, 5 usage or the worktree is not ready, 75 refused beside a landing package or a step's
# Godot got no slot (the kept run goes on with --resume), 143 stopped.
set -uo pipefail
cd "$(dirname "$0")/.."
export PYTHONHASHSEED=0
source ./map.conf
source tools/machine.sh
pf_set="$(env | sed -n 's/^\(PF_[A-Za-z0-9_]*\|INDEMMA_TREE_TRIAL\|BAKE_LOOK_AHEAD\)=.*/\1/p' | tr '\n' ' ')"
[[ -z "$pf_set" ]] || { echo "release.sh: refusing to run with $pf_set set in the environment (unset it; the bake's tuning lives in code)" >&2; exit 5; }
run=0 map="$MUME_MAP" out="" push=1 verify=1 resume="" from="" manual="" kept_record="" dry_work=""
argv=("$@")
for argument in "$@"; do
  case "$argument" in
    --run) run=1 ;;
    --dry-run) run=0 ;;
    --no-verify) verify=0 ;;
    --map=*) map="${argument#--map=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --no-push) push=0 ;;
    --resume=*) resume="${argument#--resume=}" ;;
    --from=*) from="${argument#--from=}" ;;
    --manual) manual="--manual" ;;
    --work=*) dry_work="${argument#--work=}" ;;
    --kept-record=*) kept_record="${argument#--kept-record=}" ;;
    -h|--help) awk 'NR > 1 && !/^#/ { exit } NR > 1' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "release.sh: unknown argument $argument (--help)" >&2; exit 5 ;;
  esac
done
(( run == 0 )) || [[ -f "$map/map.txt" ]] || { echo "release.sh: no map at $map (map.conf, --map)" >&2; exit 5; }
trial=0
if [[ -n "$out" && "$(realpath -m "$out")" != "$(realpath -m data/world)" ]]; then trial=1 push=0; fi
common="$(python3 tools/store_paths.py common)"
if (( ! trial )) && [[ -n "$common" ]]; then
  export BAKE_POOL_PEAKS="$common/bake-pools/worker-peaks.json"
  (( ! run )) || mkdir -p "$common/bake-pools"
fi
(( verify || trial )) || { echo "release.sh: --no-verify is for a trial (--out=DIR); a release always verifies" >&2; exit 5; }
[[ -z "$manual" ]] || [[ -n "$resume" && -n "$from" ]] || { echo "release.sh: --manual goes with --resume=DIR --from=TAG" >&2; exit 5; }
[[ -z "$from" || -n "$resume" ]] || { echo "release.sh: --from=TAG goes with --resume=DIR" >&2; exit 5; }
[[ -z "$resume" ]] || (( run )) || { echo "release.sh: --resume=DIR goes with --run" >&2; exit 5; }
[[ -z "$dry_work" ]] || (( ! run )) || { echo "release.sh: --work=DIR is for a dry run; a run makes its own folder or resumes one" >&2; exit 5; }
[[ -z "$resume" || -f "$resume/failed.json" ]] || compgen -G "$resume/*/done.json" > /dev/null || { echo "release.sh: --resume=$resume holds no failed.json and no step done.json (a run release.sh kept)" >&2; exit 5; }
if (( run )); then
  python3 tools/preflight.py map-lineage "--map=$map" || exit 1
  python3 tools/preflight.py map-bound "--map=$map" || { echo "release.sh: refused before step 1: a map-bound file is not made from this map (remake it with the command named above)" >&2; exit 1; }
fi
target="${out:-data/world}"
if (( run )) && ! refusal="$(python3 -m bake.far.far_levels --machine 2>&1)"; then echo "release.sh: refused before step 1 (8f draws the far levels): $refusal" >&2; exit 5; fi
if (( run )) && [[ "${LANDING_QUEUE_HELD:-}" != 1 ]] && busy="$(tools/godot_slot.sh --package-status)"; then
  echo "release.sh: refused, $busy; run it again after the package's ENDED line" >&2; exit 75
fi
bake_kind=bake
(( ! trial )) || bake_kind="trial bake"
if (( run )) && [[ "${BAKE_LOCK_HELD:-}" != 1 ]]; then
  lock="${BAKE_LOCK:-$(python3 tools/store_paths.py storage)/bake.lock}"
  exec 9>>"$lock" || { echo "release.sh: cannot open the bake lock $lock" >&2; exit 5; }
  flock -n 9 || { echo "release.sh: waiting for the bake lock $lock (another bake runs, or a look-ahead copies)"; run_record asked "--kind=$bake_kind" "--for=the bake lock"; flock 9; }
  export BAKE_LOCK_HELD=1
fi
(( ! run )) || run_record started "--kind=$bake_kind"
(( ! run )) || python3 -m bake.look_ahead stop >&2 || echo "release.sh: the look-ahead was not stopped (above); it can change nothing here" >&2
if (( run )); then
  ready_or_stop "$SCRATCH/release-ready-$$.txt" release.sh || exit $?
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
    if kept="$(python3 -m bake.step_folders keep-good "--work=$work" "--label=$(basename "$(realpath -m "$target")")")"; then
      echo "release bake: the finished run is kept in $kept; restart any step: bake/release.sh --run --resume=$kept --from=TAG" >&2
      [[ -z "$kept_record" ]] || printf '%s\n' "$kept" > "$kept_record"
    else
      echo "release bake: the finished run could not be kept; its folder is $work" >&2
      [[ -z "$kept_record" ]] || rm -f -- "$kept_record"
    fi
    return
  fi
  if kept="$(python3 -m bake.step_folders keep "--work=$work" "--tag=$current_tag" "--title=$current_title" \
    "--label=$(basename "$(realpath -m "$target")")" ${kept_record:+"--record=$kept_record"} -- "${argv[@]}")"; then
    if [[ -z "$kept" ]]; then
      echo "release bake: refused before its first step (above): this run holds nothing and is not kept; the next one goes on from the run before it" >&2
      return
    fi
    if [[ -n "$resume" && -z "$current_tag" ]]; then
      echo "release bake: ended before a step failed (above): the kept run $kept stays as it was; continue it: $(resume_line "$kept")" >&2
      return
    fi
    echo "release bake: the failed run is kept in $kept (failed.json); nothing placed, nothing pushed; continue it: $(resume_line "$kept")" >&2
    (( trial )) || [[ -z "$current_tag" ]] || python3 -m bake.look_ahead start "--kept=$kept" "--tag=$current_tag" "--map=$map" $( (( stopped )) && echo --stopped) >&2 \
      || echo "release bake: the look-ahead did not start (above); the kept run is untouched" >&2
  else
    echo "release bake: the failed run could not be kept; its folder is $work" >&2
  fi
}
keep_logs() {
  local kept="$logs/$stamp-$(basename "$(realpath -m "$target")")" log tag
  compgen -G "$work/*/step.log" > /dev/null || return 0
  mkdir -p "$kept" || { echo "release bake: the step logs were not kept" >&2; return 0; }
  for log in "$work"/*/step.log; do
    tag="$(basename "$(dirname "$log")")"
    cp "$log" "$kept/step$tag.log" || { echo "release bake: the step logs were not kept" >&2; return 0; }
  done
  ls -1dt "$logs"/*/ | tail -n +6 | xargs -r rm -rf --
  echo "release bake: step logs kept in $kept" >&2
}
if (( run )); then
  for dead in "$SCRATCH"/release-bake.*/; do
    [[ -d "$dead" ]] || continue
    echo "release.sh: removing $dead, the scratch of a release that did not end"
    chmod -R u+w -- "$dead"
    rm -rf -- "$dead"
  done
  python3 -m bake.step_folders sweep ${resume:+"--except=$resume"}
  logs="$(python3 tools/store_paths.py storage)/bake-logs" stamp="$(date +%Y%m%d-%H%M%S)"
  if [[ -n "$resume" ]]; then
    work="$(realpath "$resume")"
    echo "release bake: resuming the kept run in $work"
    if [[ -n "$from" ]]; then python3 -m bake.step_folders forget "--work=$work" "--from=$from" || exit 5; fi
  else
    work="$(mktemp -d "$SCRATCH/release-bake.XXXXXX")" || { echo "release.sh: cannot make a work folder in $SCRATCH" >&2; exit 5; }
  fi
  trap finish EXIT
  runner="" stopped=0
  stop_step() { stopped=1; [[ -n "$runner" ]] || exit 143; kill -TERM "$runner" 2>/dev/null; }
  trap stop_step TERM INT HUP
else
  work="${dry_work:-$SCRATCH/release-bake.XXXXXX}"
fi
in_of() { printf '%s/%s/in%s' "$work" "$1" "${2:+/$2}"; }
out_of() { printf '%s/%s/out%s' "$work" "$1" "${2:+/$2}"; }
began=$(date +%s) current_tag="" current_title=""
declare -a times=() plan=()

step() {
  local tag="$1" title="$2"; shift 2
  local line; printf -v line '%q ' "$@"
  if (( run )); then plan+=(step "$tag" "$title" "$line" "$#" "$@"); return; fi
  echo "[$tag] $title"
  echo "    nice -n $NICE $line"
}

skip() {
  local line="[$1] $2: left out ($3)"
  if (( run )); then plan+=(say "$line"); else echo "$line"; fi
}

run_plan() {
  (( run && ${#plan[@]} )) || return 0
  local code results="$work/schedule.txt" took=()
  python3 -m bake.step_schedule "--work=$work" "--nice=$NICE" "--parent=$$" ${manual:+"--manual-from=$from"} < <(printf '%s\0' "${plan[@]}") &
  runner=$!
  while :; do wait "$runner"; code=$?; kill -0 "$runner" 2>/dev/null || break; done
  runner="" plan=()
  if [[ -f "$results" ]]; then
    { IFS=$'\t' read -r current_tag current_title; mapfile -t took; } < "$results"
    times+=("${took[@]}")
  fi
  (( ! stopped )) || exit 143
  (( code == 0 )) || exit "$code"
}

bake_command() {
  local tag="$1" tier="$2"; shift 2
  mapfile -t command < <(python3 -m bake.recipe command "$tier" "--map=$map" \
    "--arda=$arda" "$@")
}

if (( run )); then
  python3 -m bake.layout_py.found_fresh "--map=$map" || exit 1
  python3 -m bake.bake_store_driver begin "--map=$map" "--work=$work" "--out=$target" || exit 1
fi
echo "release bake of $target from $map$( (( run )) || echo ' (a dry run: --run runs it)'), in $work"
while IFS=$'\t' read -r tag title line; do
  eval "words=($line)"
  step "$tag" "$title" "${words[@]}"
done < <(python3 -m bake.recipe stamps "--map=$map" "--work=$work")
while IFS=$'\t' read -r tag title line; do
  eval "words=($line)"
  case "$tag" in 2|2p|props|3l|3|3r) words+=(--no-ingest) ;; esac
  step "$tag" "$title" "${words[@]}"
done < <(python3 -m bake.recipe inputs "--map=$map" "--work=$work")
if (( verify )); then
  step 3y "verify of the doors: whom each hides from, before the land" python3 -m bake.tools.verify "$(in_of 3y)" --stage=rooms
else skip 3y "verify of the doors" "--no-verify"; fi
mapfile -t command < <(python3 -m bake.recipe heights "--map=$map" "--arda=$arda" "--out=$(out_of 5h)")
step 5h "the heights of the rooms and the coarse land" "${command[@]}"
bake_command 5 release-land "--out=$(out_of 5)"
step 5 "the land, laid once, and the pieces later steps read of it" "${command[@]}"
step 6e "edges on the land (the edge table's land-dependent sides answered)" python3 -m bake.edge_land.transform_edge_land "--map=$map" --stage=land --ingested
step 6c "the cave shell's rooms and frames, as pieces" python3 -m bake.cave_shell.shell_members "--map=$map"
step 6w "the land's layout, then every way end decided on it, as pieces" python3 -m bake.ways.land_ways \
  "--map=$map"
step 7 "the edge table with the land's answers, and the side plan on it" python3 -m bake.edge_land.answered_sides "--map=$map" "--out=$(out_of 7)"
step 7p "the paint on the final plates and the walks' ends on the final land" python3 -m bake.paint.paint_stage "--in=$(in_of 7p)" "--out=$(out_of 7p)"
step 7v "the ways through a gem's ring gate, as pieces" python3 -m bake.ways.gate_pieces --stage=world
step 7c "the cover map, the ground field and the world's final world.json" python3 -m bake.surface.cover_stage "--in=$(in_of 7c)" "--out=$(out_of 7c)" "--map=$map"
if (( verify )); then
  step 7y "verify of the land: every check whose files are finished" python3 -m bake.tools.verify "$(in_of 7y)" --stage=land
else skip 7y "verify of the land" "--no-verify"; fi
step 7s "the side pieces, the frames' land, the way walls and the hand receipts" python3 -m bake.side_pieces.side_pieces "--map=$map" "--in=$(in_of 7s)" "--out=$(out_of 7s)"
if (( verify )); then
  step 7sy "verify of the sides: the side pieces and the frames" python3 -m bake.tools.verify "$(in_of 7sy)" --stage=sides
else skip 7sy "verify of the sides" "--no-verify"; fi
step 7k "the cave shell and the play zones" env OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 python3 -m bake.cave_shell.step "--out=$(out_of 7k)" "--edges-piece=world" "--map=$map" --zones
if (( verify )); then
  step 7ky "verify of the caves: the shell's masonry" python3 -m bake.tools.verify "$(in_of 7ky)" --stage=caves
else skip 7ky "verify of the caves" "--no-verify"; fi
step 8s "the ground ways seated on the final land (its layout, the ends decided on it) and every way's heights, as pieces" python3 -m bake.ways.seat_pieces \
  "--map=$map" "--world=$(in_of 8s)"
step 8w "the game's way records from the pieces, and the hand receipts" python3 -m bake.ways.way_export export "--out=$(out_of 8w)"
step 8 "found land (the placement answers searched on the land, the game's layout into the store)" python3 -m bake.layout.transform_layout step "--map=$map" "--in=$(in_of 8)" "--out=$(out_of 8)"
step 8p "the floor of each outdoor room that people can stand on" python3 -m bake.people_floor "--out=$(out_of 8p)"
step 8o "who draws the ground at every point" python3 -m bake.ground_owners.ground_owners "--in=$(in_of 8o)" "--out=$(out_of 8o)"
step 8i "the land's inputs: country, regions' rock, owned cells, palette" python3 -m bake.land_inputs.land_inputs "--in=$(in_of 8i)" "--map=$map" "--out=$(out_of 8i)"
step 8x "the game's layout binary from the store" python3 -m bake.layout.transform_layout export "--out=$(out_of 8x)"
if (( verify )); then
  step 8y "verify of the pieces: the ways, the hand receipts and the layout" python3 -m bake.tools.verify "$(in_of 8y)" --stage=pieces --layout-exported
else skip 8y "verify of the pieces" "--no-verify"; fi
step 8g "the far land's ground rasters as the far draw binds them (one Godot run)" python3 -m bake.far.far_rasters "--in=$(in_of 8g)"
step 8f "the far levels drawn and packed (one Godot run where a tile changed; machine.conf FAR_TILES)" python3 -m bake.far.far_levels "--in=$(in_of 8f)" "--map=$map" "--out=$(out_of 8f)"
step 8n "land_place.0.bin .. land_place.3.bin: the near land as place pictures, with the patches the game lays when something is found" python3 -m bake.far.land_place "$(out_of 8n)"
step 8t "the rooms' ground and trees produced into the store where their input changed (Godot shards)" python3 -m bake.room_tiles.produce "$(in_of 8t)" "--map=$map"
step 8tp "the room tiles packed where a room changed" python3 -m bake.room_tiles.packed
step 8te "room_tiles.bin from the store" python3 -m bake.room_tiles.export "$(out_of 8te)"
step 8r "wall_facts.bin: what every room's walls are made of while nothing is found (one Godot run)" python3 -m bake.wall_facts.produce "$(in_of 8r)" "--map=$map" "--out=$(out_of 8r)"
step 8u "the floor pictures of the rooms with a road, a border or a shore drawn into the store (Mesa software renderer)" python3 -m bake.floor_pictures.produce
step 8ue "floor_pictures.bin from the store" python3 -m bake.floor_pictures.export "$(out_of 8ue)"
step 8c "the side tiles' model-free rows where a side tile piece moved" python3 -m bake.side_chunks.produce
step 8ce "side_chunks.bin from the store" python3 -m bake.side_chunks.export "$(out_of 8ce)"
step 8m "map.var, the map seed as the game's packed room table" python3 -m bake.rooms.map_table "--map=$map" "--out=$(out_of 8m)"
step 9 "the release's manifest and the game's files of its JSON files" python3 -m bake.bake_inputs release "$(in_of 9)" "--out=$(out_of 9)"
if (( verify )); then
  step 10 "verify of the far levels and the manifest, every earlier verdict read back, and its stamp" python3 -m bake.tools.verify "$(in_of 10)" --stage=release --layout-exported "--out=$(out_of 10)"
else skip 10 "verify" "--no-verify: tools/preview_bake.sh --verify runs it later"; fi
run_plan
step 11 "place the release into $target" python3 -m bake.place "$(in_of 11)" "$target"
run_plan
if (( run && verify && ! trial )); then python3 tools/preflight.py sides-save "$target" || echo "release: warning: the side probe's copy was not kept"; fi
if (( push )); then step 12 "store push" tools/store.sh push ${RELEASE_PUSH_ARGS:-}; else skip 12 "store push" "$( (( trial )) && echo "a trial --out" || echo "--no-push")"; fi
run_plan
(( run )) && python3 tools/entrance_report.py "$target" || true
if (( run )); then
  echo "release bake: every step ran in $(( $(date +%s) - began )) s"
  printf '  %s\n' "${times[@]}"
  (( trial )) || echo "release bake: nothing is committed; commit by name: $(python3 -m bake.bake_inputs commits)"
  python3 -m bake.bake_store_driver end "--work=$work"
fi
exit 0
