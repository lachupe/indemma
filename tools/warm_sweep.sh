#!/usr/bin/env bash
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$here"
shard="" only="" out="${OUT:-$here/out/warm_sweep}"
for word in "$@"; do
	case "$word" in
		--shard=*) shard="${word#--shard=}" ;;
		--only=*) only="${word#--only=}" ;;
		--out=*) out="${word#--out=}" ;;
		*) echo "usage: tools/warm_sweep.sh [--shard=I/N] [--only=ROOM,ROOM] [--out=DIR]" >&2; exit 2 ;;
	esac
done
mkdir -p "$out"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export XDG_DATA_HOME="$work"
map="$(python3 tools/store_paths.py map)"
tools/godot_slot.sh ./run.sh --headless --script tools/layout_reference_dump.gd -- --map="$map" --shipped --out="$out/drawn_layout.json" || exit 3
args=(--layout="$out/drawn_layout.json" --out="$out/stops.json")
[[ -n "$shard" ]] && args+=(--shard="$shard")
[[ -n "$only" ]] && args+=(--only="$only")
python3 tools/warm_sweep_stops.py "${args[@]}" || exit 3
tools/godot_slot.sh ./run.sh --headless --script tools/warm_sweep.gd -- --map="$map" --stops="$out/stops.json" --out="$out/sweep.json" --label="sweep${shard:+-${shard//\//of}}" 2>&1 | tee "$out/sweep.log"
exit "${PIPESTATUS[0]}"
