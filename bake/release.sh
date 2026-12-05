#!/usr/bin/env bash
# The release bake of data/world as one recipe (docs/current/bake-pipeline.md, "The release bake"; PLAN.md B7). It prints
# each step's command and, with --run, runs it and prints its wall time. It never commits: the last line says what to commit.
#
#   bake/release.sh [--run|--dry-run] [--map=MAP] [--out=DIR] [--no-found] [--no-push] [--from=N] [--keep|--no-keep] [--full] [--probe] [--no-verify]
#
#   (none)      a dry run: the steps' commands, nothing run (--dry-run says so)
#   --run       run them, in order, stopping at the first that fails (its log named)
#   --map=MAP   the MMapper XML map (default: map.conf's, MUME_MAP)
#   --out=DIR   bake into DIR instead of data/world: a trial. The found refreshes and the store push are left out (they belong to
#               data/world), and world_bake.py does not rebuild data/overlays/readings_sides.json
#   --no-verify leave out step 10 (the verify): only with --out, and only tools/preview_bake.sh asks for it; its --verify runs the checks later on the
#               same output. A release (data/world) always verifies
#   --no-found  leave out the found refresh (step 1): the found layer is fresh already, or another session owns it
#   --no-push   leave out tools/store.sh push (step 11)
#   --keep      keep this release's snapshots and scratch inputs in a keep folder, <storage>/release-keep/<when>/, named by the
#               bake's manifest key (state.json), so that the next release into the same folder starts where its inputs changed
#               (FEAT.163). The default; the newest two folders are kept. --snapshots is the old name. A trial (--out) keeps in
#               its own folder, <storage>/release-keep/trials/<name of DIR>/ (never the release's folders): see "Kept trials"
#   --no-keep   the scratch folder is removed at the end
#   --full      bake every stage even where the kept release says less changed (it is still kept)
#   --probe     bake nothing: say whether the Godot steps' outputs still are the kept bake's (BAKE.10 G2, below). Runs at once
#               (--dry-run prints its commands); with --out=DIR it judges the trial DIR holds, else data/world's release
#   --from=N    start at step N, one of 1, 2, 3, 8, 9, 10 (a rerun after a failure; steps 3-7 share the Godot inputs, the land and
#               the ledges this run's scratch folder holds, so a rerun of the bake starts at 3; from 8 the verify cannot hold the
#               bake against the planner's file, which went with that folder)
#
# The piece store (FEAT.517): every release runs on the checkout's bake store (bake/store.py store_path(), MUME_BAKE_STORE): each step's
# files put as pieces (bake/bake_store_driver.py), the tiled steps and the side keys computed again only where what they read changed
# (world_bake --tile-pieces). Every global solve starts clean (the user: "we always start clean, from clean inputs"; never --solve-states).
# BAKE_STORE_WRAP=0 bakes without the store (every tile solved).
#
# The incremental start (FEAT.163 step 2). Where DIR (data/world) holds a bake whose manifest key a keep folder names, the run
# continues in that folder: steps 2-3 run again (a minute) and their outputs are held by content; bake/stale.py plan compares
# DIR's manifest with the tree and says where each stage starts: stage 1 `full` (an input, code or knob of read..land changed),
# `skip` (nothing it reads changed) or --from-stage S on the kept stage-1 run; the ledges are planned again on stage 1's land; stage 2
# `full` (from fine_field on stage 1's land snapshot, as always), `skip` (only its manifest is written again) or --from-stage S on
# the kept stage-2 run. The same bytes as a full release (docs/current/bake-pipeline.md, "The incremental release").
# A release that FAILED (FIX.880) is continued the same way: its keep folder holds the failed attempt's state (what it baked from,
# stage 1's run, stage 2's run as far as it got; bake/stale.py attempt), and the next release into the same world continues there
# (stale.py keep: the newer of that and the keep of DIR's bake), stage 2 never later than the stage the failed run stopped in.
#
# The probe (BAKE.10 G2). A change of the Godot code the bake runs (manifest.py godot_reach(): the client's layout and the scripts it
# names, hundreds) says nothing on its own: what counts is what the Godot steps write. `--probe` runs step 3 (the edges with the settle input
# and census of the same layout, one Godot run) and step 6 (the ledges and the ways, one Godot run on the kept stage-1 land) with the bake's exact commands into a scratch folder, holds the
# four outputs by content against the bake's (its manifest's sums), and prints `probe: unchanged` (nothing Godot-side is stale), or
# `probe: stale: arg:census changed` with where stage 1 and 2 would start (stale.py plan). It writes no bake file and keeps nothing.
# Exit 0 unchanged, 3 an output changed, 1 a step failed. With no kept release (none for DIR's bake, or its land is gone) the ledges
# are not probed when only the land is missing; with no keep at all it falls back to a trial bake (--out=DIR, else a scratch DIR),
# which is the safe answer. About a minute with a keep.
#
# Kept trials (bake-speed C2). A trial (--out=DIR) keeps by default, in <storage>/release-keep/trials/<name of DIR>/; it never prunes
# or writes the release's keeps. The next trial into the same DIR continues there and starts each stage where the change is (the
# plan above; a manifest.py or verify.py edit, in no code key, plans skip/skip). The first trial of a DIR without a keep is seeded from
# the release data/world is, if its keep is still there (stale.py seed: the keep's files but its runs are copied, data/world's outputs
# go into DIR, the release's runs are only read); else it bakes in full and keeps. The newest two trial keeps stay (about 6 GB each:
# mind the disk); --no-keep bakes a trial in the scratch folder as before, --full bakes every stage and keeps.
#
# The steps (found pass 1, the bake, the found land step after it; the bake in two stages for the ledges, fix10 round 4). The
# commands of steps 2-7 are bake/recipe.py's (BAKE.7: one recipe in code; `--dry-run` prints them, docs/current/bake-pipeline.md
# points here):
#   1. found pass 1 (tools/found_refresh.sh)      the spaces settled for the change (found.json's owner only)
#   2. reading facts                              data/world/reading_facts.json, the facts the bake reads (a trial: into the scratch folder)
#   2. people (bake.transform_people)             the scratch folder's people.json: who built each room (O1 place.people), from stage 0-2
#                                                 inputs, before any Godot step; the edge bake and the world bake (--people) read it
#   3. edges and bake facts (bake.transform_edges, Godot + store) ONE Godot run for the layout with the story off and no land (one run per
#                                                 layout, bake reshaping round 2 D): the edge table in the scratch folder, every side one edge
#                                                 (borders P1.1), the map's and the overlays' alone (FEAT.517), stage 1 reads it; and the bake
#                                                 facts of that layout (bake_edges.gd write_facts(), BakeFacts): the settle finds and the rect
#                                                 census, the bake's --settle and --census
#   4. bake facts, put in place                   the three files step 3 staged, renamed into the scratch folder (the bake facts' pieces)
#   5. land bake (stage 1)                        the land before any notch, into the scratch folder (--snapshots, --surface-resume)
#   6. edges on the land (bake.transform_edge_land) the edge table's records that asked the land answered by stage 1's land (edge_land.gd,
#                                                 LandAsk): edges_land.json.gz, which the ways, stage 2 and the shipped table read
#   6. the cave shell's rooms (bake.way_records)   which rooms the cave shell draws, from the edge table
#   6. ledge courses and way records (bake_ways.gd --ledges, ONE Godot run on that land) the ledges planned on it, then every way up or
#                                                 down placed by the rules (FIX.795), put in place by the way records step after it
#   7. world bake (stage 2)                       the same inputs with the notch, ledges.json shipped, --from-stage fine_field on stage 1's
#                                                 snapshot (FEAT.107: the ledges first count in fine_field)
#   8. found land (bake/steps/found_tool.gd `land`)    the placement answers (each space's fit) searched on the new land, into the
#                                                 bake's folder as found_land.json (BAKE.16 step 1; also in a trial: it is a bake output)
#   9. manifest again                             manifest.json with found_land.json among the outputs (the bake wrote it before the file existed)
#  10. verify                                     the bake read back; fails where the ledges shipped are not those planned
#  11. tools/store.sh push                        the new world pack, data/store.json rewritten
# Then, by hand: commit the files `python3 bake/manifest.py commits` names (data/store.json, the bake's git-kept outputs
# world/massifs/steps/manifest.json, found.json (pass 1; there is no pass after the bake), readings_sides.json; by name, with the change the bake follows; bake.json is input only).
#
# Machine settings (tools/machine.sh): NICE for every step, SCRATCH for the Godot inputs (a folder removed at the end),
# BAKE_WORKERS for the surface and BAKE_JOBS for the planes tiles (world_bake.py reads them). The Arda cache (bake/arda_cache.py) is used as in any bake.
# Exit: 0 every step ran (or the dry run), 1 a step failed, 5 usage.
set -uo pipefail
cd "$(dirname "$0")/.."
# F7 (FEAT.517): every Python step of the bake with one hash seed (world_bake.py pins its own by re-exec; the transformers did not)
export PYTHONHASHSEED=0
source ./map.conf
source tools/machine.sh
# A PF_* name in the shell is a hidden input of the planes stage (a tuning number, an off switch, a path): a bake that obeys it is no
# reference (BAKE.9). Refused, not unset, so that the bake the manifest records is the bake that ran.
pf_set="$(env | sed -n 's/^\(PF_[A-Za-z0-9_]*\)=.*/\1/p' | tr '\n' ' ')"
[[ -z "$pf_set" ]] || { echo "release.sh: refusing to run with $pf_set set in the environment (unset it; the bake's tuning lives in code)" >&2; exit 5; }
run=0 map="$MUME_MAP" out="" found=1 push=1 from=1 keep="" full=0 probe=0 dry=0 verify=1
for argument in "$@"; do
  case "$argument" in
    --run) run=1 ;;
    --dry-run) run=0 dry=1 ;;
    --probe) probe=1 ;;
    --no-verify) verify=0 ;;
    --map=*) map="${argument#--map=}" ;;
    --out=*) out="${argument#--out=}" ;;
    --no-found) found=0 ;;
    --no-push) push=0 ;;
    --from=*) from="${argument#--from=}" ;;
    --keep|--snapshots) keep=1 ;;
    --no-keep) keep=0 ;;
    --full) full=1 ;;
    -h|--help) sed -n '2,62p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "release.sh: unknown argument $argument (--help)" >&2; exit 5 ;;
  esac
