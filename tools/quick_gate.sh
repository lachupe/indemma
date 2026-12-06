#!/usr/bin/env bash
# The quick gate (2026-10-07, the user: "what can we do to reduce this time to 30 seconds?"): ALL a session runs
# before it hands a branch over. No fast tier, no map tests, no picks of its own: tools/verifier.sh runs those on
# main, in the background, and names the landing that broke a test.
#
#   tools/quick_gate.sh [--base=REV] [--no-fetch] [--no-cache] [--map=/path/to/arda.xml] [name_smoke ...]
#   tools/quick_gate.sh --auto [--dry-run] [...]     the tests chosen from the diff (tools/gate_auto.py), see AUTO below
#   tools/quick_gate.sh --record-main                at a clean origin/main: run the map tier and keep its result (F)
#
# It refuses to run (before any test) on: an unknown test name (exit 5, "no test tests/NAME.gd", said first); an unmerged
# index or a conflict marker in the changed files (exit 1: on 2026-10-22 a gate ran 160 tests on a conflicted merge and
# printed a near-pass). No cap on how many files a branch changes (the user, 2026-11-30: "Remove the limit"; a package's
# branches change hundreds); --max-files is accepted and ignored. The base is taken after `git fetch origin main` (--no-fetch: offline;
# a fetch that fails warns and goes on with the ref as last fetched).
#
# AUTO (docs/tasks/agent-efficiency/PLAN.md, A): --auto adds the tests tools/gate_auto.py picks from the diff to those
# named. A change to the bake (bake/, world_bake.py, data/world/) also runs a trial bake (tools/preview_bake.sh --stale --verify,
# ending in world_bake.py --verify) and the map tier against it (MUME_WORLD_FINE, no cache), and says which reds are
# new on the branch and which main has too (tools/gate_results.py: main's map-tier result, kept per main commit and tree outside
# the repo; --record-main stores it). Docs only: no test. --dry-run (it implies --auto) prints only what it would run and why.
# Every run leaves a record for HEAD (`<git common dir>/gate-results/<sha>.json`: tools/handover_check.sh reads it).
#
# It checks, for the files this branch changes against its merge base with origin/main (as last fetched; --base names
# another), committed or not, untracked files included:
#
#   1. every changed *.json parses;
#   2. every GDScript file of the project compiles: tests/scripts_compile_smoke.gd, one headless Godot that loads
#      them all (only when a .gd file or project.godot changed, or it is named);
#   3. the Python test modules the change needs (tools/pick_tests.py --python-modules: a changed test module, those
#      whose imports reach a changed tool, those whose code names a changed file's path, those a `# guards:` glob
#      gives it), beside the Godot, through tools/py_tests.sh (a process per module, PYTHON_JOBS at a time); the
#      whole of python_unittests is the verifier's;
#   4. the test files the branch changed or added (tests/*_smoke.gd), but those of the nightly, live and parked tiers (tests/tiers.txt:
#      checks by the clock, long full runs, a running MMapper, parked by the user; FEAT.37), and the tests named on the command line;
#   5. the picker's ALWAYS pair (tools/pick_tests.py --always: architecture_smoke, overlay_source_smoke; they check
#      rules over the whole tree and the shipped layers' sources, a few seconds in one Godot) when a .gd file, a .json
#      under data/ or tests/, or project.godot changed. On 2026-10-08 a landing passed this gate and left
#      architecture_smoke red on main;
#   6. no *.uid file is left untracked. Godot 4.4+ writes NAME.gd.uid beside every script and shader and the
#      project commits them: a script landed without its .uid gets another id on each machine (204 stood untracked
#      on 2026-10-08). The gate fails and names them: `git add` them with their scripts.
#      It also requires, for every new or renamed .gd/.gdshader against the base (tools/uid_check.py), its .uid to be
#      tracked, importing once to generate one that is absent on disk (2026-11-28: two packages failed on a .uid no import had made).
#
# 2, 4 and 5 are one tests/run_all.sh --jobs=N (N = GATE_JOBS (tools/machine.sh), else min(tools/godot_slot.sh --limit, 6)): run_all keeps
# serial/idle/xvfb/own tests to their constraints whatever N, and they go through the machine's Godot slots
# (tools/godot_slot.sh), which bound all sessions together, and the result cache (tools/test_cache.py): a test green on the same tree is CACHED, not run; --no-cache runs it.
#
# In a worktree it first runs tools/worktree_setup.sh --check and, when the import cache, a pack or a native library
# is missing, the setup once; still not ready: exit 75 and one line (S1b).
# Exit code 0 when all of it passed, 1 when something failed, 75 when the only trouble is that no Godot slot came
# (NOSLOT: not a failure, run it again) or the worktree is not ready, 5 for a usage error. The logs are in the folder the last line names.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # the machine's settings (NICE, SCRATCH (TMPDIR), GATE_JOBS) and the shared helpers (ready_or_stop): tools/lib/machine.sh
base="" map="" nocache=() named=() fetch=1 auto=0 dry=0 record_main=0
for argument in "$@"; do
  case "$argument" in
    --base=*) base="${argument#--base=}" ;;
    --no-fetch) fetch=0 ;;
    --auto) auto=1 ;;
    --dry-run) auto=1 dry=1 ;;
    --record-main) record_main=1 ;;
    --max-files=*) ;;   # the cap is gone (2026-11-30); accepted so older callers still run
    --map=*) map="$argument" ;;
    --no-cache) nocache=(--no-cache) ;;
    -*) echo "quick_gate.sh: unknown argument $argument" >&2; exit 5 ;;
    *) named+=("$(basename "${argument%.gd}")") ;;
  esac
