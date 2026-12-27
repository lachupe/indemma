#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
source tools/lib/gate_tokens.sh
trap gate_token_give EXIT
token_free=0
[[ -z "${GATE_PHASE:-}${GATE_MAIN_REF:-}${GODOT_SLOT_PACKAGE:-}" ]] || token_free=1
base="" map="" nocache=() named=() extra=() fetch=1 auto=0 dry=0 record_main=0 landing=0
for argument in "$@"; do
  case "$argument" in
    --base=*) base="${argument#--base=}" ;;
    --no-fetch) fetch=0 ;;
    --auto) auto=1 ;;
    --landing) landing=1 ;;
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
unknown=0 named_modules=() named_tests=()
for name in "${named[@]}"; do
  if [[ "$name" == test_* && -f "tests/${name%.py}.py" ]]; then named_modules+=("tests.${name%.py}"); else named_tests+=("$name"); fi
done
for name in "${named_tests[@]}" "${extra[@]}"; do
  [[ -f "tests/${name%%@*}.gd" ]] || { echo "quick_gate: no test tests/${name%%@*}.gd (nothing was run)" >&2; unknown=1; }
done
(( unknown == 0 )) || exit 5
unmerged="$(git ls-files -u | cut -f 2 | sort -u)"
if [[ -n "$unmerged" ]]; then
  echo "quick_gate: FAILED: unmerged paths (finish or abort the merge; nothing was run):" >&2
  printf '%s\n' "$unmerged" | head -n 10 | sed 's/^/quick_gate:   /' >&2
  exit 1
fi
began=$(date +%s)
out="${GATE_OUT_DIR:-$TMPDIR/indemma-gate-$$}"
mkdir -p "$out"
(( dry )) || run_record started --kind=gate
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
  local jobs="$GATE_JOBS"
  if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then
    jobs="$(tools/godot_slot.sh --limit 2>/dev/null)"
    [[ "$jobs" =~ ^[1-9][0-9]*$ ]] || jobs=1
    (( jobs > 6 )) && jobs=6
  fi
  echo "$jobs"
}
take_token() {
  (( token_free )) && return 0
  gate_token_take
  local code=$?
  (( code == 0 )) && return 0
  [[ -n "${lint_pid:-}" ]] && finish_checks
  if (( code == 75 )); then echo "quick_gate: NO GATE TOKEN within ${GATE_TOKEN_WAIT:-7200} s (not a failure; run it again)"; exit 75; fi
  echo "quick_gate: FAILED: could not take a gate token" >&2
  exit 1
}
if (( record_main )); then
  [[ -z "$(git status --porcelain --untracked-files=no)" ]] || { echo "quick_gate: --record-main needs a clean tree" >&2; exit 5; }
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || { echo "quick_gate: --record-main runs at origin/main; HEAD is $(git rev-parse --short HEAD), origin/main $(git rev-parse --short origin/main)" >&2; exit 5; }
  tested="$(git rev-parse HEAD)"
  take_token
  tests/run_all.sh --tier=map --jobs="$(gate_jobs)" "--out=$out/main-map" ${map:+"$map"} --no-cache > "$out/main-map.log" 2>&1
  code=$?
  (( code == 75 )) && { echo "quick_gate: NO SLOT (not a failure; run it again)"; exit 75; }
  if (( code == 5 )) && grep 'NOT READY' "$out/main-map.log" >&2; then exit 5; fi
  [[ -s "$out/main-map/results.txt" ]] || { echo "quick_gate: FAILED: the map tier left no results; $out/main-map.log" >&2; exit 1; }
  grep -qE ' (NOSLOT|75)( |$)' "$out/main-map/results.txt" && { echo "quick_gate: NO SLOT for some tests: not stored; run it again" >&2; exit 75; }
  echo "quick_gate: main ${tested:0:10} map tier: $(python3 tools/gate_results.py main-put "$out/main-map/results.txt" "--sha=$tested" | tail -n 1)"
  python3 tools/gate_json.py get "$out/main-map/summary.json" line | sed 's/^/quick_gate: /'
  exit 0
fi
echo "quick_gate: $(grep -c . "$out/changed.txt") files changed against $(git rev-parse --short "$base")"
status=0 checks_bad=0 bad_checks=()
phase="${GATE_PHASE:-}"
[[ -z "${GATE_MAIN_REF:-}$phase" ]] || landing=1
unset GATE_PHASE GATE_MAIN_REF
(( auto )) && landing=1
gate_mode=quick
if (( landing )); then
  gate_mode=land
  echo "quick_gate: landing selection (tests/land_tests.txt)"
