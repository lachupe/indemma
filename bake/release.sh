#!/usr/bin/env bash
# The release bake as one recipe (docs/current/bake-pipeline.md, "The release bake"). It prints each step's command and, with --run,
# runs it and prints its wall time. It never commits: the last line says what to commit.
#
#   bake/release.sh [--run|--dry-run] [--map=MAP] [--out=DIR] [--no-found] [--no-push] [--no-verify]
#
#   (none)      a dry run: the steps' commands, nothing run
#   --run       run them, in order, stopping at the first that fails (its log named)
#   --map=MAP   the map seed folder (default: map.conf's, data/map)
#   --out=DIR   place the release into DIR instead of data/world: a trial (no found refresh, no store push)
#   --no-verify leave out the verify: only with --out (tools/preview_bake.sh --verify runs it later on the placed folder)
#   --no-found  leave out the found refresh (step 1)
#   --no-push   leave out tools/store.sh push (step 12)
#
# Every step writes into one scratch folder: its inputs/ (the reading facts, the people, the edge table, the settle input, the
# census, the ledges, the ways) and world/, the release folder the world bake fills. Nothing is written under data/world until the
# release is verified; then bake/place.py copies its outputs into DIR (data/world), manifest.json and verified.json last. Every step
# runs in every release and replays from the piece store (bake/store.py) what its inputs did not move; a failed release needs no
# keep: the next one replays what finished. Whether a release is needed is bake/needs.py's one answer.
#
# Exit: 0 every step ran (or the dry run), 1 a step failed, 5 usage, 75 refused beside a landing package.
set -uo pipefail
cd "$(dirname "$0")/.."
export PYTHONHASHSEED=0
source ./map.conf
source tools/machine.sh
pf_set="$(env | sed -n 's/^\(PF_[A-Za-z0-9_]*\)=.*/\1/p' | tr '\n' ' ')"
[[ -z "$pf_set" ]] || { echo "release.sh: refusing to run with $pf_set set in the environment (unset it; the bake's tuning lives in code)" >&2; exit 5; }
run=0 map="$MUME_MAP" out="" found=1 push=1 verify=1
for argument in "$@"; do
  case "$argument" in
    --run) run=1 ;;
    --dry-run) run=0 ;;
    --no-verify) verify=0 ;;
    --map=*) map="${argument#--map=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --no-found) found=0 ;;
    --no-push) push=0 ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "release.sh: unknown argument $argument (--help)" >&2; exit 5 ;;
  esac
done
(( run == 0 )) || [[ -f "$map/map.txt" ]] || { echo "release.sh: no map at $map (map.conf, --map)" >&2; exit 5; }
trial=0
if [[ -n "$out" && "$(realpath -m "$out")" != "$(realpath -m data/world)" ]]; then trial=1 found=0 push=0; fi
(( verify || trial )) || { echo "release.sh: --no-verify is for a trial (--out=DIR); a release always verifies" >&2; exit 5; }
target="${out:-data/world}"
if (( run )) && ! refusal="$(python3 -m bake.far_levels --machine 2>&1)"; then echo "release.sh: refused before step 1 (8f draws the far levels): $refusal" >&2; exit 5; fi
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
  logs="$(python3 tools/store_paths.py storage)/bake-logs" stamp="$(date +%Y%m%d-%H%M%S)"
  work="$(mktemp -d "$SCRATCH/release-bake.XXXXXX")"
  trap 'keep_logs; rm -rf "$work"' EXIT
else
  work="$SCRATCH/release-bake.XXXXXX"
fi
release="$work/world" inputs="$work/inputs" land="$work/land"
settle="$inputs/settle_input.json" census="$inputs/census_storyoff.json" ledges="$inputs/ledges.json" people="$inputs/people.json"
facts="$inputs/reading_facts.json" edges_file="$inputs/edges.json.gz" edges_land="$inputs/edges_land.json.gz"
ways="$inputs/ways.json.gz" shell_rooms="$inputs/shell_rooms.json"
(( run )) && mkdir -p "$release" "$inputs"
began=$(date +%s)
declare -a times=()

step() {
  local number="$1" title="$2"; shift 2
  local line; printf -v line '%q ' "$@"
  echo "[$number] $title"
  echo "    nice -n $NICE $line"
  (( run )) || return 0
  local log="$work/step${log_tag:-$number}.log" start=$(date +%s) code
  nice -n "$NICE" "$@" > "$log" 2>&1
  code=$?
  local wall=$(( $(date +%s) - start ))
  times+=("[$number] $title: $wall s")
  if (( code != 0 )); then
    echo "    FAILED (exit $code after $wall s); the end of its log:" >&2
    tail -n 25 "$log" | sed 's/^/      /' >&2
    exit 1
  fi
  echo "    done in $wall s"
}