done
# An unknown test name stops the gate before anything runs (it used to fail the whole gate after the others had passed).
unknown=0
for name in "${named[@]}"; do
  [[ -f "tests/${name%%@*}.gd" ]] || { echo "quick_gate: no test tests/${name%%@*}.gd (nothing was run)" >&2; unknown=1; }
done
(( unknown == 0 )) || exit 5
# An unmerged index: a merge that conflicted and was not finished.
unmerged="$(git ls-files -u | cut -f 2 | sort -u)"
if [[ -n "$unmerged" ]]; then
  echo "quick_gate: FAILED: unmerged paths (finish or abort the merge; nothing was run):" >&2
  printf '%s\n' "$unmerged" | head -n 10 | sed 's/^/quick_gate:   /' >&2
  exit 1
fi
began=$(date +%s)
out="${GATE_OUT_DIR:-$TMPDIR/indemma-gate-$$}"   # GATE_OUT_DIR: a caller that reads gate.json (tools/remote_gate.sh) names the folder
mkdir -p "$out"
# S1b: in a worktree, the import cache, the packs and the native libraries must be there; else set up once, or stop
# (ready_or_stop, tools/lib/machine.sh).
(( dry )) || ready_or_stop "$out/ready.txt"
if [[ -z "$base" ]]; then
  if (( fetch )) && ! timeout 60 git fetch -q origin main 2> "$out/fetch.err"; then
    echo "quick_gate: WARN: git fetch origin main failed ($(tail -n 1 "$out/fetch.err")); the base is origin/main as last fetched"
  fi
  base="$(git merge-base origin/main HEAD 2>/dev/null)" || { echo "quick_gate.sh: no merge base with origin/main; give --base=REV" >&2; exit 5; }
fi
{ git diff --name-only "$base" --; git ls-files --others --exclude-standard; } | sort -u > "$out/changed.txt"
changed_count="$(grep -c . "$out/changed.txt")"
# A conflict marker left in a changed file (a conflicted merge that was committed or staged).
markers="$(git diff --check "$base" -- 2>/dev/null | grep -i 'conflict marker' | head -n 10)"
if [[ -n "$markers" ]]; then
  echo "quick_gate: FAILED: conflict markers in the changed files (nothing was run):" >&2
  printf '%s\n' "$markers" | sed 's/^/quick_gate:   /' >&2
  exit 1
fi
if (( auto )); then
  # BAKE.10 G3: a change only the Godot steps reach runs the probe (release.sh --probe, about a minute) first; the trial bake only when an output changed
  probe_flag="--probe"; (( dry )) && probe_flag=""
  python3 tools/gate_auto.py "--files-from=$out/changed.txt" "--write=$out/auto" $probe_flag; auto_code=$?
  (( auto_code == 0 )) || { echo "quick_gate: FAILED: the bake probe (above)" >&2; exit $(( auto_code == 1 ? 1 : 5 )); }
  if (( dry )); then echo "quick_gate: dry run: nothing was run"; exit 0; fi
  mapfile -t named < <(printf '%s\n' "${named[@]}" "$(cat "$out/auto/tests.txt")" | awk 'NF && !seen[$0]++')
