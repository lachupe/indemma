#!/usr/bin/env bash
# The rendering change's fixed capture set (docs/tasks/archive/height-field/render.md, R0): the places where see-throughs were
# reported, each at four fixed views taken through the capture console (tools/capture_console.gd, one boot), off screen on this machine's GPU
# (headless_gpu_run.sh --gpu=auto): a play orbit (size 46, pitch 0.7, yaw 0), the same turned to the east (yaw 90), a wide orbit (size 140, pitch 0.6)
# and the eyes (bearings 0 and 180). Before and after a step: the same command with another OUT.
#
#   tools/render_capture_set.sh OUT forward_plus|gl_compatibility [rooms comma list] [console lines, e.g. '#doors open']
#
# CAPTURE_VIEWS=play,wide (any of play, playE, wide, far (size 300: the distance dial's far end), eyesN (the eyes at bearing N: eyes0, eyes90, eyes180 ...), frontN/frontE/frontS/frontW: eye level outside that side, looking at the wall, CAPTURE_FRONT_DIST units off the room's centre, default 7) takes those views alone (tools/mapedit_batch.py).
#
# A picture is OUT/<room>-<view>.png. Run it through tools/godot_slot.sh in the caller (it is one Godot).
set -euo pipefail
cd "$(dirname "$0")/.."
source ./map.conf
out="$1"; method="$2"
rooms="${3:-8186,7625,7623,8083,8551,8569,8490,8256,15251,15274,118738,8207,8088}"
extra=("${@:4}")
views=()
IFS=',' read -ra list <<< "$rooms"
IFS=',' read -ra wanted <<< "${CAPTURE_VIEWS:-play,playE,wide,eyes0,eyes180}"
for line in "${extra[@]}"; do
  [[ "$line" == \#* ]] || { echo "render_capture_set.sh: $line is no console line (FEAT.355: '#doors open', '#hour 23' ...)" >&2; exit 2; }
done
for room in "${list[@]}"; do
  for view in "${wanted[@]}"; do
    case "$view" in
      play) views+=("#view $room-play:$room:orbit:0:0.7:46") ;;
      playE) views+=("#view $room-playE:$room:orbit:90:0.7:46") ;;
      wide) views+=("#view $room-wide:$room:orbit:0:0.6:140") ;;
      far) views+=("#view $room-far:$room:orbit:0:0.6:300") ;;
      eyes[0-9]*) views+=("#view $room-$view:$room:eyes:${view#eyes}") ;;
      front[NESW]) views+=("#view $room-$view:$room:outside:$(case "${view#front}" in N) echo north;; E) echo east;; S) echo south;; W) echo west;; esac):${CAPTURE_FRONT_DIST:-7}") ;;
      *) echo "render_capture_set.sh: unknown view $view" >&2; exit 2 ;;
    esac
  done
done
mkdir -p "$out"
# A model the branch brought with no import run in this checkout stands as its stand-in in every picture (FEAT.290's lcplants,
# 2026-11-16): import it first, under run.sh's lock, through the exclusive slot.
if ! python3 tools/import_cache.py missing --under assets > /dev/null; then
  echo "render_capture_set.sh: assets without an import here; importing once first" >&2
  mkdir -p .godot
  flock .godot/import.lock tools/godot_slot.sh --exclusive ./run.sh --headless --import > .godot/capture-import.log 2>&1 || true
fi
# FEAT.355: one #view line a picture in one console script, the extra lines first; the console waits for each view to settle.
script="$out/capture-script.txt"
{ echo "## render_capture_set.sh, $(date +%F' '%H:%M), ${#views[@]} views"; printf '%s\n' "${extra[@]}" "${views[@]}"; } | grep -v '^$' > "$script"
STAGGER=${STAGGER:-0} tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out/run" --method="$method" --gpu=auto \
  --size=1280x800 --done='^Capture console: done' --timeout=$(( 240 + 45 * ${#views[@]} )) -- \
  --fixed-fps "${CAPTURE_FPS:-30}" --script res://tools/capture_console.gd -- --map="$MUME_MAP" --out="$out" --size=1280x800 --capture-script="$script"
