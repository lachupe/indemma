#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
base="" map="" nocache=() named=() extra=() fetch=1 auto=0 dry=0 record_main=0
for argument in "$@"; do
  case "$argument" in
    --base=*) base="${argument#--base=}" ;;
    --no-fetch) fetch=0 ;;
    --auto) auto=1 ;;
    --dry-run) auto=1 dry=1 ;;
    --record-main) record_main=1 ;;
    --add-test=*) name="${argument#--add-test=}"; extra+=("$(basename "${name%.gd}")") ;;
    --max-files=*) ;;
    --map=*) map="$argument" ;;
    --no-cache) nocache=(--no-cache) ;;
    -*) echo "quick_gate.sh: unknown argument $argument" >&2; exit 5 ;;
    *) named+=("$(basename "${argument%.gd}")") ;;
  esac
done
if (( ${#named[@]} && (record_main || ${#extra[@]}) )); then
  echo "quick_gate: named tests cannot be combined with --record-main or --add-test" >&2
  exit 5
fi
unknown=0
for name in "${named[@]}" "${extra[@]}"; do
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
out="${GATE_OUT_DIR:-$TMPDIR/indemma-gate-$$}"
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
main_base="$(git merge-base "${GATE_MAIN_REF:-origin/main}" HEAD 2>/dev/null)"
{ git diff --name-only "$base" --; git ls-files --others --exclude-standard; } | sort -u > "$out/changed.txt"
changed_count="$(grep -c . "$out/changed.txt")"
# A conflict marker left in a changed file (a conflicted merge that was committed or staged).
markers="$(git diff --check "$base" -- 2>/dev/null | grep -i 'conflict marker' | head -n 10)"
if [[ -n "$markers" ]]; then
  echo "quick_gate: FAILED: conflict markers in the changed files (nothing was run):" >&2
  printf '%s\n' "$markers" | sed 's/^/quick_gate:   /' >&2
  exit 1
fi
if (( auto && (${#named[@]} == 0 || dry) )); then
  python3 tools/gate_auto.py "--files-from=$out/changed.txt" "--write=$out/auto"; auto_code=$?
  (( auto_code == 0 )) || { echo "quick_gate: FAILED: tools/gate_auto.py (above)" >&2; exit 5; }
  if (( dry )); then echo "quick_gate: dry run: nothing was run"; exit 0; fi
  mapfile -t extra < <(printf '%s\n' "${extra[@]}" "$(cat "$out/auto/tests.txt")" | awk 'NF && !seen[$0]++')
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
  tested="$(git rev-parse HEAD)"
  tests/run_all.sh --tier=map --jobs="$(gate_jobs)" "--out=$out/main-map" ${map:+"$map"} --no-cache > "$out/main-map.log" 2>&1
  code=$?
  (( code == 75 )) && { echo "quick_gate: NO SLOT (not a failure; run it again)"; exit 75; }
  [[ -s "$out/main-map/results.txt" ]] || { echo "quick_gate: FAILED: the map tier left no results; $out/main-map.log" >&2; exit 1; }
  grep -qE ' (NOSLOT|75)( |$)' "$out/main-map/results.txt" && { echo "quick_gate: NO SLOT for some tests: not stored; run it again" >&2; exit 75; }
  echo "quick_gate: main ${tested:0:10} map tier: $(python3 tools/gate_results.py main-put "$out/main-map/results.txt" "--sha=$tested" | tail -n 1)"
  python3 tools/gate_json.py get "$out/main-map/summary.json" line | sed 's/^/quick_gate: /'
  exit 0
fi
echo "quick_gate: $(grep -c . "$out/changed.txt") files changed against $(git rev-parse --short "$base")"
echo "quick_gate: $(python3 -m bake.needs 2>&1 | tail -n 1)"
status=0 checks_bad=0 bad_checks=()
# GATE_PHASE (the user, 2026-11-08: "If some tests would fail BEFORE bake - just run them before bake and not anymore after.
# If some tests would only fail after bake, run them only after bake."): `before` runs every check but those that read the
# baked world, `after` only those, unset both. A test reads the baked world when it is a smoke of the map tier (it loads
# data/world) or a Python module whose header has the line `# reads: world` (tools/lib/gate_phase.sh). land.sh --bake runs
# `before` ahead of the bake and `after` behind it, so each test runs once.
phase="${GATE_PHASE:-}"; unset GATE_PHASE   # for this gate only, never for what it starts (test_quick_gate runs gates of its own)
source tools/lib/gate_phase.sh

# NEEDS BAKE (2026-11-15: branch gates were red on checks of the shipped world each time the branch itself needed the bake,
# and each time someone decided by hand that "it's the bake"). When bake/needs.py says data/world is not this tree's bake
# (exit 1), a gate outside a landing phase still runs every check, but a red one that reads the baked world
# (reads_world) is the bake's to settle: it is listed as waiting for the package's bake and does not fail the gate. The props
# layer's freshness check (tests.test_props_layer_fresh) waits likewise whenever it is red: the package bakes the layer
# (tools/land_package.sh). The landing holds every one of them after its bake (land.sh's `after` phase), so nothing is let
# through; the record says needs_bake and bake_reds, which tools/handover_check.py prints in the hand-over line.
needs_bake="" bake_reds=()
if [[ -z "$phase" && -f bake/needs.py ]]; then
  python3 -m bake.needs > "$out/needs.txt" 2>&1
  (( $? == 1 )) && needs_bake="$(tail -n 1 "$out/needs.txt")"
fi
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
  [[ -n "$needs_bake" ]]
}

# 1. The changed JSON files (and the syntax and .uid checks below: the `before` phase's, not again `after` the bake).
checks="$out/changed.txt"; [[ "$phase" == after ]] && { checks="$out/changed-none.txt"; : > "$checks"; }
json_bad=0 json_count=0
while read -r path; do
  [[ "$path" == *.json && -f "$path" ]] || continue
  json_count=$(( json_count + 1 ))
  if ! python3 -c 'import json, sys; json.load(open(sys.argv[1], encoding="utf-8"))' "$path" 2> "$out/json.err"; then
    json_bad=$(( json_bad + 1 )); bad_checks+=("json:$path")
    echo "quick_gate: FAILED: $path does not parse: $(tail -n 1 "$out/json.err")"
  fi
done < "$checks"
(( json_bad == 0 )) || { status=1; checks_bad=1; }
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
(( syntax_bad == 0 )) || { status=1; checks_bad=1; bad_checks+=(syntax); }
echo "quick_gate: syntax: $syntax_count changed scripts, $syntax_bad broken"

# gdlint on the changed GDScript files, no Godot (gdlintrc; tools/gdlint_check.py): only findings beyond
# tools/gdlint_baseline.json fail. gdformat --check on the same files is a report, never a failure (reformatting the
# tree would conflict with every open branch). Not installed (tools/dev_venv.sh): a WARN line, no failure.
grep -E '\.gd$' "$checks" > "$out/lint-files.txt"
if [[ ! -f tools/gdlint_check.py ]]; then
  :   # a checkout without the lint (the gate's own tests run it in a bare repository)
elif grep -qxE 'gdlintrc|tools/gdlint_(check\.py|baseline\.json)' "$checks"; then
  # The rules or the baseline changed: the whole tree against them (about a minute, still no Godot).
  python3 tools/gdlint_check.py check > "$out/gdlint.txt" 2>&1 || { status=1; checks_bad=1; bad_checks+=(gdlint); }
  sed 's/^/quick_gate: /' "$out/gdlint.txt"
elif [[ -s "$out/lint-files.txt" ]]; then
  python3 tools/gdlint_check.py check "--files-from=$out/lint-files.txt" > "$out/gdlint.txt" 2>&1 || { status=1; checks_bad=1; bad_checks+=(gdlint); }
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
    status=1 checks_bad=1; bad_checks+=(uid)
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
  status=1 checks_bad=1; bad_checks+=(untracked-uid)
  echo "quick_gate: FAILED: ${#uids[@]} untracked .uid file(s). Add them: a script's .uid is committed with it (git add <file>.uid)."
  printf '%s\n' "${uids[@]}" | head -n 20 | sed 's/^/quick_gate:   /'
  (( ${#uids[@]} <= 20 )) || echo "quick_gate:   ... and $(( ${#uids[@]} - 20 )) more (git ls-files --others --exclude-standard '*.uid')"
else
  echo "quick_gate: uid: none untracked"
fi

# 3. The Python test modules, beside the Godot; a module whose header says `# runs: godot` starts a Godot of its own, so it runs
#    after the Godot tests, when a slot is free (it waited for one behind them and ran out of its own time).
python_pid="" modules=()
if (( ${#named[@]} == 0 )) && [[ -s "$out/changed.txt" ]]; then
  if python3 tools/pick_tests.py --python-modules "--files-from=$out/changed.txt" > "$out/python-modules.txt" 2> "$out/python-pick.log"; then
    mapfile -t modules < "$out/python-modules.txt"
    kept=(); for m in "${modules[@]}"; do in_phase "$m" && kept+=("$m"); done; modules=("${kept[@]}")
    sed 's/^/quick_gate: /' "$out/python-pick.log"
  else
    status=1 checks_bad=1; bad_checks+=(python-pick)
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

tests=("${named[@]}")
nightly_left=()
if (( ${#named[@]} == 0 )); then
  if grep -q -E '(\.gd$|^project\.godot$)' "$out/changed.txt"; then tests+=(scripts_compile_smoke); fi
  while read -r path; do
    [[ "$path" == tests/*_smoke.gd && -f "$path" ]] || continue
    name="$(basename "$path" .gd)"
    if awk -v n="$name" '$1 == n && ($2 == "nightly" || $2 == "live" || $2 == "parked") { found = 1 } END { exit !found }' tests/tiers.txt; then
      nightly_left+=("$name")
    else
      tests+=("$name")
    fi
  done < "$out/changed.txt"
  if grep -q -E '(\.gd$|^project\.godot$|^(data|tests)/.*\.json$)' "$out/changed.txt"; then
    while read -r name; do
      [[ -n "$name" && -f "tests/$name.gd" ]] && tests+=("$name")
    done < <(python3 tools/pick_tests.py --always)
  fi
  tests+=("${extra[@]}")
fi
mapfile -t tests < <(printf '%s\n' "${tests[@]}" | awk 'NF && !seen[$0]++')
if (( ${#named[@]} == 0 )); then
  kept=(); for t in "${tests[@]}"; do in_phase "$t" && kept+=("$t"); done; tests=("${kept[@]}")
fi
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
    incomplete="$(python3 tools/gate_json.py get "$out/tests/summary.json" incomplete 2>/dev/null)"
    if [[ "$incomplete" != False || "$godot_code" != 1 ]]; then checks_bad=1; bad_checks+=(tests-incomplete); fi
    while read -r name code rest; do
      [[ -n "$name" && "$code" =~ ^-?[0-9]+$ && "$code" != 0 && "$code" != 75 ]] || continue
      if stopped_red "$name" "$code" "$rest" || [[ "$name" == scripts_compile_smoke ]]; then
        checks_bad=1; bad_checks+=("stopped-red:$name")
      elif waits_for_bake "${name%%@*}"; then
        bake_reds+=("$name")
      fi
    done < "$out/tests/results.txt"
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
    status=1 checks_bad=1; bad_checks+=(python)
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

if (( status == 0 && godot_code == 75 )); then status=75; fi
wall=$(( $(date +%s) - began ))
plan_kind=manual
if (( ${#named[@]} )); then
  plan_kind=named
elif (( auto )); then
  plan_kind="$(python3 tools/gate_json.py get "$out/auto/plan.json" kind 2>/dev/null || echo manual)"
fi
dirty=(); [[ -z "$(git status --porcelain --untracked-files=no)" ]] || dirty=(--dirty)
results=()
if [[ -f "$out/tests/results.txt" ]] && (( ${#tests[@]} )); then results=(--results "$out/tests/results.txt"); fi
record="$out/record.json"
if ! python3 tools/gate_results.py record "--kind=$plan_kind" "--main=$main_base" "--named=${named[*]}" "--phase=$phase" \
  "--status=$status" "--wall=$wall" "--line=$tests_line" "${results[@]}" "${dirty[@]}" \
  "--needs-bake=$needs_bake" "--bake-reds=${bake_reds[*]}" "--checks-failed=$checks_bad" "--bad-checks=${bad_checks[*]}" "--output=$record" > /dev/null; then
  echo "quick_gate: FAILED: could not write the gate record; logs in $out" >&2
  exit 1
fi
mapfile -t verdict < <(python3 tools/gate_json.py get "$record" status summary shared_reds red_faults)
status="${verdict[0]}"
gate_result=failed; (( status == 0 )) && gate_result=passed; (( status == 75 )) && gate_result=no-slot
gate_bake=""; [[ -n "$needs_bake" ]] || (( ${#bake_reds[@]} )) && gate_bake=yes
python3 -B tools/status.py event gate "result=$gate_result" "seconds=$wall" "needs_bake=$gate_bake" > /dev/null || true
(( ${#named[@]} == 0 )) || echo "quick_gate: named tests only (partial gate): ${named[*]}"
[[ -z "${verdict[2]}" ]] || echo "quick_gate: shared reds at main ${main_base:0:9}: ${verdict[2]}"
[[ -z "${verdict[3]}" ]] || echo "quick_gate: ${verdict[3]}"
if (( status == 1 && godot_code != 0 && godot_code != 75 )); then
  echo "quick_gate: FAILED: tests (the logs are in $out/tests; $out/run_all.log)"
  grep -h -A 1 -E 'SCRIPT ERROR|does not compile' "$out/tests/scripts_compile_smoke.log" 2>/dev/null | head -n 20 | sed 's/^/quick_gate:   /'
fi
if (( status == 0 && ${#bake_reds[@]} )); then
  echo "quick_gate: NEEDS BAKE: ${#bake_reds[@]} check(s) of the baked world are red and wait for the package's bake (${bake_reds[*]}); ${needs_bake:-the props layer is stale}"
fi
echo "quick_gate: ${verdict[1]}; logs in $out" | tee "$out/gate.line"
python3 tools/gate_json.py gate "$out" --status="$status" --wall="$wall" --kind="$plan_kind" --tests-line="$tests_line" \
  --changed="$changed_count" "${dirty[@]}" 2> "$out/gate-json.err" || true
exit "$status"