done
store_wrap=1; [[ "${BAKE_STORE_WRAP:-1}" == 0 ]] && store_wrap=0     # FEAT.517: the store is on unless BAKE_STORE_WRAP=0
[[ "$from" =~ ^([1238]|9|10|11)$ ]] || { echo "release.sh: --from=N takes 1, 2, 3, 8, 9, 10 or 11 (--help)" >&2; exit 5; }
(( probe && ! dry )) && run=1
(( run == 0 )) || [[ -f "$map" ]] || { echo "release.sh: no map at $map (map.conf, --map)" >&2; exit 5; }
trial=0
if [[ -n "$out" && "$(realpath -m "$out")" != "$(realpath -m data/world)" ]]; then trial=1 found=0 push=0; fi
(( verify || trial )) || { echo "release.sh: --no-verify is for a trial (--out=DIR); a release always verifies" >&2; exit 5; }
world="${out:-data/world}"
[[ -n "$keep" ]] || keep=1
keeps="$(python3 tools/store_paths.py storage)/release-keep"
# Packages first (tools/godot_slot.sh --package): while a landing package runs, a --run (a trial, a gate's trial, a probe, a
# release) from outside it is refused, not queued behind it.
# The landing queue's holder goes on (LANDING_QUEUE_HELD=1, tools/land.sh): the package waits behind it in the queue.
if (( run )) && [[ "${LANDING_QUEUE_HELD:-}" != 1 ]] && busy="$(tools/godot_slot.sh --package-status)"; then
  echo "release.sh: refused, $busy; run it again after the package's ENDED line" >&2; exit 75
