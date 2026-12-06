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
# Every module runs under Python's own random hash seed: the land code gives the same bytes under any seed (FIX.365,
# tools/planes_seed_identity.py), so a test that comes out differently from one run to the next has found an order that leaks.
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
rm -f "$out/times.txt" "$out/failed.txt" "$out/killed.txt" "$out/reused.txt" "$out"/test_*.py.log "$out/python.log"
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
common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "$out")"
durations="$common/python-durations"
passes="$common/python-passes"
tree_key() { [[ -z "$(git status --porcelain --untracked-files=no 2>/dev/null)" ]] && git rev-parse -q --verify 'HEAD^{tree}' 2>/dev/null; }
tree="$(tree_key)"
reused=()
if [[ -n "$tree" && -f "$passes/$tree" ]]; then
  mapfile -t reusable < <(python3 tools/preflight.py modules 2>/dev/null | grep -xF -f <(git ls-files tests | sed 's|^tests/||') | grep -xF -f "$passes/$tree")
  left=()
  for module in "${modules[@]}"; do
    if printf '%s\n' "${reusable[@]}" | grep -qxF "$module"; then reused+=("$module"); else left+=("$module"); fi
  done
  modules=("${left[@]}")
  printf '%s\n' "${reused[@]}" | grep . > "$out/reused.txt"
fi
if (( ${#modules[@]} )); then
  printf '%s\n' "${modules[@]}" | awk '!seen[$0]++' | while read -r module; do
    seconds="$(awk -v m="$module" '$2 == m { print $1 }' "$durations" 2>/dev/null | tail -n 1)"
    echo "${seconds:-100000} $module"
  done | sort -k1,1nr | awk '{ print $2 }' \
    | NICE="$NICE" LIMIT="$limit" xargs -P "$PYTHON_JOBS" -I{} sh -c '
        a=$(date +%s)
        nice -n "$NICE" timeout -k 10 "$LIMIT" python3 -m unittest discover -s tests -p "$1" > "$2/$1.log" 2>&1; c=$?
        [ "$c" = 124 ] && echo "py_tests.sh: $1 timed out after $LIMIT s" >> "$2/$1.log"
        echo "$(( $(date +%s) - a )) $1" >> "$2/times.txt"
        case "$c" in 124|129|130|137|143) echo "$1 $c" >> "$2/killed.txt" ;; esac
        [ "$c" = 0 ] || echo "$1" >> "$2/failed.txt"' _ {} "$out"
fi
code=0
[[ -s "$out/failed.txt" ]] && code=1
for module in "${modules[@]}"; do
  awk -v m="$module" '$2 == m { found = 1 } END { exit !found }' "$out/times.txt" 2>/dev/null \
    || { code=1; grep -qxF "$module" "$out/failed.txt" 2>/dev/null || echo "$module" >> "$out/failed.txt"; }
done
if [[ -n "$tree" && "$(tree_key)" == "$tree" ]] && (( ${#modules[@]} )); then
  mkdir -p "$passes"
  printf '%s\n' "${modules[@]}" | grep -vxF -f <(cat "$out/failed.txt" 2>/dev/null; echo /) >> "$passes/$tree"
  ls -t "$passes" | tail -n +41 | sed "s|^|$passes/|" | xargs -r rm -f
fi
for log in "$out"/test_*.py.log; do [[ -f "$log" ]] && { echo "=== ${log##*/}"; cat "$log"; }; done > "$out/python.log"
[[ -s "$out/failed.txt" ]] && { echo "=== FAILED modules:"; cat "$out/failed.txt"; } >> "$out/python.log"
if [[ -s "$out/times.txt" ]]; then
  merged="$durations.$$"
  { cat "$out/times.txt"; cat "$durations" 2>/dev/null || true; } \
    | awk '$2 ~ /^test_.*\.py$/ && !seen[$2]++ { print }' \
    | while read -r seconds module; do [[ ! -f "tests/$module" ]] || echo "$seconds $module"; done > "$merged" \
    && mv -f "$merged" "$durations" 2>/dev/null || rm -f "$merged"
fi
again=""
(( ${#reused[@]} )) && again="; ${#reused[@]} not run again, passed on this tree (tools/preflight.py modules)"
echo "py_tests.sh: ${#modules[@]} modules, $(cat "$out/failed.txt" 2>/dev/null | wc -l) failed, $(( $(date +%s) - started )) s (PYTHON_JOBS=$PYTHON_JOBS)$again"
exit "$code"
