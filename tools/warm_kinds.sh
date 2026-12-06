#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
walk=0
args=()
for argument in "$@"; do
  case "$argument" in
    --walk) walk=1 ;;
    --rooms) args+=(--rooms "--map=$(python3 tools/store_paths.py map)") ;;
    *) args+=("$argument") ;;
  esac
done
if (( walk )); then
  map="$(python3 tools/store_paths.py map)"
  work="$(mktemp -d "$SCRATCH/warm-walk.XXXXXX")"
  XDG_DATA_HOME="$work" tools/godot_slot.sh ./run.sh --headless --script tools/long_frames_probe.gd -- --map="$map" --live \
    --crowd=8 --warm-record --places=bree,fornost,havens,moria,rivendell
  args+=("--walk=$work/godot/app_userdata/Indemma/warm_walk.json")
fi
exec tools/godot_slot.sh ./run.sh --headless --script tools/warm_kinds.gd -- "${args[@]}"
