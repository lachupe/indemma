#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/machine.sh
usage="usage: tools/release/build.sh <out_dir> [--platforms=linux,windows,macos] [--previous=<dir>] [--release=NAME] [--native=<dir>] [--test-exports=<dir>] [--launcher-app=<zip>]"
out="" previous="" native="" platforms="linux,windows,macos" exported="" launcher_app="" release_name=""
for argument in "$@"; do
  case "$argument" in
    --platforms=*) platforms="${argument#--platforms=}" ;;
    --previous=*) previous="${argument#--previous=}" ;;
    --release=*) release_name="${argument#--release=}" ;;
    --native=*) native="${argument#--native=}" ;;
    --test-exports=*) exported="$(cd "${argument#--test-exports=}" && pwd)" ;;
    --launcher-app=*) launcher_app="$(cd "$(dirname "${argument#--launcher-app=}")" && pwd)/$(basename "${argument#--launcher-app=}")" ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) out="$argument" ;;
  esac
done
[[ -n "$out" ]] || { echo "$usage" >&2; exit 2; }
IFS=, read -r -a wanted <<< "$platforms"
for platform in "${wanted[@]}"; do
  case "$platform" in linux|windows|macos) ;; *) echo "build.sh: no platform $platform; $usage" >&2; exit 2 ;; esac