elif (( ${#named[@]} == 0 )); then
  echo "quick_gate: worker selection (tests/quick_tests.txt, target 60 s). Land checks run with --landing; full suite runs in the verifier."
fi
source tools/lib/gate_phase.sh

needs_bake="" bake_reds=() needs_pid=""
if [[ -z "$phase" && -f bake/needs.py ]]; then
  python3 -m bake.needs > "$out/needs.txt" 2>&1 &
  needs_pid=$!
fi
finish_checks() {
  wait "$lint_pid" || { status=1; checks_bad=1; bad_checks+=(gdlint); }
  wait "$ruff_pid" || { status=1; checks_bad=1; bad_checks+=(ruff); }
  [[ -n "$needs_pid" ]] || return 0
  wait "$needs_pid"
  local result=$?
  needs_pid=""
  echo "quick_gate: $(tail -n 1 "$out/needs.txt")"
  if (( result == 1 )); then needs_bake="$(tail -n 1 "$out/needs.txt")"; fi
}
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
hang_lines() {
  (( hang_said )) && return 0
  hang_said=1
  local runs="${GODOT_SLOT_DIR:-$(git rev-parse --git-common-dir)/godot-slots}/runs.log" since
  since="$(date -d "@$began" +%Y-%m-%dT%H:%M:%S)"
  awk -v s="$since" '$1 >= s && /HANG: stopped/' "$runs" 2>/dev/null | sed 's/^/quick_gate:   /'
  return 0
}
waits_for_bake() {
  reads_world "$1" || return 1
  [[ -n "$needs_bake" ]]
}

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

check_lint() {
  local files=() result=0
  grep -E '\.gd$' "$checks" > "$out/lint-files.txt"
  [[ -f tools/gdlint_check.py ]] || return 0
  if ! grep -qxE 'gdlintrc|tools/(gdlint_check|lint_baseline)\.py|tools/gdlint_baseline\.json|tools/requirements-dev\.txt' "$checks"; then
    if [[ ! -s "$out/lint-files.txt" ]]; then
      echo "quick_gate: gdlint: no script changed"
      return 0
    fi
    files=("--files-from=$out/lint-files.txt")
  fi
  python3 tools/gdlint_check.py check "${files[@]}" > "$out/gdlint.txt" 2>&1 || result=1
  sed 's/^/quick_gate: /' "$out/gdlint.txt"
  if (( ${#files[@]} )); then
    python3 tools/gdlint_check.py format "${files[@]}" 2>&1 | sed 's/^/quick_gate: /'
  fi
  return "$result"
}
check_lint &
lint_pid=$!
check_ruff() {
  local files=() result=0
  grep -E '\.py$' "$checks" > "$out/ruff-files.txt"
  [[ -f tools/ruff_check.py ]] || return 0
  if ! grep -qxE 'ruff\.toml|tools/(ruff_check|lint_baseline)\.py|tools/ruff_baseline\.json|tools/requirements-dev\.txt' "$checks"; then
    if [[ ! -s "$out/ruff-files.txt" ]]; then
      echo "quick_gate: ruff: no Python script changed"
      return 0
    fi
    files=("--files-from=$out/ruff-files.txt")
  fi
  python3 tools/ruff_check.py check "${files[@]}" > "$out/ruff.txt" 2>&1 || result=1
  sed 's/^/quick_gate: /' "$out/ruff.txt"
  if (( ${#files[@]} )); then
    python3 tools/ruff_check.py format "${files[@]}" 2>&1 | sed 's/^/quick_gate: /'
  fi
  return "$result"
}
check_ruff &
ruff_pid=$!

if [[ "$phase" != after ]]; then
  mapfile -t need_uids < <(python3 tools/uid_check.py "--base=$base")
  if (( ${#need_uids[@]} )); then
    status=1 checks_bad=1; bad_checks+=(uid)
    mapfile -t absent_uids < <(python3 tools/uid_check.py "--base=$base" --list-absent)
    if (( ${#absent_uids[@]} )); then
      echo "quick_gate: ${#absent_uids[@]} new script(s) have no .uid yet: importing once to generate it"
      flock .godot/import.lock tools/godot_slot.sh --exclusive ./run.sh --headless --import > "$out/uid-import.log" 2>&1
      import_code=$?
      (( import_code == 75 )) && { finish_checks; echo "quick_gate: NO SLOT (not a failure; run it again)"; exit 75; }
      (( import_code == 0 )) || echo "quick_gate: WARN: the import failed ($import_code); $out/uid-import.log"
    fi
    echo "quick_gate: FAILED: ${#need_uids[@]} new or renamed script(s) without a tracked .uid. Commit each with its script:"
    printf 'quick_gate:   git add %s\n' "${need_uids[@]:0:20}"
  else
    echo "quick_gate: uid: every new or renamed script has its .uid tracked"
  fi
fi
uids=(); [[ "$phase" == after ]] || mapfile -t uids < <(git ls-files --others --exclude-standard -- '*.uid')
if (( ${#uids[@]} )); then
  status=1 checks_bad=1; bad_checks+=(untracked-uid)
  echo "quick_gate: FAILED: ${#uids[@]} untracked .uid file(s). Add them: a script's .uid is committed with it (git add <file>.uid)."
  printf '%s\n' "${uids[@]}" | head -n 20 | sed 's/^/quick_gate:   /'
  (( ${#uids[@]} <= 20 )) || echo "quick_gate:   ... and $(( ${#uids[@]} - 20 )) more (git ls-files --others --exclude-standard '*.uid')"
else
  echo "quick_gate: uid: none untracked"
fi

if [[ -f tests/test_store_paths.py ]]; then
  scans=(); for scan in no_committed_file_spells_a_machine no_data_file_names_a_home_folder every_exemption_is_still_used; do scans+=("tests.test_store_paths.Guard.test_$scan"); done
  if python3 -B -m unittest "${scans[@]}" > "$out/home-paths.log" 2>&1; then
    echo "quick_gate: home paths: none in a tracked file"
  else
    status=1 checks_bad=1; bad_checks+=(home-path)
    echo "quick_gate: FAILED: a tracked file spells a home folder, or an exemption is no longer needed; $out/home-paths.log"
    tail -n 25 "$out/home-paths.log" | sed 's/^/quick_gate:   /'
  fi
else
  status=1 checks_bad=1; bad_checks+=(home-path)
  echo "quick_gate: FAILED: home paths: NOT scanned, tests/test_store_paths.py is missing"
fi

python_pid="" modules=()
if (( ${#named[@]} == 0 )) && [[ -s "$out/changed.txt" ]]; then
  if python3 tools/gate_lists.py "--mode=$gate_mode" --kind=python "--files-from=$out/changed.txt" > "$out/python-modules.txt" 2> "$out/python-pick.log"; then
    mapfile -t modules < "$out/python-modules.txt"
    kept=(); for m in "${modules[@]}"; do in_phase "$m" && kept+=("$m"); done; modules=("${kept[@]}")
    [[ ! -s "$out/python-pick.log" ]] || sed 's/^/quick_gate: /' "$out/python-pick.log"
  else
    status=1 checks_bad=1; bad_checks+=(gate-lists)
    echo "quick_gate: FAILED: the gate test lists (tools/gate_lists.py):"
    sed 's/^/quick_gate:   /' "$out/python-pick.log"
  fi
fi

if (( ${#named_modules[@]} )); then
  modules=("${named_modules[@]}")
  printf '%s\n' "${modules[@]}" > "$out/python-modules.txt"
fi
tests=("${named_tests[@]}")
nightly_left=() landing_left=()
if (( ${#named[@]} == 0 )); then
  while read -r path; do
    [[ "$path" == tests/*_smoke.gd && -f "$path" ]] || continue
    name="$(basename "$path" .gd)"
    if awk -v n="$name" '$1 == n && ($2 == "nightly" || $2 == "live" || $2 == "parked" || $2 == "capture") { found = 1 } END { exit !found }' tests/tiers.txt; then
      nightly_left+=("$name")
    elif (( ! landing )) && { [[ "$name" == architecture_smoke ]] || reads_world "$name"; }; then
      landing_left+=("$name")
    else
      tests+=("$name")
    fi
  done < "$out/changed.txt"
  if [[ -s "$out/changed.txt" ]]; then
    if python3 tools/gate_lists.py "--mode=$gate_mode" --kind=godot "--files-from=$out/changed.txt" > "$out/godot-tests.txt" 2> "$out/godot-pick.log"; then
      while IFS= read -r name; do
        [[ -n "$name" ]] && tests+=("$name")
      done < "$out/godot-tests.txt"
      [[ ! -s "$out/godot-pick.log" ]] || sed 's/^/quick_gate: /' "$out/godot-pick.log"
    else
      status=1 checks_bad=1; bad_checks+=(gate-lists)
      echo "quick_gate: FAILED: the gate test lists (tools/gate_lists.py):"
      sed 's/^/quick_gate:   /' "$out/godot-pick.log"
    fi
  fi
  tests+=("${extra[@]}")
fi
mapfile -t tests < <(printf '%s\n' "${tests[@]}" | awk 'NF && !seen[$0]++')
if (( ${#named[@]} == 0 )); then
  kept=(); for t in "${tests[@]}"; do in_phase "$t" && kept+=("$t"); done; tests=("${kept[@]}")
fi
[[ -z "$phase" ]] || echo "quick_gate: phase $phase: ${#modules[@]} Python modules, ${#tests[@]} Godot tests"
for name in "${landing_left[@]}"; do
  grep -qxF "$name" <(printf '%s\n' "${tests[@]}") || echo "quick_gate: $name runs at landing"
done
for name in "${nightly_left[@]}"; do
  grep -qxF "$name" <(printf '%s\n' "${tests[@]}") || echo "quick_gate: $name is in the nightly, live, capture or parked tier: not run unless named"
done
(( ${#modules[@]} + ${#tests[@]} == 0 )) || take_token
rm -f "$out/godot.done"
py_batch() {
  (( ${#nocache[@]} )) && export PY_TEST_REUSE=0
  tools/py_tests.sh "$@"
}
if (( ${#modules[@]} )); then
  besides=() after=()
  for m in "${modules[@]}"; do
    file="tests/${m#tests.}"; file="${file%.py}.py"
    if grep -q -m 1 -E '^# runs: godot$' "$file" 2>/dev/null; then after+=("$m"); else besides+=("$m"); fi
  done
  (
    code=0
    worse() { (( $1 == 75 && code != 0 )) || code=$1; }
    if (( ${#besides[@]} )); then py_batch "$out/python" "${besides[@]}" || worse "$?"; else mkdir -p "$out/python"; fi
    if (( ${#after[@]} )); then
      while [[ ! -e "$out/godot.done" ]] && kill -0 "$$" 2>/dev/null; do sleep 2; done
      py_batch "$out/python-godot" "${after[@]}" || worse "$?"
      for f in failed.txt killed.txt times.txt noslot.txt nosandbox.txt skipped.txt; do cat "$out/python-godot/$f" >> "$out/python/$f" 2>/dev/null; done
      cp "$out"/python-godot/test_*.py.log "$out/python/" 2>/dev/null
    fi
    exit "$code"
  ) > "$out/python-runner.log" 2>&1 &
  python_pid=$!
fi
godot_code=0 not_ready=0 tests_line=""
if (( ${#tests[@]} )); then
  jobs="$(gate_jobs)"
  TEST_RECORD="${TEST_RECORD:-0}" tests/run_all.sh --jobs="$jobs" "--out=$out/tests" ${map:+"$map"} "${nocache[@]}" "${tests[@]}" > "$out/run_all.log" 2>&1
  godot_code=$?
  finish_checks
  grep '^run_all.sh: no strace here' "$out/run_all.log" | sed 's/^run_all.sh: /quick_gate: /'
  awk '{ print "quick_gate:   " $0 }' "$out/tests/results.txt" 2>/dev/null
  while read -r name code rest; do
    log="$out/tests/${name%%@*}.log"
    [[ -f "$out/tests/$name.log" ]] && log="$out/tests/$name.log"
    [[ -n "$name" && -f "$log" && "$code" != 75 ]] || continue
    if [[ "$code" != 0 || "$rest" == *LEAK* || "$rest" == *TIMEOUT* || "$rest" == *UNPAIR* ]]; then
      grep -E '^(ERROR|SCRIPT ERROR|test_support: FAIL|FAILED CHECK|FAILED:|  at:)' "$log" > "$out/shown.txt"
      head -n 40 "$out/shown.txt" | sed "s/^/quick_gate:   $name: /"
      shown=$(wc -l < "$out/shown.txt")
      (( shown <= 40 )) || echo "quick_gate:   $name: ... and $(( shown - 40 )) more lines ($log)"
    elif [[ "$rest" =~ errors=([0-9]+) ]]; then
      first="$(grep -m 1 -E '^(ERROR|SCRIPT ERROR)' "$log" | cut -c 1-200)"
      echo "quick_gate: WARN $name: ${BASH_REMATCH[1]} error lines (first: ${first:-none found in the log})"
    fi
  done < "$out/tests/results.txt"
  tests_line="$(python3 tools/gate_json.py get "$out/tests/summary.json" line 2>/dev/null)"
  [[ -z "$tests_line" ]] || echo "quick_gate: tests: $tests_line"
  if (( godot_code == 5 )) && grep -q 'NOT READY' "$out/run_all.log"; then
    not_ready=1 godot_code=0
    grep 'NOT READY' "$out/run_all.log" | sed 's/^/quick_gate: /'
  fi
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
  finish_checks
  echo "quick_gate: no Godot tests selected"
fi
touch "$out/godot.done"

python_noslot=0
if [[ -n "$python_pid" ]]; then
  python_code=0
  wait "$python_pid" || python_code=$?
  if [[ -s "$out/python/noslot.txt" ]]; then
    python_noslot=1
    echo "quick_gate: python: NO SLOT for $(sed 's/\.py$//' "$out/python/noslot.txt" | paste -sd ' ') (not a failure; run it again)"
  fi
  if (( python_code == 75 )); then python_noslot=1
  elif (( python_code == 0 )); then
    skipped=0
    [[ ! -s "$out/python/skipped.txt" ]] || skipped=$(wc -l < "$out/python/skipped.txt")
    nosandbox=0
    [[ ! -s "$out/python/nosandbox.txt" ]] || nosandbox=$(wc -l < "$out/python/nosandbox.txt")
    echo "quick_gate: python: $(( ${#modules[@]} - skipped - nosandbox )) modules passed ($(tail -n 1 "$out/python-runner.log" | sed 's/^py_tests.sh: //'))"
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
      { grep -E '^(FAIL|ERROR): ' "$out/python/$module.log"; tail -n 12 "$out/python/$module.log"; } 2>/dev/null | sed "s/^/quick_gate:   ${module%.py}: /"
    done < "$out/python/failed.txt" 2>/dev/null
    grep '^py_tests.sh: ' "$out/python-runner.log" 2>/dev/null | sed 's/^/quick_gate:   /'
  fi
else
  echo "quick_gate: python: no module needed"
fi
cat "$out/python/parts.txt" "$out/python-godot/parts.txt" "$out/tests/parts.txt" 2>/dev/null | sort > "$out/parts.txt"
sed 's/^/quick_gate: part: /' "$out/parts.txt"
[[ ! -s "$out/parts.txt" ]] || echo "quick_gate: parts: $(grep -c ' asked' "$out/parts.txt") asked, $(grep -c ' held from ' "$out/parts.txt") held"

if (( godot_code != 0 && godot_code != 75 )); then status=1; fi

if (( status == 0 && (godot_code == 75 || python_noslot) )); then status=75; fi
if (( status == 0 && not_ready )); then status=5; fi
wall=$(( $(date +%s) - began ))
plan_kind=worker
(( landing )) && plan_kind=landing
if (( ${#named[@]} )); then
  plan_kind=named
elif (( auto )); then
  plan_kind="$(python3 tools/gate_json.py get "$out/auto/plan.json" kind 2>/dev/null || echo manual)"
fi
dirty=(); [[ -z "$(git status --porcelain --untracked-files=no)" ]] || dirty=(--dirty)
results=()
if [[ -f "$out/tests/results.txt" ]] && (( ${#tests[@]} )); then results=(--results "$out/tests/results.txt"); fi
if (( status == 1 && ${#tests[@]} )) && { (( not_ready )) || [[ ! -s "$out/tests/results.txt" ]]; }; then
  checks_bad=1; bad_checks+=(tests-incomplete)
fi
record="$out/record.json"
if ! python3 tools/gate_results.py record "--kind=$plan_kind" "--main=$main_base" "--named=${named[*]}" "--phase=$phase" \
  "--status=$status" "--wall=$wall" "--line=$tests_line" "${results[@]}" "${dirty[@]}" \
  "--needs-bake=$needs_bake" "--bake-reds=${bake_reds[*]}" "--checks-failed=$checks_bad" "--bad-checks=${bad_checks[*]}" "--output=$record" > /dev/null; then
  echo "quick_gate: FAILED: could not write the gate record; logs in $out" >&2
  exit 1
fi
mapfile -t verdict < <(python3 tools/gate_json.py get "$record" status summary shared_reds red_faults verdict)
status="${verdict[0]}"
case "${verdict[4]:-}" in
  PASSED) gate_result=passed ;;
  PARTIAL) gate_result=partial ;;
  NOSLOT) gate_result=no-slot ;;
  NOTREADY) gate_result=not-ready ;;
  *) gate_result=failed ;;
esac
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
  echo "quick_gate: NEEDS BAKE: ${#bake_reds[@]} check(s) of the baked world are red and wait for the package's bake (${bake_reds[*]}); ${needs_bake}"
fi
echo "quick_gate: ${verdict[1]}; logs in $out" | tee "$out/gate.line"
python3 tools/gate_json.py gate "$out" --status="$status" --wall="$wall" --kind="$plan_kind" --tests-line="$tests_line" \
  --changed="$changed_count" "${dirty[@]}" 2> "$out/gate-json.err" || true
exit "$status"
