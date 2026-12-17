#!/usr/bin/env bash
set -uo pipefail
usage="usage: tools/release/macapp/bake_shaders.sh <out.pck>   (GODOT_BIN: a macOS editor; the project imported)"
out="${1:?$usage}"
[[ -x "${GODOT_BIN:-}" ]] || { echo "bake_shaders.sh: GODOT_BIN names no editor" >&2; exit 2; }
work="$(mktemp -d "${SCRATCH:-/tmp}/macos-shaders.XXXXXX")"
trap 'rm -rf "$work"' EXIT
cp project.godot "$work/project.godot"
for method in forward_plus mobile; do
  rm -rf .godot/exported
  started=$SECONDS
  "$GODOT_BIN" --path . --rendering-driver metal --rendering-method "$method" \
    --export-pack "macOS shaders" "$work/$method.pck" > "$work/export-$method.log" 2>&1
  status=$?
  cp "$work/project.godot" project.godot
  echo "bake_shaders.sh: $method export exit $status in $(( SECONDS - started )) s"
  grep -m 3 -E "^(Metal|Vulkan) .* - (Forward|Mobile)" "$work/export-$method.log" || true
  grep -iE "shader.?bak|error" "$work/export-$method.log" | head -8
  [[ $status -eq 0 && -s "$work/$method.pck" ]] || { tail -40 "$work/export-$method.log"; exit 1; }
done
rm -rf .godot/exported
python3 tools/release/macapp/shader_pack.py "$out" "$work/forward_plus.pck" "$work/mobile.pck"