fi
gate_jobs() {
  local jobs="$GATE_JOBS"   # machine.conf or the environment; empty: from the slot limit
  if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then
    jobs="$(tools/godot_slot.sh --limit 2>/dev/null)"
    [[ "$jobs" =~ ^[1-9][0-9]*$ ]] || jobs=1
    (( jobs > 6 )) && jobs=6
  fi
  echo "$jobs"
}
# F: keep main's map-tier result for the commit this tree is at (clean, equal to origin/main).
if (( record_main )); then
  [[ -z "$(git status --porcelain --untracked-files=no)" ]] || { echo "quick_gate: --record-main needs a clean tree" >&2; exit 5; }
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || { echo "quick_gate: --record-main runs at origin/main; HEAD is $(git rev-parse --short HEAD), origin/main $(git rev-parse --short origin/main)" >&2; exit 5; }
  tests/run_all.sh --tier=map --jobs="$(gate_jobs)" "--out=$out/main-map" ${map:+"$map"} --no-cache > "$out/main-map.log" 2>&1
  code=$?
  (( code == 75 )) && { echo "quick_gate: NO SLOT (not a failure; run it again)"; exit 75; }
  [[ -s "$out/main-map/results.txt" ]] || { echo "quick_gate: FAILED: the map tier left no results; $out/main-map.log" >&2; exit 1; }
  grep -qE ' (NOSLOT|75)( |$)' "$out/main-map/results.txt" && { echo "quick_gate: NO SLOT for some tests: not stored; run it again" >&2; exit 75; }
  echo "quick_gate: main $(git rev-parse --short HEAD) map tier: $(python3 tools/gate_results.py main-put "$out/main-map/results.txt" | tail -n 1)"
  python3 tools/gate_json.py get "$out/main-map/summary.json" line | sed 's/^/quick_gate: /'
  exit 0
fi
echo "quick_gate: $(grep -c . "$out/changed.txt") files changed against $(git rev-parse --short "$base")"
# BAKE.17: whether data/world is the bake of this tree's inputs and code (bake/stale.py, the one answer); a warning, never a failure
echo "quick_gate: $(python3 bake/stale.py 2>&1 | tail -n 1)"
status=0
# GATE_PHASE (the user, 2026-11-08: "If some tests would fail BEFORE bake - just run them before bake and not anymore after.
# If some tests would only fail after bake, run them only after bake."): `before` runs every check but those that read the
# baked world, `after` only those, unset both. A test reads the baked world when it is a smoke of the map tier (it loads
# data/world) or a Python module whose code names data/world/, props.json.gz or a readings_ layer. land.sh --bake runs
# `before` ahead of the bake and `after` behind it, so each test runs once.
phase="${GATE_PHASE:-}"; unset GATE_PHASE   # for this gate only, never for what it starts (test_quick_gate runs gates of its own)
reads_world() {
  local name="$1"
  if [[ "$name" == tests.* ]]; then grep -qE 'data/world/|"data", "world"|props\.json\.gz|readings_' "tests/${name#tests.}.py" 2>/dev/null; return; fi
  case "$name" in scripts_compile_smoke) return 1 ;; esac
  ! awk -v n="$name" '$1 == n && $2 == "fast" { found = 1 } END { exit !found }' tests/tiers.txt
}
in_phase() {
  [[ -z "$phase" ]] && return 0
  if reads_world "$1"; then [[ "$phase" == after ]]; else [[ "$phase" == before ]]; fi
}

# NEEDS BAKE (2026-11-15: branch gates were red on checks of the shipped world each time the branch itself needed the bake,
# and each time someone decided by hand that "it's the bake"). When bake/stale.py says data/world is stale against this tree
# (exit 1), a plain gate (no phase, no --auto trial) still runs every check, but a red one that reads the baked world
# (reads_world) is the bake's to settle: it is listed as waiting for the package's bake and does not fail the gate. The props
# layer's freshness check (tests.test_props_layer_fresh) waits likewise whenever it is red: the package bakes the layer
# (tools/land_package.sh). The landing holds every one of them after its bake (land.sh's `after` phase), so nothing is let
# through; the record says needs_bake and bake_reds, which tools/handover_check.py prints in the hand-over line.
# Where only the Godot code the bake runs changed (stale.py exit 3, "unknown until probed": a change of an edges script such as
# src/shared/rooms/way_sides.gd, 2026-12-04), the first red that reads the baked world asks stale.py --decide, the probe's one owner (about
# a minute; a passed probe is remembered): stale, the reds wait for the bake; fresh, they are red; the probe FAILED (4: a Godot step of the
# bake fails with this code), the gate fails with the probe's log named; unknown (3: no kept release, or a package runs), they wait for the
# bake with that said, and the landing's own probe or bake decides before its gate holds them.
needs_bake="" bake_reds=() stale_code=0 probe_failed=0
if [[ -z "$phase" && "$auto" == 0 && -f bake/stale.py ]]; then
  python3 bake/stale.py > "$out/stale.txt" 2>&1; stale_code=$?
  (( stale_code == 1 )) && needs_bake="$(tail -n 1 "$out/stale.txt")"
