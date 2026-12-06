#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/machine.sh
usage="usage: tools/release/build.sh [--platform=linux|windows|macos] <out_dir> [--previous=<dir>] [--native=<dir>] [--test-exports=<dir>] [--launcher-app=<zip>]"
out="" previous="" native="" platform=linux exported="" launcher_app=""
for argument in "$@"; do
  case "$argument" in
    --platform=linux|--platform=windows|--platform=macos) platform="${argument#--platform=}" ;;
    --previous=*) previous="${argument#--previous=}" ;;
    --native=*) native="${argument#--native=}" ;;
    --test-exports=*) exported="$(cd "${argument#--test-exports=}" && pwd)" ;;
    --launcher-app=*) launcher_app="$(cd "$(dirname "${argument#--launcher-app=}")" && pwd)/$(basename "${argument#--launcher-app=}")" ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) out="$argument" ;;
  esac
done
[[ -n "$out" ]] || { echo "$usage" >&2; exit 2; }
signing_key="${RELEASE_SIGNING_KEY:-$(python3 tools/store_paths.py keep)/release-signing/manifest-key.pem}"
python3 tools/release/sign.py check-key --key "$signing_key" || exit 2
case "$platform" in
  windows) preset="Windows release" binary=indemma.exe launcher=launcher.exe libraries="*.dll" target=windows.x86_64 ;;
  macos) preset="Linux release" binary=indemma launcher=launcher libraries="lib*.dylib" target=macos.universal ;;
  *) preset="Linux release" binary=indemma.x86_64 launcher=launcher.x86_64 libraries="lib*.so" target=linux.x86_64 ;;
esac
if [[ -n "$exported" ]]; then
  [[ -s "$exported/full.pck" && -s "$exported/launcher.pck" ]] \
    || { echo "build.sh: $exported holds no full.pck and launcher.pck" >&2; exit 2; }
fi
if [[ -e "$out" && -n "$(ls -A "$out" 2>/dev/null)" ]]; then
  echo "build.sh: $out is not empty; name a new folder" >&2; exit 2
