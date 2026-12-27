#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/../.."
out="$1"
tests/run_all.sh --out="$out/tests" cutaway_back_faces_smoke cutaway_back_faces_smoke@forward_plus cutaway_back_faces_smoke@gl_compatibility \
  plain_roof_smoke roof_dome_smoke elven_roof_smoke variance_smoke structure_dial_smoke named_house_lid_smoke rock_held_cut_smoke@forward_plus \
  stairs_smoke shader_compile_smoke shader_compile_smoke@gl_compatibility
views=()
for room in 2227 105510 14409 113746 37771 5611 5612 37295 20812 13360; do
  for yaw in 0 180; do views+=("#view r$room-y$yaw:$room:orbit:$yaw:0.75:24"); done
done
files="src/runtime/rooms/map_roof.gd src/runtime/world/shaders/palette_both.gdshader"
tools/batch_captures.sh "$out/after" fp --views=none '#hour 13' "${views[@]}"
tools/batch_captures.sh "$out/after-gl" gl --views=none '#hour 13' "${views[@]:0:8}"
for f in $files; do cp "tools/probe/before/$(basename "$f").txt" "$f"; done
tools/batch_captures.sh "$out/before" fp --views=none '#hour 13' "${views[@]}"
git checkout -q -- $files