fi
decide_bake() {   # once, at the first red of the baked world when only the Godot code changed
  (( stale_code == 3 )) || return 0
  stale_code=0
  python3 bake/stale.py --decide > "$out/stale-decide.txt" 2>&1
  case $? in
    1) needs_bake="$(tail -n 1 "$out/stale-decide.txt")" ;;
    3) needs_bake="$(tail -n 1 "$out/stale-decide.txt") (unknown: the landing's probe decides)" ;;
    4) probe_failed=1 ;;
  esac
  echo "quick_gate: bake probe for a red of the baked world: $(tail -n 1 "$out/stale-decide.txt")"
}
# A KILLED TEST IS NEVER THE BAKE'S (Fable's lane-4 review, 2026-12-04: a test the HANG stopper ended, exit 143, was listed as
# waiting for the bake and the gate passed). Both kinds of stop are red and never NEEDS BAKE; stopped_red says which, in one line:
# - TIMED OUT: exit 124, or 137 on a TIMEOUT line (run_all.sh's hard kill after it): the test ran over its own limit, which a
#   hang or slowdown of the branch usually causes (Fable's r127 review, F3): run it alone.
# - KILLED: 129, 130, 143 or 137 otherwise (HUP, INT, TERM, KILL from outside): not the branch's red; run the gate again. The
#   HANG stopper's own lines in godot-slots/runs.log since this gate began are shown under it.
# The one place a result code is read as a stop. $1 the name, $2 the code, $3 the rest of its results line; 1 when no stop.
stopped_red() {
  if [[ "$2" == 124 || ( "$2" == 137 && "$3" == *TIMEOUT* ) ]]; then
    echo "quick_gate: TIMED OUT: $1 (exit $2: ran over its limit; may be the branch's: run it alone)"
  elif [[ "$2" =~ ^(129|130|137|143)$ ]]; then
    echo "quick_gate: KILLED: $1 (exit $2: stopped from outside, by the HANG stopper or a signal; not a red of the branch and not the bake's: run the gate again)"
    hang_lines
  else
    return 1
  fi
  return 0
}
hang_said=0
hang_lines() {   # once: the HANG stopper's lines in runs.log written since this gate began
  (( hang_said )) && return 0
  hang_said=1
  local runs="${GODOT_SLOT_DIR:-$(git rev-parse --git-common-dir)/godot-slots}/runs.log" since
  since="$(date -d "@$began" +%Y-%m-%dT%H:%M:%S)"
  awk -v s="$since" '$1 >= s && /HANG: stopped/' "$runs" 2>/dev/null | sed 's/^/quick_gate:   /'
  return 0
}
waits_for_bake() {   # a red check NAME that the package's bake settles
  [[ "$1" == tests.test_props_layer_fresh ]] && return 0
  reads_world "$1" || return 1
  decide_bake
  [[ -n "$needs_bake" ]]
}

# 1. The changed JSON files (and the syntax and .uid checks below: the `before` phase's, not again `after` the bake).
checks="$out/changed.txt"; [[ "$phase" == after ]] && { checks="$out/changed-none.txt"; : > "$checks"; }
json_bad=0 json_count=0
while read -r path; do
  [[ "$path" == *.json && -f "$path" ]] || continue
  json_count=$(( json_count + 1 ))
  if ! python3 -c 'import json, sys; json.load(open(sys.argv[1], encoding="utf-8"))' "$path" 2> "$out/json.err"; then
    json_bad=$(( json_bad + 1 ))
    echo "quick_gate: FAILED: $path does not parse: $(tail -n 1 "$out/json.err")"
  fi