fi
mkdir -p "$out"
out="$(cd "$out" && pwd)"
case "$out/" in "$PWD"/*) echo "build.sh: $out is inside the project" >&2; rmdir "$out"; exit 2 ;; esac
[[ -z "$(git status --porcelain --untracked-files=no)" ]] \
  || echo "build.sh: note: uncommitted changes go into the build" >&2
map="$(python3 tools/store_paths.py map)"
[[ -f "$map/map.txt" ]] || { echo "build.sh: no map at $map" >&2; exit 1; }
full="$(mktemp -d "${SCRATCH:-/tmp}/release-export.XXXXXX")"
trap 'rm -rf "$full"' EXIT
if [[ "$platform" == macos && -z "$launcher_app" ]]; then
  launcher_app="$full/indemma-launcher-macos.zip"
  python3 tools/release/macapp/launcher_app.py fetch "$launcher_app" || exit 1
fi
if [[ -z "$native" ]]; then
  native="$full/native"
  tools/release/native.sh --platform="$platform" "$native"
fi
templates="$(python3 tools/release/macapp/launcher_app.py templates)"
export_kind=--export-release export_to="$full/$binary"
[[ "$platform" != linux ]] && export_kind=--export-pack export_to="$full/indemma.pck"
if [[ -n "$exported" ]]; then
  cp "$exported/full.pck" "$full/indemma.pck"
  cp "$exported/launcher.pck" "$out/launcher.pck"
  [[ "$platform" == linux ]] && cp "$templates/linux_release.x86_64" "$full/$binary"
else
  echo "build.sh: exporting the whole project (minutes)" >&2
  rm -rf .godot/exported
  cp project.godot "$full/project.godot"
  export_status=0
  env -u DISPLAY -u WAYLAND_DISPLAY nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" \
    xvfb-run -a -s "-screen 0 1280x720x24" tools/godot_slot.sh ./run.sh --display-driver x11 \
    --rendering-driver vulkan --rendering-method forward_plus \
    "$export_kind" "$preset" "$export_to" > "$out/export.log" 2>&1 || export_status=$?
  cp "$full/project.godot" project.godot
  (( export_status == 0 )) || { echo "build.sh: the export failed; see $out/export.log" >&2; exit 1; }
fi
case "$platform" in
  windows)
    [[ -f "$templates/windows_release_x86_64.exe" ]] || { echo "build.sh: no Godot Windows template in $templates" >&2; exit 1; }
    cp "$templates/windows_release_x86_64.exe" "$full/$binary"
    for dll in "$native"/*.dll; do cp "$dll" "$full/"; done ;;
  macos)
    python3 tools/release/macapp/launcher_app.py engine "$full/$binary" || exit 1
    for dylib in "$native"/lib*.dylib; do cp "$dylib" "$full/"; done ;;
esac
[[ -s "$full/$binary" && -s "$full/indemma.pck" ]] || { echo "build.sh: no build came out; see $out/export.log" >&2; exit 1; }
if [[ -z "$exported" ]]; then
  echo "build.sh: exporting the launcher" >&2
  nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" tools/godot_slot.sh ./run.sh --headless \
    --export-pack "Launcher" "$out/launcher.pck" > "$out/export-launcher.log" 2>&1 \
    || { echo "build.sh: the launcher's export failed; see $out/export-launcher.log" >&2; exit 1; }
fi
[[ -s "$out/launcher.pck" ]] || { echo "build.sh: no launcher.pck came out; see $out/export-launcher.log" >&2; exit 1; }
cp -a "$full/$binary" "$full/$launcher"
engine=("$binary")
for file in "$full"/*; do
  name="$(basename "$file")"
  [[ "$name" == indemma.pck || "$name" == indemma-launcher-macos.zip || -d "$file" ]] && continue
  # shellcheck disable=SC2053
  if [[ "$name" == $libraries ]]; then
    [[ -f "$native/$name" ]] || { echo "build.sh: $native has no $name" >&2; exit 1; }
    cp "$native/$name" "$out/"
  else
    cp -a "$file" "$out/"
  fi
  [[ "$name" == "$binary" ]] || engine+=("$name")
done
cat > "$out/override.cfg" <<CFG
[application]

config/use_custom_user_dir=true
config/custom_user_dir_name="indemma"

[indemma]

link/default="embedded"

[autoload]

ReleasePacks="*res://src/runtime/core/pack_loader.gd"
CFG
engine+=(override.cfg)
python3 tools/release/credits.py "$out/CREDITS.md"
cp LICENSE "$out/LICENSE.txt"
engine+=(CREDITS.md LICENSE.txt)
engine_args=()
for name in "${engine[@]}"; do engine_args+=(--engine "$name"); done
python3 tools/release/packer.py --pck "$full/indemma.pck" --out "$out" --platform "$target" --map "$map" \
  "${engine_args[@]}" --launcher launcher.pck ${previous:+--previous "$previous/packs/manifest.json"} ${exported:+--whole}
nice -n "$NICE" python3 tools/release/compress.py "$out" ${previous:+--previous "$previous"}
python3 tools/release/sign.py sign "$out/packs/manifest.json" --key "$signing_key" >&2
release="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["release"])' "$out/packs/manifest.json")"
if [[ "$platform" == linux ]]; then
cat > "$out/play.sh" <<'PLAY'
#!/usr/bin/env bash
# Starts this Indemma release. The game may ask to start once more (exit 75) after choosing a renderer.
# Extra Godot options go first, e.g. ./play.sh --rendering-method forward_plus; game options after --.
cd "$(dirname "$0")"
# No core dump: a crash closes the window at once; the backtrace stays in the log. INDEMMA_CORE_DUMPS=1 keeps the system's.
[[ ${INDEMMA_CORE_DUMPS:-0} == 1 ]] || ulimit -c 0
export INDEMMA_RELAUNCH_CODE=75
for argument in "$@"; do
  case "$argument" in --rendering-method|--rendering-method=*) export INDEMMA_RENDERER_PINNED=1 ;; esac
done
code=0
./indemma.x86_64 "$@" || code=$?
(( code == 75 )) || exit "$code"
echo "play.sh: starting again with the renderer the game chose" >&2
INDEMMA_RESTARTED=1 exec ./indemma.x86_64 "$@"
PLAY
chmod +x "$out/play.sh"
fi
python3 tools/release/macapp/launcher_app.py cfg "$out/launcher.cfg"
[[ "$platform" == macos ]] && cp "$launcher_app" "$out/indemma-launcher-macos.zip"
if [[ "$platform" == linux ]]; then
cat > "$out/launcher.sh" <<'LAUNCH'
#!/usr/bin/env bash
# Starts the Indemma launcher: it installs or updates the release, then starts the game.
cd "$(dirname "$0")"
exec ./launcher.x86_64 --rendering-method gl_compatibility "$@"
LAUNCH
chmod +x "$out/launcher.sh"
fi
awk 'NR==1 && $0=="---" {skip=1; next} skip && $0=="---" {skip=0; next} !skip' docs/map-model.md > "$out/MAP-MODEL.md"
python3 - "$out" "${exported:+test}" <<'CHECK' || exit 1
import json, os, sys
sys.path.insert(0, "tools/release")
import packer
out = sys.argv[1]
manifest = json.load(open(os.path.join(out, "packs/manifest.json")))
engine = [f for p in manifest["packs"] if packer.is_engine(p["name"]) for f in p.get("files", [])]
loose = packer.loose_files(out, engine, ("play.sh", "MAP-MODEL.md", "export.log", "launcher.pck",
                                        "launcher.cfg", "launcher.sh", "export-launcher.log", "chunks",
                                        "indemma-launcher-macos.zip"))
loose += ["packs/" + f for f in os.listdir(os.path.join(out, "packs"))
          if f not in ("manifest.json", "manifest.json.sig") and not f.endswith(".pck")]
named = {c["file"] for p in manifest["packs"] for item in (p.get("parts") or [p]) for c in item.get("chunks", [])}
loose += ["chunks/" + f for f in os.listdir(os.path.join(out, "chunks")) if f not in named]
if loose:
    sys.exit("build.sh: loose files in the release: " + ", ".join(loose))
_, code_files = packer.read_pck(os.path.join(out, packer.CODE_FILE))
if sys.argv[2] != "test" and not any(f.path.startswith(packer.BAKED_SHADERS) for f in code_files):
    sys.exit("build.sh: the code pack holds no baked Forward+ shaders (" + packer.BAKED_SHADERS + ")")
CHECK
echo "build.sh: done: $out (release $release)" >&2
