#!/usr/bin/env bash
# Runs Godot as gdb's own child and, after GDB_STOP_S seconds (default 600), stops it and prints every thread's
# backtrace into Godot's log, then kills it (FIX.557). For a machine whose kernel.yama.ptrace_scope is 1 (the ThinkPad):
# there `gdb -p` and `eu-stack -p` may not attach to a running Godot, but a process may still trace its own child.
# Give it to tools/headless_gpu_run.sh as the engine; the backtraces land in DIR/godot.log:
#
#   GDB_STOP_S=300 tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=mobile --timeout=900 \
#       --godot=tools/godot_under_gdb.sh -- --script res://tools/frame_cost_probe.gd -- --map=... --rooms=3162 --warm-up=off
#
# A run that ends by itself before GDB_STOP_S ends as usual (gdb then has no threads to show). GODOT_REAL is the
# engine it runs (default: machine.sh's engine_path).
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/tools/machine.sh"
real="${GODOT_REAL:-$(engine_path)}"
stop_s="${GDB_STOP_S:-600}"
command -v gdb > /dev/null || { echo "godot_under_gdb: no gdb here" >&2; exit 2; }
gdb -q -batch -ex 'set pagination off' -ex 'set print thread-events off' \
  -ex 'handle SIGUSR1 SIGUSR2 SIGPIPE SIG32 SIG33 SIG34 SIG35 nostop noprint pass' \
  -ex run -ex 'echo \n=== GDB thread backtraces (FIX.557) ===\n' -ex 'info threads' -ex 'thread apply all bt 60' \
  -ex kill --args "$real" "$@" &
gdb_pid=$!
(
  waited=0
  while (( waited < stop_s )) && kill -0 "$gdb_pid" 2> /dev/null; do sleep 1; waited=$((waited + 1)); done
  inferior="$(pgrep -P "$gdb_pid" | head -1)"
  [[ -n $inferior ]] && { echo "godot_under_gdb: ${stop_s}s up, stopping Godot $inferior for its backtraces"; kill -INT "$inferior"; }
) &
watcher=$!
wait "$gdb_pid"
status=$?
kill "$watcher" 2> /dev/null
exit "$status"