done < "$checks"
(( json_bad == 0 )) || status=1
echo "quick_gate: json: $json_count changed, $json_bad broken"

# Cheap syntax checks also cover new tools with no selected test module. Python's
# compile() parses without importing modules or writing bytecode.
syntax_count=0 syntax_bad=0
while IFS= read -r path; do
  [[ -f "$path" ]] || continue
  case "$path" in
    *.sh) command=(bash -n -- "$path") ;;
    *.py) command=(python3 -c 'import sys, tokenize; p=sys.argv[1]; f=tokenize.open(p); compile(f.read(), p, "exec"); f.close()' "$path") ;;
    *) continue ;;
  esac
  syntax_count=$((syntax_count + 1))
  if ! "${command[@]}" 2> "$out/syntax.err"; then
    syntax_bad=$((syntax_bad + 1))
    echo "quick_gate: FAILED: syntax: $path"
    tail -n 4 "$out/syntax.err" | sed 's/^/quick_gate:   /'
  fi
done < "$checks"
(( syntax_bad == 0 )) || status=1
echo "quick_gate: syntax: $syntax_count changed scripts, $syntax_bad broken"

# gdlint on the changed GDScript files, no Godot (gdlintrc; tools/gdlint_check.py): only findings beyond
# tools/gdlint_baseline.json fail. gdformat --check on the same files is a report, never a failure (reformatting the
# tree would conflict with every open branch). Not installed (tools/dev_venv.sh): a WARN line, no failure.
grep -E '\.gd$' "$checks" > "$out/lint-files.txt"
if [[ ! -f tools/gdlint_check.py ]]; then
  :   # a checkout without the lint (the gate's own tests run it in a bare repository)
elif grep -qxE 'gdlintrc|tools/gdlint_(check\.py|baseline\.json)' "$checks"; then
  # The rules or the baseline changed: the whole tree against them (about a minute, still no Godot).
  python3 tools/gdlint_check.py check > "$out/gdlint.txt" 2>&1 || status=1
  sed 's/^/quick_gate: /' "$out/gdlint.txt"
elif [[ -s "$out/lint-files.txt" ]]; then
  python3 tools/gdlint_check.py check "--files-from=$out/lint-files.txt" > "$out/gdlint.txt" 2>&1 || status=1
  sed 's/^/quick_gate: /' "$out/gdlint.txt"
  python3 tools/gdlint_check.py format "--files-from=$out/lint-files.txt" 2>&1 | sed 's/^/quick_gate: /'
else
  echo "quick_gate: gdlint: no script changed"
fi

