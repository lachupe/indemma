#!/usr/bin/env bash
# Wait until processes are gone, without the self-match trap of `while pgrep -f "x"; do sleep; done`: that loop's
# own shell (and the agent's `bash -c` wrapper around it) carries "x" in its command line, so it waits forever.
# Here the caller's own process chain and every other wait_gone.sh waiter are left out of the match.
#
#   tools/wait_gone.sh [--timeout=S] [--poll=S] <pid>...       wait until each pid has exited (kill -0)
#   tools/wait_gone.sh [--timeout=S] [--poll=S] -f <pattern>   wait until no other process's command line matches
#
# Exit 0 when gone, 124 on timeout (default 3600 s, so a forgotten wait never runs for hours).
# Prefer a pid when you started the job yourself (`job & pid=$!`); a pattern is for jobs you did not start.
# Better still, run the job in the foreground or as a harness background task, which reports when it ends.
set -uo pipefail
source "$(dirname "$0")/lib/machine.sh"
timeout=3600 poll=5 pattern="" pids=()
while (( $# )); do
  case "$1" in
    --timeout=*) timeout="${1#--timeout=}" ;;
    --poll=*) poll="${1#--poll=}" ;;
    -f) shift; pattern="${1:-}" ;;
    *[!0-9]*|"") echo "wait_gone.sh: not a pid: $1 (use -f <pattern> for a command-line match)" >&2; exit 2 ;;
    *) pids+=("$1") ;;
  esac
  shift
done
[[ -z "$pattern" && ${#pids[@]} -eq 0 ]] && { echo "usage: wait_gone.sh [--timeout=S] <pid>... | -f <pattern>" >&2; exit 2; }

# This process and every ancestor: their command lines may hold the pattern as text.
mine=" $$ "
p=$$
while [[ "$p" -gt 1 ]]; do
  p="$(proc_parent "$p")"
  [[ -n "$p" ]] || break
  mine+="$p "
done

alive() {
  local pid
  for pid in "${pids[@]}"; do kill -0 "$pid" 2>/dev/null && return 0; done
  [[ -n "$pattern" ]] || return 1
  for pid in $(pgrep -f -- "$pattern"); do
    [[ "$mine" == *" $pid "* ]] && continue
    grep -q 'wait_gone\.sh' <(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null) && continue
    return 0
  done
  return 1
}

start=$SECONDS
while alive; do
  if (( SECONDS - start >= timeout )); then
    echo "wait_gone.sh: still running after ${timeout} s: ${pattern:-${pids[*]}}" >&2
    exit 124
  fi
  sleep "$poll"
done
exit 0
