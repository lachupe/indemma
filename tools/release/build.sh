#!/usr/bin/env bash
# Builds a Linux or Windows release of Indemma as packs (FEAT.418, ADRs 0177-0179): one export of the whole project,
# split by tools/release/packer.py into the packs tools/release/packs.json names, with their manifest.
#
#   tools/release/build.sh [--platform=linux|windows] <out_dir> [--previous=<an older release's folder>] [--native=<folder>]
#
# <out_dir> (new or empty, outside the project) then holds
#   indemma.x86_64 / indemma.exe, indemma.pck   the engine (Godot's export template) and the code pack Godot loads at start
#   lib*.so / *.dll                   the native libraries the .gdextension files name (engine pack)
#   packs/manifest.json, packs/*.pck  every other pack and the manifest, its engine entry "engine-<platform>"
#   packs/manifest.json.sig           the manifest's detached signature (tools/release/sign.py, FEAT.424 slice 3): the
#                                     launcher refuses an unsigned manifest. The private key is read from keep/
#                                     (release-signing/manifest-key.pem, or RELEASE_SIGNING_KEY) and checked before the
#                                     export: a key inside a repository is refused
#   chunks/<file>.<sha12>.zst.<n>    every file above as standalone zstd chunks (tools/release/compress.py): what the
#                                     launcher downloads; the manifest names them
#   override.cfg                      PackLoader as the first autoload, its own user folder (an engine file)
#   CREDITS.md, LICENSE.txt           the credits, licence notice and source offer, and the GPL (engine files)
#   play.sh (Linux)                   starts it (one restart when the game picks a renderer); on Windows indemma.exe
#                                     itself starts again through the engine's own restart (RendererChoice.restart())
#   launcher.pck                      the launcher (FEAT.424; export preset Launcher, its own export), an entry of the
#   launcher.x86_64 / launcher.exe    manifest like a pack, run by a copy of the executable named after it (an engine
#                                     file): Godot loads the pck named as its executable, and release templates refuse
#                                     --main-pack. It runs on the Compatibility renderer (a feature override);
#                                     launcher.sh (Linux) starts it so
#   launcher.cfg                      where the launcher fetches releases from: the base release on the game
#                                     repository's own GitHub Releases (RELEASE_REPOSITORY) and the delta on R2
#                                     (RELEASE_DELTA_URL), below; names to be decided (FEAT.441)
#   MAP-MODEL.md                      how the 3D world draws an MMapper map
# The native libraries are the release builder's (tools/release/native.sh: Linux glibc 2.35, Windows MinGW, Qt Core
# inside), never the checkout's native/bin: --native names a folder native.sh already filled for the same platform,
# else it runs into a scratch folder. The code and data packs are the same for both platforms.
# With --previous a pack whose content did not change keeps its version and the previous build's bytes (packer.py:
# Godot's random node ids left out, FIX.802), so an update fetches only the changed ones. Two builds of one commit
# give the same bytes; tools/release/same_build.py A B checks it.
# Both platforms' manifests become the base release's one manifest with tools/release/merge.py (then sign.py sign).
# The export runs in a Godot slot, at NICE, under INDEMMA_TIMEOUT seconds (2400 unless set); the map is the store's
# current one (tools/store_paths.py map) and ships inside the world pack. Nothing in the checkout is written.
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/machine.sh
# Where a release's launcher fetches from (FEAT.424, ADR 0199): the base release on the game repository's own GitHub
# Releases, the delta on R2 served by the releases Worker (services/releases-worker): both from data/services.json, the
# one place the project's addresses are written (facts row service.addresses).
RELEASE_REPOSITORY="${RELEASE_REPOSITORY:-$(python3 tools/service_addresses.py releases_repository)}"
RELEASE_DELTA_URL="${RELEASE_DELTA_URL:-$(python3 tools/service_addresses.py releases)/delta}"
usage="usage: tools/release/build.sh [--platform=linux|windows] <out_dir> [--previous=<dir>] [--native=<dir>]"
out="" previous="" native="" platform=linux
for argument in "$@"; do
  case "$argument" in
    --platform=linux|--platform=windows) platform="${argument#--platform=}" ;;
    --previous=*) previous="${argument#--previous=}" ;;
    --native=*) native="${argument#--native=}" ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) out="$argument" ;;
  esac