fi
# One bake at a time on this machine: a --run (a release, a trial, a gate's trial) holds the bake lock for its whole run and
# waits for it first. BAKE_LOCK names the file (default <storage>/bake.lock); a caller that holds it already (a script that
# wraps several bakes in one flock of that file) sets BAKE_LOCK_HELD=1, else the run would wait for its own caller.
# A probe bakes nothing (it writes only its scratch DIR and reads a kept release), so it takes no bake lock: a landing that
# needs no bake must not wait behind preview bakes (2026-11-16: feat/landscape-view waited 50 min for its probe). Its
# fallback, a trial bake, runs this script again without --probe and takes the lock then.
if (( run && ! probe )) && [[ "${BAKE_LOCK_HELD:-}" != 1 ]]; then
  lock="${BAKE_LOCK:-$(python3 tools/store_paths.py storage)/bake.lock}"
  exec 9>>"$lock" || { echo "release.sh: cannot open the bake lock $lock" >&2; exit 5; }
  flock -n 9 || { echo "release.sh: waiting for the bake lock $lock (another bake runs)"; flock 9; }
  export BAKE_LOCK_HELD=1
fi
# A trial's keep folder: its own, named by DIR (never one of the release's)
tkeep=""
(( trial && keep && from == 1 )) && tkeep="$keeps/trials/$(basename "$(realpath -m "$out")")"
# The keep folder of the bake DIR holds now (by its manifest key), unless --full: this run continues in it (the incremental start).
kept=""
if (( keep && ! full && from == 1 )); then
  if [[ -n "$tkeep" ]]; then
    kept="$(python3 bake/stale.py trial-keep "$world" 2>/dev/null)"
    # a first trial: DIR becomes a copy of data/world's release and the keep a copy of that release's keep (its runs are only read)
    if [[ -z "$kept" ]] && (( run )) && python3 bake/stale.py seed "$tkeep" "$world"; then kept="$tkeep"; fi
  else
    kept="$(python3 bake/stale.py keep "$world" 2>/dev/null)"
  fi
