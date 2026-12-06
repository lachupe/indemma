#!/usr/bin/env bash
# PERF.1, the load test tour, one run: tools/perf_tour.gd in its own user:// and shader caches, through a Godot slot,
# off screen, then tools/perf_tour.py adds its rows to docs/perf/tour-results.md (--no-table: not).
#
#   tools/perf_tour.sh --mode=gpu|headless [--preset=laptop|balanced|full] [--cold] [--label=PERF.7-before] \
#       [--legs=shire,mirkwood] [--no-table] [--size=1920x1080] [--method=forward_plus|mobile|gl_compatibility] [--display=window] [--dynamic=on|off]
#
# --mode=gpu (the deciding one): a real renderer off screen through tools/headless_gpu_run.sh in cage, on the NVIDIA
#   driver where its ICD is installed, else on the Intel render node; Xvfb with the NVIDIA ICD where cage is missing. --display=window instead: a
#   full-screen window on the caller's desktop (DISPLAY / WAYLAND_DISPLAY), the way the game is played; it shows on the
#   user's screen, so only with their yes. Arch's PERF runs use it: Xvfb caps arch near 50 fps (PERF.1). --mode=headless: draws nothing,
#   the scripts' cost alone.
# --method: the renderer; without it the game's own (tools/game_renderer.sh, project.godot), and the first line says which.
# --preset: the preset's rows written into the tour's own user:// (default laptop; a PERF ticket runs the machine's own:
#   laptop on the ThinkPad, full on arch). The frame cap is off in every run.
# Caches: <storage>/perf/tour/state/<host>-<preset>-<mode> holds the run's user:// and shader caches. --cold empties it
#   first (Godot's and the driver's caches; the OS's page cache stays). Without --cold the run is warm only where a run
#   filled the folder before: the first run on a machine is cold whatever it says (the row says which).
# The raw run: <storage>/perf/tour/runs/<date>-<label>-<host>-<preset>-<mode>/ (godot.log, tour.txt, gpu.csv).
# Refuses (exit 75) while a landing package or another job is recorded as running on this machine (tools/job.sh list).
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
mode="" preset="laptop" cold=0 label="run" legs="" table=1 size="1920x1080" method="" window=0 dynamic=""
for arg in "$@"; do
  case "$arg" in
    --mode=*) mode="${arg#*=}" ;;
    --preset=*) preset="${arg#*=}" ;;
    --cold) cold=1 ;;
    --label=*) label="${arg#*=}" ;;
    --legs=*) legs="${arg#*=}" ;;
    --no-table) table=0 ;;
    --size=*) size="${arg#*=}" ;;
    --method=*) method="${arg#*=}" ;;
    --display=window) window=1 ;;
    --dynamic=on|--dynamic=off) dynamic="${arg#*=}" ;;
    *) echo "perf_tour: unknown $arg" >&2; exit 2 ;;
  esac
done
[[ "$mode" == gpu || "$mode" == headless ]] || { echo "perf_tour: --mode=gpu|headless" >&2; exit 2; }
[[ "$preset" =~ ^(laptop|balanced|full)$ ]] || { echo "perf_tour: --preset=laptop|balanced|full" >&2; exit 2; }

if "$root/tools/job.sh" list 2>/dev/null | grep -q " RUNNING "; then
  echo "perf_tour: a recorded job runs on this machine (tools/job.sh list): not now" >&2
  "$root/tools/job.sh" list | grep " RUNNING " >&2
  exit 75
fi

[[ -n "$method" ]] || method="$("$root/tools/game_renderer.sh")" || exit 2
storage="$(python3 "$root/tools/store_paths.py" storage)"
map="$(python3 "$root/tools/store_paths.py" map)"
host="$(uname -n | cut -d. -f1)"
state="$storage/perf/tour/state/$host-$preset-$mode"
out="$storage/perf/tour/runs/$(date +%F-%H%M)-${label//\//_}-$host-$preset-$mode"
if (( cold )); then rm -rf "$state"; fi
caches="warm"
[[ -d "$state/data" ]] || caches="cold"
mkdir -p "$state/data" "$state/cache" "$out"
export INDEMMA_TOUR_DATA="$state/data"
args=(--map="$map" --tour=res://tools/perf_tour.json --preset="$preset" --label="$label")
[[ -n "$legs" ]] && args+=(--legs="$legs")
[[ -n "$dynamic" ]] && args+=(--dynamic-scale="$dynamic")
echo "perf_tour: renderer $([[ $mode == gpu ]] && echo "$method" || echo "none (headless draws nothing; the game runs $method)") $mode $preset $caches -> $out"

if [[ "$mode" == gpu ]]; then
  if (( window )) && [[ -f /usr/share/vulkan/icd.d/nvidia_icd.json ]]; then
    display=(--display=window --vk-icd=/usr/share/vulkan/icd.d/nvidia_icd.json
      --egl-vendor=/usr/share/glvnd/egl_vendor.d/10_nvidia.json)
  elif (( window )); then
    display=(--display=window)   # headless_gpu_run's defaults: Intel's Vulkan and Mesa's EGL (the ThinkPad)
  elif command -v cage >/dev/null && [[ -f /usr/share/vulkan/icd.d/nvidia_icd.json ]]; then
    display=(--display=cage --vk-icd=/usr/share/vulkan/icd.d/nvidia_icd.json
      --egl-vendor=/usr/share/glvnd/egl_vendor.d/10_nvidia.json --expect=NVIDIA)
  elif command -v cage >/dev/null; then
    display=(--display=cage)
  else
    display=(--display=xvfb --vk-icd=/usr/share/vulkan/icd.d/nvidia_icd.json
      --egl-vendor=/usr/share/glvnd/egl_vendor.d/10_nvidia.json)
  fi
  "$root/tools/class_cache.sh" ensure "$root" || { echo "perf_tour: the class cache is still out of date" >&2; exit 3; }
  "$root/tools/godot_slot.sh" "$root/tools/headless_gpu_run.sh" --out="$out" --method="$method" --size="$size" \
    --data="$state/data" --cache="$state/cache" --timeout=1500 --done='^STAMP .* end ' "${display[@]}" \
    -- --script res://tools/perf_tour.gd -- "${args[@]}"
  code=$?
  log="$out/godot.log"
else
  (cd "$root" && XDG_DATA_HOME="$state/data" XDG_CACHE_HOME="$state/cache" "$root/tools/godot_slot.sh" ./run.sh --headless \
    --script tools/perf_tour.gd -- "${args[@]}") > "$out/godot.log" 2>&1
  code=$?
  log="$out/godot.log"
fi
grep -E "^(ENV|START|PRESET|STAMP|TOUR) " "$log" > "$out/tour.txt"
grep -E "^(START|TOUR .* leg=total|STAMP) " "$out/tour.txt"
if ! grep -q "leg=total" "$out/tour.txt"; then
  echo "perf_tour: no total line (exit $code); see $log" >&2
  exit 1
fi
if (( table )); then
  python3 "$root/tools/perf_tour.py" add "$out/tour.txt" --commit="$(git -C "$root" rev-parse --short HEAD)" \
    --machine="$host" --mode="$mode" --preset="$preset" --caches="$caches" --method="$method" --table="$root/docs/perf/tour-results.md"
fi