# 6. Every new or renamed script has its .uid tracked (tools/uid_check.py; 2026-11-28: a script added without its .uid passed
# this gate twice because no import had run in the worktree, so the .uid was not there to be seen). A .uid absent on disk
# is generated by one import through the slots, then named; the gate fails either way.
if [[ "$phase" != after ]]; then
  mapfile -t need_uids < <(python3 tools/uid_check.py "--base=$base")
  if (( ${#need_uids[@]} )); then
    status=1
    mapfile -t absent_uids < <(python3 tools/uid_check.py "--base=$base" --list-absent)
    if (( ${#absent_uids[@]} )); then
      echo "quick_gate: ${#absent_uids[@]} new script(s) have no .uid yet: importing once to generate it"
      flock .godot/import.lock tools/godot_slot.sh --exclusive ./run.sh --headless --import > "$out/uid-import.log" 2>&1
      import_code=$?
      (( import_code == 75 )) && { echo "quick_gate: NO SLOT (not a failure; run it again)"; exit 75; }
      (( import_code == 0 )) || echo "quick_gate: WARN: the import failed ($import_code); $out/uid-import.log"
    fi
    echo "quick_gate: FAILED: ${#need_uids[@]} new or renamed script(s) without a tracked .uid. Commit each with its script:"
    printf 'quick_gate:   git add %s\n' "${need_uids[@]:0:20}"
  else
    echo "quick_gate: uid: every new or renamed script has its .uid tracked"
  fi
fi
# (and no other .uid file is left untracked; ignored folders, the packs installed by script, are not looked into)
uids=(); [[ "$phase" == after ]] || mapfile -t uids < <(git ls-files --others --exclude-standard -- '*.uid')
if (( ${#uids[@]} )); then
  status=1
  echo "quick_gate: FAILED: ${#uids[@]} untracked .uid file(s). Add them: a script's .uid is committed with it (git add <file>.uid)."
  printf '%s\n' "${uids[@]}" | head -n 20 | sed 's/^/quick_gate:   /'
  (( ${#uids[@]} <= 20 )) || echo "quick_gate:   ... and $(( ${#uids[@]} - 20 )) more (git ls-files --others --exclude-standard '*.uid')"
else
  echo "quick_gate: uid: none untracked"
fi

# 3. The Python test modules, beside the Godot; a module whose header says `# runs: godot` starts a Godot of its own, so it runs
#    after the Godot tests, when a slot is free (it waited for one behind them and ran out of its own time).
python_pid="" modules=()
if [[ -s "$out/changed.txt" ]]; then
  if python3 tools/pick_tests.py --python-modules "--files-from=$out/changed.txt" > "$out/python-modules.txt" 2> "$out/python-pick.log"; then
    mapfile -t modules < "$out/python-modules.txt"
    kept=(); for m in "${modules[@]}"; do in_phase "$m" && kept+=("$m"); done; modules=("${kept[@]}")
    sed 's/^/quick_gate: /' "$out/python-pick.log"
  else
    status=1
    echo "quick_gate: FAILED: the Python picker (tools/pick_tests.py --python-modules):"
    sed 's/^/quick_gate:   /' "$out/python-pick.log"
  fi
fi
rm -f "$out/godot.done"
py_batch() { tools/py_tests.sh "$@"; }
if (( ${#modules[@]} )); then
  besides=() after=()
  for m in "${modules[@]}"; do
    file="tests/${m#tests.}"; file="${file%.py}.py"
    if grep -q -m 1 -E '^# runs: godot$' "$file" 2>/dev/null; then after+=("$m"); else besides+=("$m"); fi
  done
  (
    code=0
    if (( ${#besides[@]} )); then py_batch "$out/python" "${besides[@]}" || code=1; else mkdir -p "$out/python"; fi
    if (( ${#after[@]} )); then
      while [[ ! -e "$out/godot.done" ]] && kill -0 "$$" 2>/dev/null; do sleep 2; done
      py_batch "$out/python-godot" "${after[@]}" || code=1
      for f in failed.txt killed.txt times.txt; do cat "$out/python-godot/$f" >> "$out/python/$f" 2>/dev/null; done
      cp "$out"/python-godot/test_*.py.log "$out/python/" 2>/dev/null
    fi
    exit "$code"
  ) > "$out/python-runner.log" 2>&1 &
  python_pid=$!
fi

# 2 and 4. The scripts' compile check and the changed and named tests, in one run.
tests=()
if grep -q -E '(\.gd$|^project\.godot$)' "$out/changed.txt"; then tests+=(scripts_compile_smoke); fi
# A changed test of the nightly tier (tests/tiers.txt: timing checks, long full runs), the live tier (it needs a running
# MMapper and its own arguments, e.g. session_live_smoke) or the parked tier (by name only; the user 2026-11-17: the room
# editor's parked tests no longer hold a landing) only when named (FEAT.37).
nightly_left=()
while read -r path; do
  [[ "$path" == tests/*_smoke.gd && -f "$path" ]] || continue
  name="$(basename "$path" .gd)"
  if awk -v n="$name" '$1 == n && ($2 == "nightly" || $2 == "live" || $2 == "parked") { found = 1 } END { exit !found }' tests/tiers.txt; then
    nightly_left+=("$name")
  else
    tests+=("$name")
  fi
done < "$out/changed.txt"
# 5. The ALWAYS pair.
if grep -q -E '(\.gd$|^project\.godot$|^(data|tests)/.*\.json$)' "$out/changed.txt"; then
  while read -r name; do
    [[ -n "$name" && -f "tests/$name.gd" ]] && tests+=("$name")
  done < <(python3 tools/pick_tests.py --always)
fi
for name in "${named[@]}"; do tests+=("$name"); done
mapfile -t tests < <(printf '%s\n' "${tests[@]}" | awk 'NF && !seen[$0]++')
kept=(); for t in "${tests[@]}"; do [[ -n "$t" ]] && in_phase "$t" && kept+=("$t"); done; tests=("${kept[@]}")
[[ -z "$phase" ]] || echo "quick_gate: phase $phase: ${#modules[@]} Python modules, ${#tests[@]} Godot tests"
for name in "${nightly_left[@]}"; do
  printf '%s\n' "${tests[@]}" | grep -qxF "$name" || echo "quick_gate: $name is in the nightly, live or parked tier: not run unless named"
done
godot_code=0 tests_line=""
if (( ${#tests[@]} )); then
  jobs="$(gate_jobs)"
  tests/run_all.sh --jobs="$jobs" "--out=$out/tests" ${map:+"$map"} "${nocache[@]}" "${tests[@]}" > "$out/run_all.log" 2>&1
  godot_code=$?
  awk '{ print "quick_gate:   " $0 }' "$out/tests/results.txt" 2>/dev/null
  # What failed, without grepping the logs: up to 8 error lines of each test that failed, leaked, timed out or left
  # unpaired geometries; a pass that shows errors=N says what the first of them was (T1, docs/tasks/optimize/PLAN.md).
  while read -r name code rest; do
    log="$out/tests/${name%%@*}.log"
    [[ -f "$out/tests/$name.log" ]] && log="$out/tests/$name.log"
    [[ -n "$name" && -f "$log" && "$code" != 75 ]] || continue
    if [[ "$code" != 0 || "$rest" == *LEAK* || "$rest" == *TIMEOUT* || "$rest" == *UNPAIR* ]]; then
      grep -E '^(ERROR|SCRIPT ERROR|test_support: FAIL|FAILED CHECK|  at:)' "$log" | head -n 8 | sed "s/^/quick_gate:   $name: /"
    elif [[ "$rest" =~ errors=([0-9]+) ]]; then
      first="$(grep -m 1 -E '^(ERROR|SCRIPT ERROR)' "$log" | cut -c 1-200)"
      echo "quick_gate: WARN $name: ${BASH_REMATCH[1]} error lines (first: ${first:-none found in the log})"
    fi
  done < "$out/tests/results.txt"
  tests_line="$(python3 tools/gate_json.py get "$out/tests/summary.json" line 2>/dev/null)"
  [[ -z "$tests_line" ]] || echo "quick_gate: tests: $tests_line"
  if (( godot_code != 0 && godot_code != 75 )); then
    godot_real=0 godot_bake=()
    while read -r name code rest; do
      [[ -n "$name" && "$code" =~ ^-?[0-9]+$ && "$code" != 0 && "$code" != 75 ]] || continue
      if stopped_red "$name" "$code" "$rest"; then
        godot_real=1
      elif waits_for_bake "${name%%@*}"; then godot_bake+=("$name"); else godot_real=1; fi
    done < "$out/tests/results.txt"
    # Only when every red is the bake's: a run that broke without naming a red test stays a failure.
    if (( ! godot_real && ${#godot_bake[@]} )); then bake_reds+=("${godot_bake[@]}"); godot_code=0; fi
  fi
  if (( godot_code != 0 && godot_code != 75 )); then
    echo "quick_gate: FAILED: tests (the logs are in $out/tests; $out/run_all.log)"
    # A script that does not compile: the engine's own lines.
    grep -h -A 1 -E 'SCRIPT ERROR|does not compile' "$out/tests/scripts_compile_smoke.log" 2>/dev/null | head -n 20 | sed 's/^/quick_gate:   /'
  fi
else
  echo "quick_gate: tests: none changed, none named, no script or data changed"
fi
touch "$out/godot.done"

if [[ -n "$python_pid" ]]; then
  if wait "$python_pid"; then
    echo "quick_gate: python: ${#modules[@]} modules passed ($(tail -n 1 "$out/python-runner.log" | sed 's/^py_tests.sh: //'))"
  elif python_bake=() python_real=0; while read -r module; do
         killed="$(awk -v m="$module" '$1 == m { print $2 }' "$out/python/killed.txt" 2>/dev/null | tail -n 1)"
         if [[ -n "$killed" ]] && stopped_red "${module%.py}" "$killed" ""; then
           python_real=1
         elif waits_for_bake "tests.${module%.py}"; then python_bake+=("${module%.py}"); else python_real=1; fi
       done < "$out/python/failed.txt" 2>/dev/null; (( ! python_real && ${#python_bake[@]} )); then
    bake_reds+=("${python_bake[@]}")
    echo "quick_gate: python: ${#modules[@]} modules, ${#python_bake[@]} wait for the bake ($(tail -n 1 "$out/python-runner.log" | sed 's/^py_tests.sh: //'))"
  else
    status=1
    echo "quick_gate: FAILED: python ($(sed 's/\.py$//' "$out/python/failed.txt" 2>/dev/null | paste -sd ' ')); the logs are in $out/python:"
    while read -r module; do
      tail -n 12 "$out/python/$module.log" 2>/dev/null | sed "s/^/quick_gate:   ${module%.py}: /"
    done < "$out/python/failed.txt" 2>/dev/null
    tail -n 3 "$out/python-runner.log" 2>/dev/null | sed 's/^/quick_gate:   /'
  fi
else
  echo "quick_gate: python: no module needed"
fi

if (( godot_code != 0 && godot_code != 75 )); then status=1; fi

# A (bake): a trial bake of the branch, the map tier against it, its reds set beside main's (F). Not when something already failed.
if [[ -f "$out/auto/bake" ]]; then
  if (( status != 0 )); then
    echo "quick_gate: trial bake: skipped, an earlier check failed"
  else
    trial="$out/trial"
    echo "quick_gate: trial bake into $trial (tools/preview_bake.sh --stale --verify)"
    tools/preview_bake.sh --stale --verify "--out=$trial" ${map:+"--map=${map#--map=}"} > "$out/trial-bake.log" 2>&1
    trial_code=$?
    grep '^preview_bake:' "$out/trial-bake.log" | sed 's/^preview_bake:/quick_gate: trial/'
    [[ -s "$trial/verify-map/results.txt" ]] && cp "$trial/verify-map/results.txt" "$out/results-all.txt"
    case "$trial_code" in
      0) ;;
      75) godot_code=75 ;;
      *) status=1; echo "quick_gate: FAILED: trial bake or its map tier (the end of $out/trial-bake.log):"
         tail -n 15 "$out/trial-bake.log" | sed 's/^/quick_gate:   /' ;;
    esac
  fi
fi
if (( probe_failed )); then
  status=1; echo "quick_gate: FAILED: the bake's Godot step fails with this code ($(tail -n 1 "$out/stale-decide.txt" | sed 's/^bake data\/world: FAILED: //'))"
fi
if (( status == 0 && godot_code == 75 )); then status=75; fi
wall=$(( $(date +%s) - began ))
case "$status" in
  0) if (( ${#bake_reds[@]} )); then
       echo "quick_gate: NEEDS BAKE: ${#bake_reds[@]} check(s) of the baked world are red and wait for the package's bake (${bake_reds[*]}); ${needs_bake:-the props layer is stale}"
       echo "quick_gate: PASSED in $wall s, ${#bake_reds[@]} waiting for the bake (${bake_reds[*]}); logs in $out"
     else echo "quick_gate: PASSED in $wall s; logs in $out"; fi ;;
  75) echo "quick_gate: NO SLOT in $wall s (not a failure: no Godot slot came; run it again); logs in $out" ;;
  *) echo "quick_gate: FAILED in $wall s; logs in $out" ;;
esac | tee "$out/gate.line"
# gate.json beside gate.line: the same verdict as fields (tools/gate_json.py; tools/remote_gate.sh reads it).
plan_kind=manual
[[ -f "$out/auto/plan.json" ]] && plan_kind="$(python3 tools/gate_json.py get "$out/auto/plan.json" kind 2>/dev/null || echo manual)"
dirty=(); [[ -z "$(git status --porcelain --untracked-files=no)" ]] || dirty=(--dirty)
python3 tools/gate_json.py gate "$out" --status="$status" --wall="$wall" --kind="$plan_kind" --tests-line="$tests_line" \
  --changed="$changed_count" ${dirty[@]+"${dirty[@]}"} 2> "$out/gate-json.err" || true
# The record for this commit (B reads it): the verdict, the reds, which of them main has too.
[[ -f "$out/results-all.txt" ]] || cp "$out/tests/results.txt" "$out/results-all.txt" 2>/dev/null || : > "$out/results-all.txt"
python3 tools/gate_results.py record "--kind=$plan_kind" \
  "--status=$status" "--line=${tests_line:+$tests_line; }$(tail -n 1 "$out/gate.line" 2>/dev/null | sed 's/^quick_gate: //; s/; logs in .*//')" --results "$out/results-all.txt" ${dirty[@]+"${dirty[@]}"} \
  "--needs-bake=$needs_bake" "--bake-reds=${bake_reds[*]-}" > /dev/null 2> "$out/record.err" || true
exit "$status"