done
[[ -n "$out" ]] || { echo "$usage" >&2; exit 2; }
# The manifest's signing key, checked before anything else: it must be there and outside every repository.
signing_key="${RELEASE_SIGNING_KEY:-$(python3 tools/store_paths.py keep)/release-signing/manifest-key.pem}"
python3 tools/release/sign.py check-key --key "$signing_key" || exit 2
if [[ "$platform" == windows ]]; then
  preset="Windows release" binary=indemma.exe launcher=launcher.exe libraries="*.dll" target=windows.x86_64
else
  preset="Linux release" binary=indemma.x86_64 launcher=launcher.x86_64 libraries="lib*.so" target=linux.x86_64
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
if [[ -z "$native" ]]; then
  native="$full/native"
  tools/release/native.sh --platform="$platform" "$native"
fi
echo "build.sh: exporting the whole project (minutes)" >&2
# Windows: the pack alone. A whole export copies the .gdextension files' DLLs from native/bin, which a checkout does
# not have and a build may not write (ADR 0183); the executable is Godot's own template, as the whole export would
# copy it (no icon or version resources: application/modify_resources is off), and the DLLs are native.sh's.
export_kind=--export-release export_to="$full/$binary"
[[ "$platform" == windows ]] && export_kind=--export-pack export_to="$full/indemma.pck"
rm -rf .godot/exported
cp project.godot "$full/project.godot"
exported=0
env -u DISPLAY -u WAYLAND_DISPLAY nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" \
  xvfb-run -a -s "-screen 0 1280x720x24" tools/godot_slot.sh ./run.sh --display-driver x11 \
  --rendering-driver vulkan --rendering-method forward_plus \
  "$export_kind" "$preset" "$export_to" > "$out/export.log" 2>&1 || exported=$?
