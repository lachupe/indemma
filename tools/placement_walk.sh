#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
usage() {
  cat >&2 <<'TEXT'
tools/placement_walk.sh MODE --placement=FILE --out=DIR [--paths=FILE ...] [--verdicts=FILE] [--expect=SHA] [WALK ...]

Walks a private room placement in the real client, offline. Nothing is baked and today's world is not changed.
MODE  prepare   check the inputs and write DIR/stage.json, no Godot
      headless  prepare, then walk --walk without drawing
      shots     prepare, then walk --walk off-screen with the normal camera, pictures in DIR
      play      prepare, then open the client on this screen (ask its user first)
WALK  --start=ROOM  --walk=east,down,...  --return  --secrets=off|found|unfound  --view=high|third  --pace=METRES_A_SECOND
      in --walk, @ROOM jumps to a room as #goto does; --return walks each stretch back to where it began
TEXT
  exit 2
}
mode="${1:-}"; shift || true
[[ "$mode" =~ ^(prepare|headless|shots|play)$ ]] || usage
source ./map.conf
map="$MUME_MAP" out="" start="" walk="" inputs=() asked=()
for argument in "$@"; do
  case "$argument" in
    --placement=*|--verdicts=*) inputs+=("${argument%%=*}=$(realpath -- "${argument#*=}")") ;;
    --paths=*) inputs+=(--paths "$(realpath -- "${argument#*=}")") ;;
    --expect=*) inputs+=("$argument") ;;
    --map=*) map="$(realpath -- "${argument#*=}")" ;;
    --out=*) out="$(realpath -m -- "${argument#*=}")" ;;
    --start=*) start="${argument#*=}"; asked+=("$argument") ;;
    --walk=*) walk="${argument#*=}"; asked+=("$argument") ;;
    --return|--secrets=*|--view=*|--pace=*) asked+=("$argument") ;;
    *) usage ;;
  esac
done
[[ -n "$out" && ${#inputs[@]} -gt 0 ]] || usage
[[ "$mode" == prepare || -n "$start" ]] || { echo "placement_walk: $mode needs --start=ROOM" >&2; exit 2; }
[[ "$mode" =~ ^(prepare|play)$ || -n "$walk" ]] || { echo "placement_walk: $mode needs --walk" >&2; exit 2; }
mkdir -p "$out"
python3 -B tools/placement_walk/prepare.py "${inputs[@]}" --map "$map" --out "$out/stage.json"
[[ "$mode" != prepare ]] || exit 0
run=(--script res://tools/placement_walk/run.gd -- "--map=$map" "--stage=$out/stage.json" "--out=$out" "${asked[@]}")
export XDG_DATA_HOME="$out/user"
mkdir -p "$XDG_DATA_HOME"
case "$mode" in
  headless) exec tools/godot_slot.sh ./run.sh --headless "${run[@]}" ;;
  play) exec tools/godot_slot.sh ./run.sh "${run[@]}" ;;
  shots)
    source tools/machine.sh; machine_resolve VERIFY_TIMEOUT
    exec tools/godot_slot.sh tools/headless_gpu_run.sh --out="$out/run" --data="$out/user" --method=forward_plus --gpu=auto \
      --size=1280x800 --timeout="${machine_value:-600}" --done='^Placement walk: done' -- --fixed-fps 30 "${run[@]}" ;;
esac