done
[[ -z "$native" || ${#wanted[@]} -eq 1 ]] || { echo "build.sh: --native names one platform's libraries" >&2; exit 2; }
[[ -z "$launcher_app" || " ${wanted[*]} " == *" macos "* ]] || { echo "build.sh: --launcher-app without macos" >&2; exit 2; }
signing_key="${RELEASE_SIGNING_KEY:-$(python3 tools/store_paths.py keep)/release-signing/manifest-key.pem}"
python3 tools/release/sign.py check-key --key "$signing_key" || exit 2
if [[ -n "$exported" ]]; then
  [[ -s "$exported/full.pck" && -s "$exported/launcher.pck" ]] \
    || { echo "build.sh: $exported holds no full.pck and launcher.pck" >&2; exit 2; }
fi
display_started() {
  (( $1 != 69 )) || { echo "build.sh: the display could not start, nothing was exported; see $2" >&2; exit 69; }
}
notes_file="" full="" export_pid="" restore=0 launching=0 interrupted=0
restore_project() {
  (( restore )) || return 0
  if ! cp -p "$full/project.godot" project.godot; then
    echo "build.sh: could not restore project.godot, original kept in $full" >&2
    exit 1
  fi
  restore=0
}
cleanup() {
  trap '' HUP INT TERM
  if [[ -n "$export_pid" ]]; then
    kill -TERM "$export_pid" 2>/dev/null || true
    wait "$export_pid" 2>/dev/null || true
  fi
  restore_project
  rm -rf "$full" "$notes_file"
}
interrupt() {
  (( launching )) || exit "$1"
  interrupted=$1
}
run_export() {
  restore=1
  export_status=0
  launching=1
  "$@" &
  export_pid=$!
  launching=0
  (( ! interrupted )) || exit "$interrupted"
  wait "$export_pid" || export_status=$?
  export_pid=""
  restore_project
}
trap cleanup EXIT
trap 'interrupt 129' HUP
trap 'interrupt 130' INT
trap 'interrupt 143' TERM
if [[ -n "$release_name" ]]; then
  notes_file="$(mktemp "${SCRATCH:-/tmp}/release-notes.XXXXXX")"
  python3 tools/release/notes.py bake "$release_name" "$notes_file" || { rm -f "$notes_file"; exit 2; }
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
templates="$(python3 tools/release/macapp/launcher_app.py templates)"
baked_args=()
if [[ -n "$exported" ]]; then
  cp "$exported/full.pck" "$full/indemma.pck"
  cp "$exported/launcher.pck" "$out/launcher.pck"
  [[ -s "$exported/mobile.pck" ]] && baked_args=(--baked "$exported/mobile.pck")
else
  echo "build.sh: exporting the whole project once for every platform (minutes)" >&2
  rm -rf .godot/exported
  cp -p project.godot "$full/project.godot"
  run_export env -u DISPLAY -u WAYLAND_DISPLAY nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" \
    tools/xvfb.sh -s "-screen 0 1280x720x24" tools/godot_slot.sh ./run.sh --display-driver x11 \
    --rendering-driver vulkan --rendering-method forward_plus \
    --export-pack "Linux release" "$full/indemma.pck" > "$out/export.log" 2>&1
  display_started "$export_status" "$out/export.log"
  (( export_status == 0 )) || { echo "build.sh: the export failed; see $out/export.log" >&2; exit 1; }
  echo "build.sh: exporting again on Mobile for its baked shaders (minutes)" >&2
  rm -rf .godot/exported
  run_export env -u DISPLAY -u WAYLAND_DISPLAY nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" \
    tools/xvfb.sh -s "-screen 0 1280x720x24" tools/godot_slot.sh ./run.sh --display-driver x11 \
    --rendering-driver vulkan --rendering-method mobile \
    --export-pack "Linux release" "$full/mobile.pck" > "$out/export-mobile.log" 2>&1
  rm -rf .godot/exported
  display_started "$export_status" "$out/export-mobile.log"
  (( export_status == 0 )) && [[ -s "$full/mobile.pck" ]] \
    || { echo "build.sh: the Mobile export failed; see $out/export-mobile.log" >&2; exit 1; }
  baked_args=(--baked "$full/mobile.pck" --export-log "$out/export.log" --export-log "$out/export-mobile.log")
  echo "build.sh: exporting the launcher" >&2
  run_export nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" tools/godot_slot.sh ./run.sh --headless \
    --export-pack "Launcher" "$out/launcher.pck" > "$out/export-launcher.log" 2>&1
  (( export_status == 0 )) || { echo "build.sh: the launcher's export failed; see $out/export-launcher.log" >&2; exit 1; }
fi
[[ -s "$full/indemma.pck" ]] || { echo "build.sh: no game pack came out; see $out/export.log" >&2; exit 1; }
[[ -s "$out/launcher.pck" ]] || { echo "build.sh: no launcher.pck came out; see $out/export-launcher.log" >&2; exit 1; }
cat > "$out/override.cfg" <<CFG
[application]

config/use_custom_user_dir=true
config/custom_user_dir_name="indemma"

[indemma]

link/default="embedded"

[autoload]

ReleasePacks="*res://src/runtime/core/pack_loader.gd"
CFG
python3 tools/release/credits.py "$out/CREDITS.md"
cp LICENSE "$out/LICENSE.txt"
python3 tools/release/macapp/launcher_app.py cfg "$out/launcher.cfg"
engine_args=()
for platform in "${wanted[@]}"; do
  case "$platform" in
    windows) binary=indemma.exe launcher=launcher.exe libraries="*.dll" target=windows.x86_64 template=windows_release_x86_64.exe ;;
    macos) binary=indemma launcher=launcher libraries="lib*.dylib" target=macos.universal template="" ;;
    linux) binary=indemma.x86_64 launcher=launcher.x86_64 libraries="lib*.so" target=linux.x86_64 template=linux_release.x86_64 ;;
  esac
  libs="$native"
  if [[ -z "$libs" ]]; then
    libs="$full/native-$platform"
    tools/release/native.sh --platform="$platform" "$libs"
  fi
  if [[ "$platform" == macos ]]; then
    python3 tools/release/macapp/launcher_app.py engine "$out/$binary" || exit 1
    if [[ -n "$launcher_app" ]]; then cp "$launcher_app" "$out/indemma-launcher-macos.zip"
    else python3 tools/release/macapp/launcher_app.py fetch "$out/indemma-launcher-macos.zip" || exit 1; fi
  else
    [[ -f "$templates/$template" ]] || { echo "build.sh: no Godot template $template in $templates" >&2; exit 1; }
    cp "$templates/$template" "$out/$binary"
    chmod +x "$out/$binary"
  fi
  [[ -s "$out/$binary" ]] || { echo "build.sh: no $platform executable came out" >&2; exit 1; }
  cp -a "$out/$binary" "$out/$launcher"
  engine_args+=(--engine "$target=$binary" --engine "$target=$launcher")
  found=0
  for library in "$libs"/$libraries; do
    [[ -f "$library" ]] || continue
    cp "$library" "$out/"
    engine_args+=(--engine "$target=$(basename "$library")")
    found=1
  done
  (( found )) || { echo "build.sh: $libs holds no $platform libraries ($libraries)" >&2; exit 1; }
  for name in override.cfg CREDITS.md LICENSE.txt; do engine_args+=(--engine "$target=$name"); done