fi
# The Arda inputs: store_paths.arda(), the one resolver (a worktree finds the main checkout's store, not bake.json's relative root).
arda="$(python3 tools/store_paths.py arda)"
# BAKE.10 G2: the probe (see the header): the Godot steps again, their outputs held by content against the bake's; nothing is baked.
if (( probe )); then
  (( from == 1 )) || { echo "release.sh: --probe takes no --from" >&2; exit 5; }
  pk="$kept"
  if [[ -z "$pk" ]]; then
    if (( trial )); then pk="$(python3 bake/stale.py trial-keep "$world" 2>/dev/null)"; fi
    [[ -n "$pk" ]] || pk="$(python3 bake/stale.py keep "$world" 2>/dev/null)"
  fi
  if [[ -z "$pk" || ! -f "$pk/state.json" ]]; then
    fallback="${out:-$SCRATCH/probe-trial}"
    echo "probe: no kept release for $world's bake: falling back to a trial bake into $fallback"
    if (( run )); then exec "$0" --run "--out=$fallback" "--map=$map"; fi
    exec "$0" --dry-run "--out=$fallback" "--map=$map"
  fi
  probed="$(mktemp -d "$SCRATCH/probe.XXXXXX")"
  (( run )) && trap 'rm -rf "$probed"' EXIT
  pstart=$(date +%s)
  declare -a ptimes=()
  # steps 3 and 4, the Godot inputs (the reading facts are Python, and no Godot step reads them): recipe.py's own commands. Every Godot
  # step's output is probed (stale.PROBED; FIX.428: without the edges a change of the edge step's code landed with no bake).
  pedges=() ppeople=()
  while IFS=$'\t' read -r title line; do
    [[ "$title" == "people"* || "$title" == "bake facts"* || "$title" == "edges"* ]] || continue
    eval "words=($line)"
    pstep=3; [[ "$title" == "people"* ]] && pstep=2
    echo "[$pstep] probe: $title"; printf '    nice -n %s %q' "$NICE" "${words[0]}"; printf ' %q' "${words[@]:1}"; echo
    (( run )) || continue
    t=$(date +%s); nice -n "$NICE" "${words[@]}" > "$probed/step$pstep.log" 2>&1 \
      || { echo "    FAILED; the end of its log:" >&2; tail -n 25 "$probed/step$pstep.log" | sed 's/^/      /' >&2; exit 1; }
    if [[ "$title" == "edges"* ]]; then ptimes+=("edges, settle + census: $(( $(date +%s) - t )) s"); pedges=("edges=$probed/edges.json.gz")
    elif [[ "$title" == "people"* ]]; then ppeople=("people=$probed/people.json"); fi
  done < <(python3 bake/recipe.py inputs "--map=$map" "--work=$probed")
  pledges=()
  if [[ -d "$pk/land" ]]; then
    # FEAT.517: the probe's edge table answered by the kept stage-1 land, as step 6 answers the release's; FIX.795: the cave shell's rooms
    # from it; then the ledges and the way records on that land, ONE Godot run (bake_ways.gd --ledges), as step 6 runs them
    mapfile -t ways_command < <(python3 bake/recipe.py ways "--map=$map" "--land=$pk/land" "--out=$probed/ways.json.gz" "--shell=$probed/shell_rooms.json" \
      "--edges=$probed/edges_land.json.gz" "--people=$probed/people.json" "--ledges=$probed/ledges.json")
    echo "[6] probe: ledge courses and way records on the kept stage-1 land"; printf '    nice -n %s' "$NICE"; printf ' %q' "${ways_command[@]}"; echo
    if (( run )); then
      t=$(date +%s)
      python3 -m bake.transform_edge_land "--map=$map" "--land=$pk/land" "--out=$probed/edges_land.json.gz" > "$probed/step6.log" 2>&1 \
        && python3 -m bake.way_records shell-rooms "--edges=$probed/edges_land.json.gz" "--map=$map" "--out=$probed/shell_rooms.json" >> "$probed/step6.log" 2>&1 \
        && nice -n "$NICE" "${ways_command[@]}" >> "$probed/step6.log" 2>&1 \
        || { echo "    FAILED; the end of its log:" >&2; tail -n 25 "$probed/step6.log" | sed 's/^/      /' >&2; exit 1; }
      ptimes+=("edges on the land, ledges + ways: $(( $(date +%s) - t )) s")
      pledges=("ledges=$probed/ledges.json" "ways=$probed/ways.json.gz" "edge_land=$probed/edges_land.json.gz")
    fi
  else
    echo "probe: no stage-1 land in $pk: the ledges are not probed"
  fi
  (( run )) || { echo "probe: a dry run (--probe runs it)"; exit 0; }
  # the readings' facts (Python, step 2) are not made again: held only where the bake's file is there (a pulled checkout has none)
  preadings="data/world/reading_facts.json"; (( trial )) && preadings="$pk/reading_facts.json"
  [[ -f "$preadings" ]] && preadings=("readings=$preadings") || preadings=()
  python3 bake/stale.py probe "$world" --keep "$pk" --state "$pk/state.json" "map=$map" "arda=$arda" "settle=$probed/settle_input.json" \
    "census=$probed/census_storyoff.json" "${pedges[@]}" "${ppeople[@]}" "${preadings[@]}" "${pledges[@]}" | tee "$probed/verdict.txt"
  code=${PIPESTATUS[0]}
  echo "probe: $(( $(date +%s) - pstart )) s ($(IFS=,; echo "${ptimes[*]}"))"
  (( code == 0 )) && exit 0 || exit 3
