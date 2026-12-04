#!/usr/bin/env bash
# The one Python test runner (TEST.1 draft of the 2026-10-28 review, FEAT.134): tests/run_all.sh (python_unittests)
# and tools/quick_gate.sh (the modules tools/pick_tests.py --python-modules picks) both run their modules here.
#
#   tools/py_tests.sh OUT MODULE...      MODULE: test_x.py, tests/test_x.py or tests.test_x
#
# One process per module (`python3 -m unittest discover -s tests -p test_x.py`, so each imports as it would alone and
# no module sees another's patched globals), PYTHON_JOBS at a time (tools/machine.sh: the environment, else
# machine.conf, else 6), under NICE, the slowest of the last runs first (`<git common dir>/python-durations`, lines
# `seconds module`; a module never timed counts as slowest). Each module has its own timeout, PY_TEST_TIMEOUT seconds
# (300); one that runs out fails as "timed out". In parallel the run takes about its slowest module; one process for
# all took 154-189 s (2026-10-21) and the gate's 300 s for all of them was one timeout for 90 modules.
#
# A module that skips a case unless PYTHONHASHSEED is 0 (test_shores, test_updown_steps, test_water_bake) runs with PYTHONHASHSEED=0, the seed every bake entry pins (world_bake.py,
# surface_bake.py, planes_faces_stage.py): its checks of the land code skip without it. Others keep Python's random seed.
#
# Writes OUT/MODULE.log each, OUT/times.txt (`seconds module`), OUT/failed.txt (the modules that failed, one a line), OUT/killed.txt (`module code` of those stopped from outside: 124, 129, 130, 137, 143)
# and OUT/python.log (every log under a "=== MODULE" line, then the failed ones). The run's times are merged into
# python-durations (a module not run keeps its last time; one whose file is gone is dropped). Exit 0 when every module
# passed, 1 when one failed, 5 on bad arguments; the last line on stdout says how many ran, failed and the seconds.
set -uo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 5
source tools/machine.sh   # NICE, SCRATCH (TMPDIR), PYTHON_JOBS
(( $# >= 1 )) || { echo "usage: tools/py_tests.sh OUT MODULE..." >&2; exit 5; }
out="$1"; shift
mkdir -p "$out" || exit 5
rm -f "$out/times.txt" "$out/failed.txt" "$out/killed.txt" "$out"/test_*.py.log "$out/python.log"
modules=()
for argument in "$@"; do
  module="${argument#tests/}"; module="${module#tests.}"; [[ "$module" == *.py ]] || module="$module.py"
  [[ "$module" =~ ^test_[A-Za-z0-9_]+\.py$ && -f "tests/$module" ]] || { echo "py_tests.sh: no test module $argument" >&2; exit 5; }
  modules+=("$module")
done
(( ${#modules[@]} )) || exit 0
started=$(date +%s)
limit="${PY_TEST_TIMEOUT:-300}"
[[ "$limit" =~ ^[1-9][0-9]*$ ]] || { echo "py_tests.sh: PY_TEST_TIMEOUT must be a positive number of seconds" >&2; exit 5; }
durations="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "$out")/python-durations"
printf '%s\n' "${modules[@]}" | awk '!seen[$0]++' | while read -r module; do
  seconds="$(awk -v m="$module" '$2 == m { print $1 }' "$durations" 2>/dev/null | tail -n 1)"
  echo "${seconds:-100000} $module"
done | sort -k1,1nr | awk '{ print $2 }' \
  | NICE="$NICE" LIMIT="$limit" xargs -P "$PYTHON_JOBS" -I{} sh -c '
      a=$(date +%s)
      seed=; grep -q "PYTHONHASHSEED\") != \"0\"" "tests/$1" && seed=0   # the bake pins the seed to 0; a test that names it gets the same
      ${seed:+env PYTHONHASHSEED=0} nice -n "$NICE" timeout -k 10 "$LIMIT" python3 -m unittest discover -s tests -p "$1" > "$2/$1.log" 2>&1; c=$?
      [ "$c" = 124 ] && echo "py_tests.sh: $1 timed out after $LIMIT s" >> "$2/$1.log"
      echo "$(( $(date +%s) - a )) $1" >> "$2/times.txt"
      case "$c" in 124|129|130|137|143) echo "$1 $c" >> "$2/killed.txt" ;; esac   # stopped from outside (quick_gate: KILLED)
      [ "$c" = 0 ] || echo "$1" >> "$2/failed.txt"' _ {} "$out"
code=0
[[ -s "$out/failed.txt" ]] && code=1
# A module that never wrote its time did not run to the end (xargs itself failed): not a pass.
for module in "${modules[@]}"; do
  awk -v m="$module" '$2 == m { found = 1 } END { exit !found }' "$out/times.txt" 2>/dev/null \
    || { code=1; grep -qxF "$module" "$out/failed.txt" 2>/dev/null || echo "$module" >> "$out/failed.txt"; }
done
for log in "$out"/test_*.py.log; do [[ -f "$log" ]] && { echo "=== ${log##*/}"; cat "$log"; }; done > "$out/python.log"
[[ -s "$out/failed.txt" ]] && { echo "=== FAILED modules:"; cat "$out/failed.txt"; } >> "$out/python.log"
if [[ -s "$out/times.txt" ]]; then
  # Merge, newest wins; written beside and moved, so a gate in another worktree never reads half a file.
  merged="$durations.$$"
  { cat "$out/times.txt"; cat "$durations" 2>/dev/null || true; } \
    | awk '$2 ~ /^test_.*\.py$/ && !seen[$2]++ { print }' \
    | while read -r seconds module; do [[ ! -f "tests/$module" ]] || echo "$seconds $module"; done > "$merged" \
    && mv -f "$merged" "$durations" 2>/dev/null || rm -f "$merged"
fi
echo "py_tests.sh: ${#modules[@]} modules, $(cat "$out/failed.txt" 2>/dev/null | wc -l) failed, $(( $(date +%s) - started )) s (PYTHON_JOBS=$PYTHON_JOBS)"
exit "$code"
