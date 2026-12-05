#!/usr/bin/env bash
# A short perf measurement, safe on the ThinkPad (docs/manual/profiling.md, "perf_quick"): ONE Godot through a slot, off
# screen, a few seconds, with Godot's own --print-fps and --gpu-profile, and a summary printed at the end.
#
#   tools/perf_quick.sh --room=ID [--seconds=20] [--method=forward_plus|mobile|gl_compatibility] [--size=1280x720] [--label=NAME] [--no-gpu-profile]
#   tools/perf_quick.sh --scene=res://scenes/x.tscn [the same]
#   tools/perf_quick.sh --headless --room=ID       the scripts' cost only (nothing drawn: no GPU numbers)
#
# --room: the game's scene at that room of the map (tools/perf_probe.gd --room=ID --steps=N: it streams the window in until
#   settled and walks; its PERF lines are kept). --scene: that scene alone (tools/perf_quick.gd: --seconds of frame times
#   after a 3 s warm-up, one PERFQ line).
# Off screen like tools/perf_tour.sh: cage on the Intel render node where cage is installed (the ThinkPad), else Xvfb with
# the NVIDIA ICD (arch, capped near 50 fps there: PERF.1). Never a window on the user's screen.
# Refuses (exit 75) while a landing package runs on this machine; other recorded jobs (tools/job.sh list) are named in a WARN
# line, since they share the CPU and GPU with the measurement. The Godot itself waits for a slot (tools/godot_slot.sh).
# --room loads the whole map first (most of a minute on arch; perf_probe.gd's PERF lines say how long), then measures.
# The raw run: <storage>/perf/quick/<date>-<label>-<host>/ (godot.log, gpu.csv, summary.txt).
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
room="" scene="" seconds=20 method="" size="1280x720" label="quick" gpu_profile=1 headless=0
for arg in "$@"; do
  case "$arg" in
    --room=*) room="${arg#*=}" ;;
    --scene=*) scene="${arg#*=}" ;;
    --seconds=*) seconds="${arg#*=}" ;;
    --method=*) method="${arg#*=}" ;;
    --size=*) size="${arg#*=}" ;;
    --label=*) label="${arg#*=}" ;;
    --no-gpu-profile) gpu_profile=0 ;;
    --headless) headless=1 ;;
    *) echo "perf_quick: unknown $arg" >&2; exit 2 ;;
  esac
done
[[ -n "$room" || -n "$scene" ]] || { echo "perf_quick: --room=ID or --scene=res://...tscn" >&2; exit 2; }
[[ -z "$room" || -z "$scene" ]] || { echo "perf_quick: --room or --scene, not both" >&2; exit 2; }
[[ "$seconds" =~ ^[0-9]+$ ]] && (( seconds >= 1 && seconds <= 120 )) || { echo "perf_quick: --seconds=1..120 (short runs only; tools/perf_tour.sh for long ones)" >&2; exit 2; }
# The list read whole first: `job.sh list | grep -q` under pipefail fails the pipeline when grep stops early (SIGPIPE).
jobs_now="$(tools/job.sh list 2>/dev/null | grep " RUNNING " || true)"
if grep -q '^package-' <<<"$jobs_now"; then
  echo "perf_quick: a landing package runs on this machine (tools/job.sh list): not now" >&2
  exit 75
fi
[[ -z "$jobs_now" ]] || echo "perf_quick: WARN: $(grep -c . <<<"$jobs_now") other job(s) run on this machine; the numbers share it ($(awk '{print $1}' <<<"$jobs_now" | paste -sd ' '))"

[[ -n "$method" ]] || method="$(tools/game_renderer.sh)" || exit 2   # the game's own renderer (PERF.46)
storage="$(python3 tools/store_paths.py storage)"
host="$(uname -n | cut -d. -f1)"
out="$storage/perf/quick/$(date +%F-%H%M%S)-${label//\//_}-$host"
mkdir -p "$out"
engine=(--print-fps)
(( gpu_profile && ! headless )) && engine+=(--gpu-profile)
if [[ -n "$room" ]]; then
  steps=$(( seconds / 2 > 4 ? seconds / 2 : 4 ))
  script=(--script res://tools/perf_probe.gd -- "--map=$(python3 tools/store_paths.py map)" "--room=$room" "--steps=$steps")
  done_re=""   # headless_gpu_run.sh's own: perf_probe.gd's last line
else
  script=(--script res://tools/perf_quick.gd -- "--scene=$scene" "--seconds=$seconds")
  done_re='^PERFQ frames='
fi
echo "perf_quick: ${room:+room $room}${scene:+scene $scene}, ${seconds}s, $([[ $headless == 1 ]] && echo headless || echo "$method $size off screen") -> $out"
if (( headless )); then
  (tools/godot_slot.sh timeout --kill-after=10 $(( seconds + 240 )) ./run.sh --headless "${engine[@]}" "${script[@]}") > "$out/godot.log" 2>&1
  code=$?
else
  if command -v cage >/dev/null; then
    display=(--display=cage)
  else
    display=(--display=xvfb --vk-icd=/usr/share/vulkan/icd.d/nvidia_icd.json --egl-vendor=/usr/share/glvnd/egl_vendor.d/10_nvidia.json)
  fi
  mkdir -p "$out/data" "$out/cache"
  tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out" --method="$method" --size="$size" --data="$out/data" \
    --cache="$out/cache" --timeout=$(( seconds + 240 )) ${done_re:+--done="$done_re"} "${display[@]}" -- "${engine[@]}" "${script[@]}" \
    > "$out/runner.log" 2>&1
  code=$?
fi
log="$out/godot.log"
{
  echo "perf_quick: exit $code; log $log"
  grep -m 1 -E '^(Vulkan|OpenGL).*- (Forward|Mobile|Compat)|^Vulkan [0-9.]+ - ' "$log" | sed 's/^/adapter: /'
  python3 tools/perf_quick_summary.py "$log" | sed -n 1p   # --print-fps, the second half
  grep -E '^PERFQ frames=|^PERF [a-z0-9_]*(settled|frame|worst|over)[a-z0-9_]*=' "$log" | head -n 20
  python3 tools/perf_quick_summary.py "$log" | sed 1d   # --gpu-profile: the passes' second-half means
} | tee "$out/summary.txt"
exit "$code"