fi
if (( run )); then
  if [[ -n "$kept" ]]; then
    work="$kept"
    # while it runs the state is state.json.running (stale.py save writes state.json after the verify; a failure, below, the
    # failed attempt's state)
    mv "$work/state.json" "$work/state.json.running" 2>/dev/null
  elif [[ -n "$tkeep" ]]; then
    rm -rf "$tkeep" && mkdir -p "$tkeep" && work="$tkeep"
  elif (( keep && ! trial )); then
    mkdir -p "$keeps" && work="$(mktemp -d "$keeps/$(date +%Y%m%d-%H%M%S).XXXX")"
  elif [[ -n "${RELEASE_WORK:-}" ]] && (( trial )); then
    # FEAT.517 proofs: a trial --no-keep's scratch folder named and kept (an empty or new folder), to compare two bakes' inputs
    mkdir -p "$RELEASE_WORK" && [[ -z "$(ls -A "$RELEASE_WORK")" ]] || { echo "release.sh: RELEASE_WORK=$RELEASE_WORK is not empty" >&2; exit 5; }
    work="$RELEASE_WORK"
  else
    work="$(mktemp -d "$SCRATCH/release-bake.XXXXXX")"
    trap 'rm -rf "$work"' EXIT
  fi
else
  if [[ -n "$kept" ]]; then work="$kept"; elif [[ -n "$tkeep" ]]; then work="$tkeep"
  elif (( keep && ! trial )); then work="$keeps/<when>"; else work="$SCRATCH/release-bake.XXXXXX"; fi
fi
settle="$work/settle_input.json" census="$work/census_storyoff.json" land="$work/land" ledges="$work/ledges.json" people="$work/people.json"
# FIX.880: a release that fails keeps what it made. Failed after stage 1 (a Godot step, the world bake's own rule checks, found land,
# the verify): the keep folder gets the failed attempt's state (bake/stale.py attempt: what it baked from, stage 1's run, stage 2's
# run as far as it got), and the next release into the same world continues in this folder from where stale.py plan says the change
# since starts (no later than the stage stage 2 stopped in). Failed before stage 1 ran: the state it continued from is put back.
# Decided by `finished` (set just before the last exit 0), never by $?: a release killed by SIGTERM or SIGHUP runs this trap with
# $? 0. Nothing once `saved` (stale.py save wrote the verified release's state: a failed store push after it keeps that state).
current=0 finished=0 saved=0
attempt_kept() {
  local code=$? r1=- r2=-
  (( finished || saved )) && return "$code"
  if (( current >= 6 )); then
    if [[ "${start1:-}" == skip ]]; then r1="${run1:-}"; else r1="$(run_of "$work/step5.log")"; fi
    if (( current >= 7 )); then
      if [[ "${start2:-}" == skip ]]; then (( current > 7 )) && r2="${run2:-}"; else r2="$(run_of "$work/step7.log")"; fi
    fi
    [[ -d "$r1" ]] || r1=-
    [[ -n "$r2" && -d "$r2" ]] || r2=-
    python3 bake/stale.py attempt "$work" "$world" "$current" "$r1" "$r2" "map=$map" "arda=$arda" "settle=$settle" "census=$census" \
      "edges=$edges_file" "readings=$readings_file" "ledges=$ledges" "ways=$work/ways.json.gz" "people=$people" >&2
  elif (( current < 5 )) && [[ -f "$work/state.json.running" ]]; then
    mv "$work/state.json.running" "$work/state.json"
  fi
  return "$code"
}
(( run && keep && ! trial && from == 1 )) && trap attempt_kept EXIT
facts=() readings=() out_of=("") readings_file="data/world/reading_facts.json"
(( trial )) && facts=(--facts-out "$work/reading_facts.json") readings=("$work/reading_facts.json") out_of=("$out") readings_file="$work/reading_facts.json"
# The planner's file is held against the bake only when this run planned it (a rerun --from=8 has lost it with the scratch folder).
held=(); (( from <= 6 )) && held=(--ledges "$ledges")
began=$(date +%s)
declare -a times=()

# step N TITLE COMMAND...: print it; with --run, run it at NICE (its output to its log in the scratch folder, the tail shown on
# failure) and print its wall time.
step() {
  local number="$1" title="$2"; shift 2
  local line; printf -v line '%q ' "$@"
  if (( number < from )); then echo "[$number] $title: skipped (--from=$from)"; return 0; fi
  echo "[$number] $title"
  echo "    nice -n $NICE $line"
  (( run )) || return 0
  current="$number"
  local log="$work/step${log_tag:-$number}.log" start=$(date +%s) code
  # FEAT.517: the store (on unless BAKE_STORE_WRAP=0) puts the step's output files into the piece store (bake/bake_store_driver.py: split, put, export)
  if (( store_wrap )); then
    python3 -m bake.bake_store_driver before "--title=$title" "--work=$work" "--out=$world" > "$log" 2>&1; code=$?
    if (( code == 10 )); then   # the step's input kinds did not change and its code key is equal: not run, its files are back from the pieces
      grep '^store: ' "$log" | sed 's/^/    /'
      times+=("[$number] $title: skipped (nothing it reads changed)"); echo "    skipped (nothing it reads changed)"; return 0
    fi
    (( code == 0 )) || { cat "$log" >&2; exit 1; }
  fi
  nice -n "$NICE" "$@" > "$log" 2>&1
  code=$?
  if (( code == 0 )) && (( store_wrap )); then
    python3 -m bake.bake_store_driver after "--title=$title" "--work=$work" "--out=$world" >> "$log" 2>&1 || code=$?
    grep '^store: ' "$log" | tail -n 3 | sed 's/^/    /'
  fi
  local wall=$(( $(date +%s) - start ))
  times+=("[$number] $title: $wall s")
  if (( code != 0 )); then
    echo "    FAILED (exit $code after $wall s); the end of its log:" >&2
    tail -n 25 "$log" | sed 's/^/      /' >&2
    cp "$log" "$SCRATCH/release-bake-step$number.log" 2>/dev/null && echo "    the whole log: $SCRATCH/release-bake-step$number.log" >&2
    exit 1
  fi
  echo "    done in $wall s"
}