done
python3 tools/release/packer.py --pck "$full/indemma.pck" "${baked_args[@]}" --out "$out" --map "$map" "${engine_args[@]}" \
  --launcher launcher.pck ${previous:+--previous "$previous/packs/manifest.json"} ${release_name:+--release "$release_name"} ${notes_file:+--notes "$notes_file"} \
  ${exported:+--whole}
nice -n "$NICE" python3 tools/release/compress.py "$out" ${previous:+--previous "$previous"}
python3 tools/release/sign.py sign "$out/packs/manifest.json" --key "$signing_key" >&2
release="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["release"])' "$out/packs/manifest.json")"
if [[ " ${wanted[*]} " == *" linux "* ]]; then
cat > "$out/play.sh" <<'PLAY'
#!/usr/bin/env bash
# Starts this Indemma release. The game may ask to start again: once after choosing a renderer (exit 75), and after
# waiting for the last game to finish saving (exit 76).
# Extra Godot options go first, e.g. ./play.sh --rendering-method forward_plus; game options after --.
cd "$(dirname "$0")"
# No core dump: a crash closes the window at once; the backtrace stays in the log. INDEMMA_CORE_DUMPS=1 keeps the system's.
[[ ${INDEMMA_CORE_DUMPS:-0} == 1 ]] || ulimit -c 0
export INDEMMA_RELAUNCH_CODE=75
export INDEMMA_AFTER_SAVE_CODE=76
for argument in "$@"; do
  case "$argument" in --rendering-method|--rendering-method=*) export INDEMMA_RENDERER_PINNED=1 ;; esac
done
saves=0
waited=0
switched=0
while :; do
  began=$SECONDS
  code=0
  INDEMMA_AFTER_SAVES=$saves INDEMMA_SAVE_WAITED_S=$waited ./indemma.x86_64 "$@" || code=$?
  waited=$(( waited + SECONDS - began ))
  if (( code == 76 && saves < 2 )); then
    saves=$(( saves + 1 ))
    echo "play.sh: the last game has finished saving; starting again" >&2
  elif (( code == 75 && switched == 0 )); then
    switched=1
    export INDEMMA_RESTARTED=1
    echo "play.sh: starting again with the renderer the game chose" >&2
  else
    exit "$code"
  fi
done
PLAY
chmod +x "$out/play.sh"
cat > "$out/launcher.sh" <<'LAUNCH'
#!/usr/bin/env bash
# Starts the Indemma launcher: it installs or updates the release, then starts the game.
cd "$(dirname "$0")"
exec ./launcher.x86_64 --rendering-method gl_compatibility "$@"
LAUNCH
chmod +x "$out/launcher.sh"
fi
awk 'NR==1 && $0=="---" {skip=1; next} skip && $0=="---" {skip=0; next} !skip' docs/map-model.md > "$out/MAP-MODEL.md"
python3 - "$out" <<'CHECK' || exit 1
import json, os, sys
sys.path.insert(0, "tools/release")
import packer
out = sys.argv[1]
manifest = json.load(open(os.path.join(out, "packs/manifest.json")))
engine = [f for p in manifest["packs"] if packer.is_engine(p["name"]) for f in p.get("files", [])]
loose = packer.loose_files(out, engine, ("play.sh", "MAP-MODEL.md", "export.log", "launcher.pck",
                                        "launcher.cfg", "launcher.sh", "export-launcher.log", "export-mobile.log", "chunks",
                                        "indemma-launcher-macos.zip"))
loose += ["packs/" + f for f in os.listdir(os.path.join(out, "packs"))
          if f not in ("manifest.json", "manifest.json.sig") and not f.endswith(".pck")]
named = {c["file"] for p in manifest["packs"] for item in (p.get("parts") or [p]) for c in item.get("chunks", [])}
loose += ["chunks/" + f for f in os.listdir(os.path.join(out, "chunks")) if f not in named]
if loose:
    sys.exit("build.sh: loose files in the release: " + ", ".join(loose))
CHECK
echo "build.sh: done: $out (release $release)" >&2
