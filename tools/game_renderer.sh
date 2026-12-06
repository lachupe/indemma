#!/usr/bin/env bash
# PERF.46: the renderer the game itself runs, read from its one owner, project.godot's rendering/renderer/rendering_method
# (the desktop value: the .mobile, .web and .launcher keys are other platforms'). Every measuring tool takes its default
# from here; none keeps a copy. Prints forward_plus, mobile or gl_compatibility.
#   tools/game_renderer.sh
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
method="$(sed -n 's/^renderer\/rendering_method="\(.*\)"$/\1/p' "$root/project.godot" | head -1)"
[[ -n "$method" ]] || { echo "game_renderer: no renderer/rendering_method in project.godot" >&2; exit 1; }
echo "$method"