skip() { echo "[$1] $2: left out ($3)"; }

# the edge table the land stages read: the edge step's (no land) for stage 1, then the same answered by stage 1's land (step 6, FEAT.517)
edges_file="$work/edges.json.gz"
# plan STAGE [NAME=PATH...]: stale.py's start for that stage of the bake (`start run why`), `full` without a kept release
plan() {
  local stage="$1"; shift
  if [[ -z "$kept" ]] || (( ! run )); then echo "full - $( [[ -n "$kept" ]] && echo "decided after step 3" || echo "no kept release (--full, a trial without --keep, or none for $world's bake)")"; return; fi
  python3 bake/stale.py plan "$world" --keep "$work" --state "$work/state.json.running" --stage "$stage" "map=$map" "arda=$arda" "settle=$settle" "census=$census" "edges=$edges_file" \
    "people=$people" "readings=$readings_file" "$@" | awk '/^stage/ { s = $2; r = $3 } /^why / { sub(/^why /, ""); w = $0 } END { print s, r, w }'
}
# the run folder a bake's log names (`  snapshot NAME: RUN (Ns)`, any stage)
run_of() { sed -n 's/^  snapshot [a-z_]*: \(.*\) ([0-9]*s)$/\1/p' "$1" | tail -n 1; }

if (( run )) && (( store_wrap )); then
  python3 -m bake.bake_store_driver begin "--map=$map" "--work=$work" "--out=$world" || exit 1
fi
echo "release bake of $world from $map$( (( run )) || echo ' (a dry run: --run runs it)')$( [[ -n "$kept" ]] && echo ", continuing the kept release in $work")"
if (( found )); then step 1 "found pass 1" tools/found_refresh.sh "--map=$map"; else skip 1 "found pass 1" "$( (( trial )) && echo "a trial --out" || echo "--no-found")"; fi
# Steps 2-4, the inputs (recipe.py inputs): one shell-quoted command per line, read back into words. The people step (O1) is part of
# step 2 (Python, seconds, before any Godot step): its own log, step2p.log.
number=2
while IFS=$'\t' read -r title line; do
  eval "words=($line)"
  # FEAT.517 F3: under the store's driver its `begin` was the bake's one ingest; the transformer steps read the inputs and put none
  if (( store_wrap )) && [[ "$title" == "people"* || "$title" == "reading facts"* ]]; then words+=(--no-ingest); fi
  if [[ "$title" == "people"* ]]; then log_tag=2p step 2 "$title" "${words[@]}"; continue; fi
  step "$number" "$title" "${words[@]}"
  number=$(( number + 1 ))
done < <(python3 bake/recipe.py inputs "--map=$map" "--work=$work" "${facts[@]}")
# The two stages (fix10 round 4): the ledges are planned by the client's planner on the land they will be cut into, so stage 1 bakes
# that land without them, ledge_input.gd plans on it, and stage 2 bakes the same inputs again with the notch (the last land pass) and
# ships ledges.json. Without stage 2's --ledges the release ships no ledge and the client draws a ladder up every such face.
# --surface-resume (FEAT.107): stage 1 keeps the surface's state before the ledges' notch in the scratch folder, stage 2 reads it back
# (bake/surface_resume.py: the same inputs but the ledges, which count only from the notch on), so stage 2 does not solve the surface again
# Stage 2 differs from stage 1 only from fine_field on (the notch; the story passes run with the surface off), so it starts from
# stage 1's snapshot of `land` (FEAT.107): stage 1 always keeps its snapshots (in the keep folder, or the scratch folder removed at the
# end); the run's folder is read from its log.
runs=("MUME_BAKE_RUNS=$work/runs")
world_snaps=(); (( keep )) && world_snaps=(--snapshots)
bake_command() {  # bake_command TIER [extra recipe.py options]: the bake's argv, one word per line, as recipe.py has it
  local tier="$1"; shift
  mapfile -t command < <(python3 bake/recipe.py command "$tier" "--map=$map" "--settle=$settle" "--census=$census" "--edges=$edges_file" "--people=$people" "--arda=$arda" \
    ${readings[0]:+"--readings=${readings[0]}"} "--resume=$work/surface" "$@")
}
# FEAT.517 (the reshaping's final merge): under the store (on unless BAKE_STORE_WRAP=0) the tiled steps are pieces (bake/tile_keep.py --tile-pieces): the
# surface's tiles and passes, both stages' planes and paint tiles and the side pieces' keys are computed again
# only where what they read changed; without the store every tile is solved (the FEAT.163 keep folders, touched area and seal are gone)
# (bake-speed 12-03: stage 1 reads the desolation record of the folder stage 2 bakes into, --world: one record, the same ridges in both stages,
# so that --surface-resume hits; before, stage 1 read none and stage 2 the release's, and every release solved the surface twice)
tiles_args=("--world=$(realpath -m "$world")") world_tiles=()
(( store_wrap )) && tiles_args+=("--tile-pieces=land") && world_tiles+=("--tile-pieces=world")
(( from <= 5 )) && read -r start1 run1 why1 < <(plan 1)
(( from <= 5 )) || start1=full run1=- why1=""
[[ -n "$kept" ]] && (( run && from <= 5 )) && echo "    stage 1 starts: $start1 ($why1)"
landrun="$work/runs/<stage 1's run>"
(( run )) && touch "$work/stage1.began"
case "$start1" in
  skip) skip 5 "land bake (stage 1, no ledges)" "nothing it reads changed since the kept release"; landrun="$run1" ;;
  full) bake_command release-land "--out=$land" "${tiles_args[@]}"
        step 5 "land bake (stage 1, no ledges)" env "${runs[@]}" "${command[@]}" ;;
  *)    bake_command release-land "--out=$land" "--from-stage=$start1" "--snapshot-run=$run1" "${tiles_args[@]}"
        step 5 "land bake (stage 1, no ledges) from $start1" env "${runs[@]}" "${command[@]}" ;;