cp "$full/project.godot" project.godot
(( exported == 0 )) || { echo "build.sh: the export failed; see $out/export.log" >&2; exit 1; }
if [[ "$platform" == windows ]]; then
  template="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable/windows_release_x86_64.exe"
  [[ -f "$template" ]] || { echo "build.sh: no Godot 4.7.2 Windows template at $template" >&2; exit 1; }
  cp "$template" "$full/$binary"
  for dll in "$native"/*.dll; do cp "$dll" "$full/"; done
fi
[[ -s "$full/$binary" && -s "$full/indemma.pck" ]] || { echo "build.sh: no build came out; see $out/export.log" >&2; exit 1; }
# The launcher: its own small export (the launcher's scripts, the core it names, the UI theme), the same for every
# platform; its custom feature "launcher" picks its main scene and keeps PackLoader from loading packs in it.
echo "build.sh: exporting the launcher" >&2
nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-2400}" tools/godot_slot.sh ./run.sh --headless \
  --export-pack "Launcher" "$out/launcher.pck" > "$out/export-launcher.log" 2>&1 \
  || { echo "build.sh: the launcher's export failed; see $out/export-launcher.log" >&2; exit 1; }
[[ -s "$out/launcher.pck" ]] || { echo "build.sh: no launcher.pck came out; see $out/export-launcher.log" >&2; exit 1; }
cp -a "$full/$binary" "$full/$launcher"  # the launcher's executable: the engine's, named after launcher.pck
engine=("$binary")
for file in "$full"/*; do
  name="$(basename "$file")"
  [[ "$name" == indemma.pck || -d "$file" ]] && continue  # the native scratch folder native.sh filled is no engine file
  # shellcheck disable=SC2053 # $libraries is a pattern
  if [[ "$name" == $libraries ]]; then
    [[ -f "$native/$name" ]] || { echo "build.sh: $native has no $name" >&2; exit 1; }
    cp "$native/$name" "$out/"
  else
    cp -a "$file" "$out/"
  fi
  [[ "$name" == "$binary" ]] || engine+=("$name")
done
# PackLoader, as the autoload ReleasePacks (an autoload may not share its class name), is the only autoload, so it
# runs before anything reads a pack's file; it names the release (config/version) from the installed manifest. A
# release keeps its settings, logs and updates in its own user folder (user://, "indemma"), apart from a checkout's,
# and starts on the embedded MMapper core unless the player picks the WebSocket (ADR 0178). The file is the same from
# release to release, an engine file (the launcher installs it with the executable, FEAT.424).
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
# The credits and licence notice (FEAT.418: the CC-BY credits and the GPL source offer) and the GPL's text, engine
# files so that every install has them beside the executable (tools/release/credits.py, from NOTICE.md and
# data/asset-provenance.json).
python3 tools/release/credits.py "$out/CREDITS.md"
cp LICENSE "$out/LICENSE.txt"
engine+=(CREDITS.md LICENSE.txt)
engine_args=()
for name in "${engine[@]}"; do engine_args+=(--engine "$name"); done
python3 tools/release/packer.py --pck "$full/indemma.pck" --out "$out" --platform "$target" --map "$map" \
  "${engine_args[@]}" --launcher launcher.pck ${previous:+--previous "$previous/packs/manifest.json"}
# Every file the manifest names, also as standalone zstd chunks in chunks/ (what the launcher downloads, FEAT.424 slice 4):
# the manifest's entries gain `chunks` before it is signed.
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
cat > "$out/launcher.cfg" <<CFG
; Where the launcher fetches releases from (FEAT.424): an http(s) address or a folder (relative to this one).
[source]

base="https://github.com/$RELEASE_REPOSITORY/releases/latest/download"
delta="$RELEASE_DELTA_URL"
CFG
if [[ "$platform" == linux ]]; then
cat > "$out/launcher.sh" <<'LAUNCH'
#!/usr/bin/env bash
# Starts the Indemma launcher: it installs or updates the release, then starts the game.
cd "$(dirname "$0")"
exec ./launcher.x86_64 --rendering-method gl_compatibility "$@"
LAUNCH
chmod +x "$out/launcher.sh"
fi
# How the 3D world draws an MMapper map, for the players (front matter dropped).
awk 'NR==1 && $0=="---" {skip=1; next} skip && $0=="---" {skip=0; next} !skip' docs/map-model.md > "$out/MAP-MODEL.md"
# Nothing loose besides the engine, the code pack and these files: a closed file travels only inside a pack (FEAT.440).
python3 - "$out" <<'CHECK' || exit 1
import json, os, sys
sys.path.insert(0, "tools/release")
import packer
out = sys.argv[1]
manifest = json.load(open(os.path.join(out, "packs/manifest.json")))
engine = [f for p in manifest["packs"] if packer.is_engine(p["name"]) for f in p.get("files", [])]
loose = packer.loose_files(out, engine, ("play.sh", "MAP-MODEL.md", "export.log", "launcher.pck",
                                        "launcher.cfg", "launcher.sh", "export-launcher.log", "chunks"))
loose += ["packs/" + f for f in os.listdir(os.path.join(out, "packs"))
          if f not in ("manifest.json", "manifest.json.sig") and not f.endswith(".pck")]
# chunks/ (compress.py) holds the manifest's chunks and nothing else.
named = {c["file"] for p in manifest["packs"] for item in (p.get("parts") or [p]) for c in item.get("chunks", [])}
loose += ["chunks/" + f for f in os.listdir(os.path.join(out, "chunks")) if f not in named]
if loose:
    sys.exit("build.sh: loose files in the release: " + ", ".join(loose))
_, code_files = packer.read_pck(os.path.join(out, packer.CODE_FILE))
if not any(f.path.startswith(packer.BAKED_SHADERS) for f in code_files):
    sys.exit("build.sh: the code pack holds no baked Forward+ shaders (" + packer.BAKED_SHADERS + ")")
CHECK
echo "build.sh: done: $out (release $release)" >&2
