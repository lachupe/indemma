#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh
if ! ready="$(tools/worktree_setup.sh --check 2>&1)"; then
  echo "warm_kinds: this checkout is not ready, the list would miss its figures and catalogues: $ready" >&2
  exit 3
fi
args=()
walk=0
for argument in "$@"; do
  case "$argument" in
    --walk) walk=1 ;;
    *) args+=("$argument") ;;
  esac
done
if (( walk )); then
  map="$(python3 tools/store_paths.py map)"
  work="$(mktemp -d "$SCRATCH/warm-walk.XXXXXX")"
  XDG_DATA_HOME="$work" tools/godot_slot.sh ./run.sh --headless --script tools/long_frames_probe.gd -- --map="$map" --live \
    --crowd=8 --warm-record --places=bree,fornost,havens,moria,rivendell,weathertop
  walked="$(find "$work" -name warm_walk.json -print -quit)"
  if [[ -z "$walked" ]]; then
    echo "warm_kinds: the walk left no file under $work" >&2
    exit 1
  fi
  args+=("--walk=$walked")
fi
exec tools/godot_slot.sh ./run.sh --headless --script tools/warm_kinds.gd -- "${args[@]}"