skip() { echo "[$1] $2: left out ($3)"; }

run_of() { sed -n 's/^  snapshot [a-z_]*: \(.*\) ([0-9]*s)$/\1/p' "$1" | tail -n 1; }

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
  log_tag=1s step 1 "found pass 1: the readings' sides on its layer" python3 tools/readings_sides.py "--map=$map"
else skip 1 "found pass 1" "$( (( trial )) && echo "a trial --out" || echo "--no-found")"; fi
number=2
while IFS=$'\t' read -r title line; do
  eval "words=($line)"
  if [[ "$title" == "people"* || "$title" == "reading facts"* || "$title" == "rooms"* ]]; then words+=(--no-ingest); fi
  if [[ "$title" == "people"* ]]; then log_tag=2p step 2 "$title" "${words[@]}"; continue; fi
  if [[ "$title" == "rooms layout"* ]]; then log_tag=3l step 3 "$title" "${words[@]}"; continue; fi
  if [[ "$title" == "rooms"* ]]; then log_tag=3r step 3 "$title" "${words[@]}"; continue; fi
  step "$number" "$title" "${words[@]}"
  number=$(( number + 1 ))
done < <(python3 bake/recipe.py inputs "--map=$map" "--work=$inputs" "--facts-out=$facts")
bake_command release-land "--out=$land"
step 5 "land bake (stage 1, no ledges)" env "MUME_BAKE_RUNS=$work/runs" "${command[@]}"
if (( run )); then
  for file in world.json heights.json height_fine.bin surface.json; do
    [[ -s "$land/$file" ]] || { echo "release.sh: stage 1 left no $land/$file, which the ledges step reads" >&2; exit 1; }
  done
fi
log_tag=6s step 6 "river banks of stage 1's land (the side_bank pieces)" python3 -m bake.side_banks "--map=$map" "--land=$land" --stage=land
log_tag=6e step 6 "edges on the land (the edge table answered by stage 1's land)" python3 -m bake.transform_edge_land "--map=$map" "--land=$land" --stage=land "--out=$edges_land"
log_tag=6c step 6 "the cave shell's rooms (for the way records)" python3 -m bake.way_records shell-rooms "--edges=$edges_land" "--map=$map" "--out=$shell_rooms"
mapfile -t ways_command < <(python3 bake/recipe.py ways "--map=$map" "--land=$land" "--out=$inputs/.ways.json.gz" "--shell=$shell_rooms" "--edges=$edges_land" \
  "--people=$people" "--ledges=$ledges")
log_tag=6w step 6 "ledge courses and the way records on that land (one Godot run)" "${ways_command[@]}"
log_tag=6m step 6 "way records on that land, put in place" mv -f "$inputs/.ways.json.gz" "$ways"
landrun="$work/runs/<stage 1's run>"
if (( run )); then
  landrun="$(run_of "$work/step5.log")"
  [[ -d "$landrun" ]] || { echo "release.sh: no land snapshot named in $work/step5.log" >&2; exit 1; }
fi
bake_command release-world "--out=$release" "--ledges=$ledges" "--ways=$ways" "--edge-land=$edges_land" "--snapshot-run=$landrun"
step 7 "world bake (stage 2, the ledges notched)" env "MUME_BAKE_RUNS=$work/runs" "${command[@]}"
mapfile -t seat_command < <(python3 bake/recipe.py seat "--map=$map" "--world=$(realpath -m "$release")" "--out=$inputs/.ways_seated.json.gz" \
  "--shell=$shell_rooms" "--edges=$edges_land" "--people=$people")
log_tag=8s step 8 "the ground ways seated on the final land (one Godot run)" "${seat_command[@]}"
log_tag=8r step 8 "the seated ground ways put into the world's records" python3 -m bake.way_records seat-ground "--world=$release" "--seated=$inputs/.ways_seated.json.gz"
step 8 "found land (the layout into the store, one Godot run)" python3 -m bake.transform_layout step "--map=$map" "--world=$(realpath -m "$release")"
log_tag=8o step 8 "who draws the ground at every point" python3 -m bake.ground_owners "--world=$release"
log_tag=8i step 8 "the land's inputs: country, regions' rock, owned cells, palette" python3 -m bake.land_inputs "$release" "--map=$map"
log_tag=8x step 8 "the game's layout binary from the store" python3 -m bake.transform_layout export "--world=$release"
log_tag=8f step 8 "the far levels drawn and packed (one Godot run where a tile changed; machine.conf FAR_TILES)" python3 -m bake.far_levels "$release" "--map=$map"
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
  (( trial )) || echo "release bake: nothing is committed; commit by name: $(python3 bake/manifest.py commits)"
  python3 -m bake.bake_store_driver end "--work=$work"
fi
exit 0