esac
# FEAT.223 J3: stage 1 leaves out the paint and the side pieces (--lean-land); the ledges step reads the land alone (BakeFolder: world.json,
# heights.json, massifs.json, sea_mask.json and the files world.json names). Fail loudly if what it reads is missing, or (when stage 1 ran
# in this run) not this run's. Here, after stage 1, not in the probe branch, where $land and $work are not set yet (FIX of the review 11-10).
if (( run && from <= 6 )); then
  for file in world.json heights.json height_fine.bin surface.json; do     # surface.json: the plates the way records stand on (FIX.795)
    [[ -s "$land/$file" ]] || { echo "release.sh: stage 1 left no $land/$file, which the ledges step reads" >&2; exit 1; }
    (( from > 5 )) || [[ "$start1" == skip || "$land/$file" -nt "$work/stage1.began" ]] \
      || { echo "release.sh: $land/$file is not from this run's stage 1" >&2; exit 1; }
  done
fi
# FEAT.517 (the user, 2026-12-05: "Lets try to break it and make the map reproducible"): the edge step read no land; the records that asked
# the land (a river's bank, a water room's side onto land, a shore) are answered here by stage 1's land, with the game's own LandAsk code
# (bake/steps/edge_land.gd); the ways, stage 2 and the shipped table read the answered table
edges_land="$work/edges_land.json.gz"
step 6 "edges on the land (the edge table answered by stage 1's land)" python3 -m bake.transform_edge_land "--map=$map" "--land=$land" "--out=$edges_land"
edges_file="$edges_land"
# FIX.795: every way up or down placed once, by the rules, on that land (bake/steps/bake_ways.gd); stage 2 fits them on its plates and the
# cave shell seats them (bake/way_records.py), into the world's ways.json.gz. The ledges' courses planned on the same land in the same
# Godot run (one run per layout, bake reshaping round 2 D: bake_ways.gd --ledges, first, as ledge_input.gd's own start plans them). The
# run writes the way records as a dot file (the store's driver lists it under no step) and the way records step puts it in place: the
# ledges stay the ledge step's pieces, the way records the way step's.
ways="$work/ways.json.gz" shell_rooms="$work/shell_rooms.json"
step 6 "the cave shell's rooms (for the way records)" python3 -m bake.way_records shell-rooms "--edges=$edges_file" "--map=$map" "--out=$shell_rooms"
mapfile -t ways_command < <(python3 bake/recipe.py ways "--map=$map" "--land=$land" "--out=$work/.ways.json.gz" "--shell=$shell_rooms" "--edges=$edges_file" \
  "--people=$people" "--ledges=$ledges")
step 6 "ledge courses and the way records on that land (one Godot run)" "${ways_command[@]}"
step 6 "way records on that land, put in place" mv -f "$work/.ways.json.gz" "$ways"
if (( run && from <= 7 )) && [[ "$start1" != skip ]]; then   # a rerun from 8 has no stage-1 run to name
  landrun="$(run_of "$work/step5.log")"
  [[ -d "$landrun" ]] || { echo "release.sh: no land snapshot named in $work/step5.log" >&2; exit 1; }
