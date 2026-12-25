#!/usr/bin/env bash
set -uo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root" || exit 5
source tools/machine.sh
board_env="$(python3 -B tools/status_store.py board-env)" && [[ -n "$board_env" ]] || { echo "py_tests.sh: tools/status_store.py board-env failed" >&2; exit 5; }
# shellcheck disable=SC2086
unset $board_env
(( $# >= 1 )) || { echo "usage: tools/py_tests.sh OUT MODULE..." >&2; exit 5; }
out="$1"; shift
mkdir -p "$out" || exit 5
rm -f "$out/times.txt" "$out/failed.txt" "$out/killed.txt" "$out/reused.txt" "$out/noslot.txt" "$out/parts.txt" "$out"/test_*.py.log "$out/python.log"
modules=()
for argument in "$@"; do
  module="${argument#tests/}"; module="${module#tests.}"; [[ "$module" == *.py ]] || module="$module.py"
  [[ "$module" =~ ^test_[A-Za-z0-9_]+\.py$ && -f "tests/$module" ]] || { echo "py_tests.sh: no test module $argument" >&2; exit 5; }
  modules+=("$module")
done
(( ${#modules[@]} )) || exit 0
lease_line="$(python3 -B tools/machine_lease.py check)"
if (( $? == 75 )); then echo "py_tests.sh: NO SLOT, not started (neither pass nor failure): $lease_line" >&2; exit 75; fi
run_record started --kind=tests --name=py_tests.sh
trap 'run_record ended' EXIT
[[ -z "${MACHINE_LEASE:-}" ]] || lease_beat "$MACHINE_LEASE"
started=$(date +%s)
limit="${PY_TEST_TIMEOUT:-300}"
[[ "$limit" =~ ^[1-9][0-9]*$ ]] || { echo "py_tests.sh: PY_TEST_TIMEOUT must be a positive number of seconds" >&2; exit 5; }
common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "$out")"
durations="$common/python-durations"
said="$out/parts.txt"
passes="$common/python-passes"
tree_key() { [[ -z "$(git status --porcelain --untracked-files=no 2>/dev/null)" ]] && git rev-parse -q --verify 'HEAD^{tree}' 2>/dev/null; }
tree="$(tree_key)"
[[ -z "${MUME_WORLD_FINE:-}" && -z "${INDEMMA_HEIGHTS:-}" ]] || tree=""
trace=0
[[ "${PY_TEST_REUSE:-1}" == 1 && "${TEST_RECORD:-0}" == 1 ]] && command -v strace > /dev/null && trace=1
reused=()
if (( trace )); then
  declare -A held=()
  while read -r module when _seconds; do held[$module]="$when"; done < <(python3 tools/part_cache.py lookup "${modules[@]}")
  left=()
  for module in "${modules[@]}"; do
    if [[ -n "${held[$module]:-}" ]]; then
      reused+=("$module"); echo "$module held from ${held[$module]}" >> "$said"
    else left+=("$module"); fi
  done
  modules=("${left[@]}")
  printf '%s\n' "${reused[@]}" | grep . > "$out/reused.txt"
elif [[ "${PY_TEST_REUSE:-1}" == 1 && -n "$tree" && -f "$passes/$tree" ]]; then
  mapfile -t reusable < <(python3 tools/preflight.py modules 2>/dev/null | grep -xF -f <(git ls-files tests | sed 's|^tests/||') | grep -xF -f "$passes/$tree")
  declare -A passed=()
  for name in "${reusable[@]}"; do passed[$name]=1; done
  left=()
  for module in "${modules[@]}"; do
    if [[ -n "${passed[$module]:-}" ]]; then reused+=("$module"); else left+=("$module"); fi
  done
  modules=("${left[@]}")
  printf '%s\n' "${reused[@]}" | grep . > "$out/reused.txt"
fi
unset PY_TEST_REUSE
if (( ${#modules[@]} )); then
  declare -A last=()
  if [[ -f "$durations" ]]; then
    while read -r seconds module; do
      [[ "$seconds" =~ ^[0-9]+$ && "$module" =~ ^test_[A-Za-z0-9_]+\.py$ ]] && last[$module]="$seconds"
    done < "$durations"
  fi
  printf '%s\n' "${modules[@]}" | awk '!seen[$0]++' | while read -r module; do
    echo "${last[$module]:-100000} $module"
  done | sort -k1,1nr | awk '{ print $2 }' \
    | NICE="$NICE" LIMIT="$limit" TRACE="$trace" xargs -P "$PYTHON_JOBS" -I{} sh -c '
        a=$(date +%s)
        if grep -qx "# runs: godot" "tests/$1"; then
          echo "$1 asked (it runs Godot)" >> "$2/parts.txt"
          GODOT_SLOT_TIMEOUT="${GODOT_SLOT_TIMEOUT:-$LIMIT}" nice -n "$NICE" python3 -m tools.python_test_timeout "$1" "$LIMIT"
        elif [ "$TRACE" = 1 ]; then
          nice -n "$NICE" python3 tools/part_cache.py module "$1" "--limit=$LIMIT" "--said=$2/parts.txt"
        else
          nice -n "$NICE" timeout -k 10 "$LIMIT" python3 -m unittest discover -s tests -p "$1"
        fi > "$2/$1.log" 2>&1
        c=$?
        [ "$c" = 124 ] && echo "py_tests.sh: $1 timed out after $LIMIT s" >> "$2/$1.log"
        echo "$(( $(date +%s) - a )) $1" >> "$2/times.txt"
        case "$c" in 124|129|130|137|143) echo "$1 $c" >> "$2/killed.txt" ;; esac
        case "$c" in 0) ;; 75) echo "$1" >> "$2/noslot.txt" ;; *) echo "$1" >> "$2/failed.txt" ;; esac' _ {} "$out"
fi
code=0
[[ -s "$out/noslot.txt" ]] && code=75
[[ -s "$out/failed.txt" ]] && code=1
declare -A completed=()
if [[ -f "$out/times.txt" ]]; then
  while read -r seconds module; do
    [[ "$seconds" =~ ^[0-9]+$ && -n "$module" ]] && completed[$module]=1
  done < "$out/times.txt"
fi
for module in "${modules[@]}"; do
  [[ -n "${completed[$module]:-}" ]] || { code=1; grep -qxF "$module" "$out/failed.txt" 2>/dev/null || echo "$module" >> "$out/failed.txt"; }
done
for log in "$out"/test_*.py.log; do [[ -f "$log" ]] && { echo "=== ${log##*/}"; cat "$log"; }; done > "$out/python.log"
[[ -s "$out/failed.txt" ]] && { echo "=== FAILED modules:"; cat "$out/failed.txt"; } >> "$out/python.log"
if [[ -s "$out/times.txt" ]]; then
  merged="$durations.$$"
  { cat "$out/times.txt"; cat "$durations" 2>/dev/null || true; } \
    | awk '$2 ~ /^test_.*\.py$/ && !seen[$2]++ { print }' \
    | while read -r seconds module; do [[ ! -f "tests/$module" ]] || echo "$seconds $module"; done > "$merged" \
    && mv -f "$merged" "$durations" 2>/dev/null || rm -f "$merged"
fi
if (( ! trace )) && [[ -n "$tree" && "$(tree_key)" == "$tree" ]] && (( ${#modules[@]} )); then
  mkdir -p "$passes"
  printf '%s\n' "${modules[@]}" | grep -vxF -f <(cat "$out/failed.txt" "$out/noslot.txt" 2>/dev/null; echo /) >> "$passes/$tree"
  ls -t "$passes" | tail -n +41 | sed "s|^|$passes/|" | xargs -r rm -f
fi
again=""
[[ ! -s "$out/noslot.txt" ]] || again="; NO SLOT, not proved: $(paste -sd ' ' "$out/noslot.txt")"
[[ ! -s "$said" ]] || sort "$said" | sed 's/^/part: /'
[[ -z "${MACHINE_LEASE:-}" ]] || python3 -B tools/machine_lease.py check > /dev/null
echo "py_tests.sh: $(( ${#modules[@]} + ${#reused[@]} )) modules, $(cat "$out/failed.txt" 2>/dev/null | wc -l) failed, $(( $(date +%s) - started )) s (PYTHON_JOBS=$PYTHON_JOBS); ${#modules[@]} asked, ${#reused[@]} held$again"
exit "$code"
