#!/usr/bin/env bash
# Renders a split Meshy kit put back together, with and without item numbers, into SPLIT_DIR/kit_*.png.
#
#   tools/meshy_kit/preview.sh SPLIT_DIR [headless_gpu_run.sh options]
#
# It draws frames (off-screen, through tools/headless_gpu_run.sh: nothing reaches the user's screen), so ask the user
# before every run (AGENTS.md "Verify"). The scene is its own tiny project (tools/meshy_kit/preview/, which a .gdignore hides
# from the game), so the game's autoloads stay out of it. The GPU and display: headless_gpu_run.sh --gpu=auto; a
# --display=... given here wins.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
split="$(cd "$1" && pwd)"; shift
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$root/tools/meshy_kit/preview/project.godot.in" "$work/project.godot"
cp "$root/tools/meshy_kit/preview/kitshot.gd" "$work/"
mkdir -p "$work/out" "$work/data" "$work/cache"
KITSHOT_DIR="$split" KITSHOT_OUT="$split" "$root/tools/godot_slot.sh" "$root/tools/headless_gpu_run.sh" --out="$work/out" --method=forward_plus \
  --project="$work" --data="$work/data" --cache="$work/cache" --size=1920x1080 --timeout=300 --done="CHECK done" --gpu=auto "$@" \
  -- --script res://kitshot.gd >/dev/null 2>&1 || true
grep -E "^saved|^FAIL" "$work/out/godot.log" || { echo "no pictures: see the log"; tail -20 "$work/out/godot.log"; exit 1; }