fi
(( from <= 7 )) && read -r start2 run2 why2 < <(plan 2 "ledges=$ledges" "ways=$ways")
(( from <= 7 )) || start2=full run2=- why2=""
[[ -n "$kept" ]] && (( run && from <= 7 )) && echo "    stage 2 starts: $start2 ($why2)"
worldrun=""
case "$start2" in
  skip) bake_command release-world "--out=${out_of[0]}" "--ledges=$ledges" "--ways=$ways" "--snapshot-run=$landrun"
        step 7 "world bake (stage 2): nothing it reads changed, its manifest written again" "${command[@]}" --manifest-only
        worldrun="$run2" ;;
  full) bake_command release-world "--out=${out_of[0]}" "--ledges=$ledges" "--ways=$ways" "--snapshot-run=$landrun" "${world_snaps[@]}" "${world_tiles[@]}"
        step 7 "world bake (stage 2, the ledges notched)" env "${runs[@]}" "${command[@]}" ;;
  *)    bake_command release-world "--out=${out_of[0]}" "--ledges=$ledges" "--ways=$ways" "--snapshot-run=$run2" "--from-stage=$start2" "${world_snaps[@]}" "${world_tiles[@]}"
        step 7 "world bake (stage 2, the ledges notched) from $start2" env "${runs[@]}" "${command[@]}" ;;
esac
(( run && keep && from <= 7 )) && [[ "$start2" != skip ]] && worldrun="$(run_of "$work/step7.log")"
# The placement answers on this bake's land (a bake OUTPUT, so also in a trial): MUME_WORLD_FINE points the Godot step's land at the folder.
land_env=(); (( trial )) && land_env=("MUME_WORLD_FINE=$(realpath -m "$out")")
step 8 "found land" env "${land_env[@]}" ./run.sh --headless --no-header --script tools/found.gd -- "--map=$map" land
# found_land.json is a file of the world pack the bake's manifest names: written again now that the file exists (nothing else is baked)
bake_command release-world "--out=${out_of[0]}" "--ledges=$ledges" "--ways=$ways" "--snapshot-run=$landrun"
step 9 "manifest again" "${command[@]}" --manifest-only
# FIX.686: only a passed verify stamps the world publishable (verified.json names this manifest's sha256; tools/store_check.py
# world-pending refuses a world without it). Step 9 wrote the manifest before verify: an older stamp is removed first.
(( run && from <= 10 )) && rm -f "$world/verified.json"
if (( verify )); then
  step 10 "verify" python3 tools/world_bake.py --verify "$world" "${held[@]}"
  if (( run && from <= 10 )); then python3 tools/store_check.py verified "$world" || { echo "release: the verify stamp was not written" >&2; exit 1; }; fi
else skip 10 "verify" "--no-verify: tools/preview_bake.sh --verify runs it later"; fi
# the preflight's side probe keeps this verified release's bake-only files (sides.json, ...) by its key: the keep below is rewritten by the
# next bake, so the first package after a release must not depend on it (ADR 0241). A warning only: the probe then says it did not run.
if (( run && verify && ! trial )); then python3 tools/preflight.py sides-save "$world" || echo "release: warning: the side probe's copy was not kept"; fi
# the keep folder now names this bake (its manifest key) and the runs it was made of; the newest two keep folders stay
if (( run && keep )); then
  if (( from == 1 )) && [[ -d "$landrun" && -d "$worldrun" ]]; then
    if [[ -n "$tkeep" ]]; then
      python3 bake/stale.py save "$work" "$world" "$landrun" "$worldrun" && python3 bake/stale.py prune-trials && echo "release: kept for the next trial into $world in $work"
    else
      python3 bake/stale.py save "$work" "$world" "$landrun" "$worldrun" 2 && saved=1 && echo "release: kept for the next release in $work"
    fi
  else
    echo "release: not kept (a rerun --from=$from, or a stage's run is not known): the next release starts over"
  fi
fi
# RELEASE_PUSH_ARGS: words for the push (land.sh --bake passes --take-mine: a world pushed by a package that never landed is replaced)
if (( push )); then step 11 "store push" tools/store.sh push ${RELEASE_PUSH_ARGS:-}; else skip 11 "store push" "$( (( trial )) && echo "a trial --out" || echo "--no-push")"; fi
# aloud, last, where it is read: the ways in the bake gave no setting (tools/entrance_report.py; a warning, never a failure)
(( run )) && python3 tools/entrance_report.py "$world" || true
if (( run )); then
  echo "release bake: every step ran in $(( $(date +%s) - began )) s"
  printf '  %s\n' "${times[@]}"
  (( trial )) || echo "release bake: nothing is committed; commit by name: $(python3 bake/manifest.py commits)"
fi
(( run )) && (( store_wrap )) && python3 -m bake.bake_store_driver end "--work=$work"
finished=1
exit 0
