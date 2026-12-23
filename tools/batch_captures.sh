#!/usr/bin/env bash
# The off-screen capture set of TODO P.1 (docs/current/world-streaming.md, "Batching"): the poses every batching landing is
# compared on, with batching on and off, in both renderers. Off screen only: the capture console (tools/capture_console.gd, FEAT.355) under tools/xvfb.sh,
# through tools/godot_slot.sh (NICE, a timeout, one machine-wide slot). Nothing opens on the screen.
#
#   tools/batch_captures.sh OUT_DIR [fp|gl] [--map=/path/adra.xml] [--views=p1-bree,p1-bree-eyes] ['#console line' ...]
#
# fp draws with Forward+ (the default), gl with the Compatibility renderer (OpenGL 3, as the fallback and the web).
# The pictures land in OUT_DIR/<pose>.png; compare two sets with tools/capture_diff.py. --views= takes only the poses
# named. The poses:
#   p1-bree         Bree (117089), the default play zoom (size 21)
#   p1-bree150      the same, zoomed out to size 150 (the most draws)
#   p1-bree-eyes    the same room, first person, looking north
#   p1-faded        the Prancing Pony (117079), close: walls between the camera and the character fade
#   p1-shared       Bree's houses side by side (117078): shared walls, segmented sides
#   p1-underground  Rowan's mine (554): the rock layer
#   p1-miniature    Hobbiton (2463): a miniature
#   p1-misty        the Misty Mountains, Bottom of a Cliff (8544): bands and vegetation
#   p1-pony-eyes    inside the Prancing Pony, first person: a house interior's small props
# The game's own environment is passed through as it is (INDEMMA_BATCHING=off, the switch L3 adds).
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/lib/machine.sh
out="${1:?give the output directory}"; shift
renderer=""
if [[ "${1:-}" == fp || "${1:-}" == gl ]]; then renderer="$1"; shift; fi
[[ -n "$renderer" ]] || { [[ "$(tools/game_renderer.sh)" == gl_compatibility ]] && renderer=gl || renderer=fp; }   # PERF.46: the game's own
source ./map.conf; map="$MUME_MAP"   # the store's current map (map.conf, S1)
only=""
rest=()
for a in "$@"; do
  case "$a" in
    --map=*) map="${a#--map=}" ;;
    --views=*) only=",${a#--views=}," ;;
    \#*) rest+=("$a") ;;
    *) echo "batch_captures.sh: $a is no console line (FEAT.355: '#doors open' ...)" >&2; exit 2 ;;
  esac
done
all=(
  "p1-bree:117089:orbit:0:0.8:21"
  "p1-bree150:117089:orbit:0:0.8:150"
  "p1-bree-eyes:117089:eyes:0"
  "p1-faded:117079:orbit:0:0.8:24"
  "p1-shared:117078:orbit:0:0.7:50"
  "p1-underground:554:orbit:0:0.7:60"
  "p1-miniature:2463:orbit:0:0.7:60"
  "p1-misty:8544:orbit:0:0.7:40"
  "p1-pony-eyes:117079:eyes:0"
)
poses=()
for pose in "${all[@]}"; do
  name="${pose%%:*}"
  if [[ -z "$only" || "$only" == *",$name,"* ]]; then poses+=("#view $pose"); fi
done
engine=()
[[ "$renderer" == gl ]] && engine=(--rendering-method gl_compatibility --rendering-driver opengl3)
run_record started --kind=screenshots
mkdir -p "$out"
abs="$(cd "$out" && pwd)"
{ printf '%s\n' "${rest[@]}" "${poses[@]}"; } | grep -v '^$' > "$abs/capture-script.txt"
GODOT_SLOT_TIMEOUT="${GODOT_SLOT_TIMEOUT:-1500}" tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY \
  tools/godot_slot.sh ./run.sh --display-driver x11 "${engine[@]}" --fixed-fps "${CAPTURE_FPS:-30}" --script tools/capture_console.gd -- \
  --map="$map" --out="$abs" --size=1280x800 --capture-script="$abs/capture-script.txt"
