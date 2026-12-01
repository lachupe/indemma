#!/usr/bin/env bash
# One Tracy capture of a headless Godot run, off screen, through a Godot slot (docs/manual/profiling.md): tracy-capture
# listens first, the game runs with INDEMMA_TRACY=1, the trace is saved and its zones summed (tracy-csvexport).
#
#   tools/tracy_capture.sh [--label=NAME] [--port=8187] [--seconds=120] [--top=20] -- ARGS FOR run.sh
#   tools/tracy_capture.sh --label=load -- --headless --script tools/perf_probe.gd -- --map="$(tools/store_paths.py map)" --load --steps=20 --fps=60
#
# Needs tools/build_tracy.sh (the extension in this checkout) and tools/build_tracy.sh --tools (the capture tools, once a
# machine). Writes <storage>/perf/tracy/<date>-<label>/: capture.tracy (open it in the viewer of the same Tracy version),
# zones.csv, godot.log, and prints the zones by total time. The client waits at exit until the capture has every event
# (TRACY_NO_EXIT), so a capture that fails to connect would hold the game: the run has a timeout (--seconds plus a minute).
# For a live look from another machine instead, see the manual (an ssh tunnel to the port; the viewer connects to it).
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
label="run" port="8187" seconds="120" top="20"
while (( $# )); do
  case "$1" in
    --label=*) label="${1#*=}" ;;
    --port=*) port="${1#*=}" ;;
    --seconds=*) seconds="${1#*=}" ;;
    --top=*) top="${1#*=}" ;;
    --) shift; break ;;
    *) echo "tracy_capture: unknown $1 (the game's arguments go after --)" >&2; exit 2 ;;
  esac
  shift
done
(( $# )) || { echo "tracy_capture: give the run.sh arguments after --" >&2; exit 2; }
tools_dir="$(tools/build_tracy.sh --where | sed -n 's/^tracy tools: //p')"
[[ -x "$tools_dir/tracy-capture" && -x "$tools_dir/tracy-csvexport" ]] || { echo "tracy_capture: no capture tools in $tools_dir: tools/build_tracy.sh --tools" >&2; exit 3; }
[[ -f native/tracy/bin/libmume_tracy.so ]] || { echo "tracy_capture: native/tracy/bin/libmume_tracy.so is missing: tools/build_tracy.sh" >&2; exit 3; }
out="$(python3 tools/store_paths.py storage)/perf/tracy/$(date +%F-%H%M%S)-${label//\//_}"
mkdir -p "$out"
echo "tracy_capture: $out"
# -f: overwrite; -s: stop after that many seconds even if the game goes on.
"$tools_dir/tracy-capture" -o "$out/capture.tracy" -a 127.0.0.1 -p "$port" -f -s "$seconds" > "$out/capture.log" 2>&1 &
capture=$!
INDEMMA_TRACY=1 TRACY_PORT="$port" TRACY_NO_EXIT=1 timeout --kill-after=10 "$(( seconds + 60 ))" \
  tools/godot_slot.sh ./run.sh "$@" > "$out/godot.log" 2>&1
code=$?
wait "$capture"
capture_code=$?
grep -m 1 '^tracy:' "$out/godot.log" | sed 's/^/tracy_capture: game: /'
echo "tracy_capture: game exit $code, capture exit $capture_code"
[[ -s "$out/capture.tracy" ]] || { echo "tracy_capture: no trace written; $out/capture.log" >&2; tail -n 5 "$out/capture.log" >&2; exit 1; }
"$tools_dir/tracy-csvexport" "$out/capture.tracy" > "$out/zones.csv"
python3 - "$out/zones.csv" "$top" <<'EOF'
import csv, sys
rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8")))
rows.sort(key=lambda r: int(r["total_ns"]), reverse=True)
print(f"tracy_capture: {len(rows)} zones; by total time:")
print(f"  {'zone':32} {'calls':>8} {'total ms':>10} {'mean ms':>9} {'max ms':>9}")
for r in rows[: int(sys.argv[2])]:
    print(f"  {r['name'][:32]:32} {int(r['counts']):8d} {int(r['total_ns']) / 1e6:10.1f} {int(r['mean_ns']) / 1e6:9.3f} {int(r['max_ns']) / 1e6:9.2f}")
EOF
exit "$code"
