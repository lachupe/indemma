#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
usage="usage: tools/release/macapp/release_check.sh --native=<dir> --exported=<dir with full.pck, launcher.pck> --work=<empty dir> [--port=N]"
native="" exported="" work="" port=8765
for argument in "$@"; do
  case "$argument" in
    --native=*) native="$(cd "${argument#--native=}" && pwd)" ;;
    --exported=*) exported="$(cd "${argument#--exported=}" && pwd)" ;;
    --work=*) work="${argument#--work=}" ;;
    --port=*) port="${argument#--port=}" ;;
    *) echo "$usage" >&2; exit 2 ;;
  esac
done
[[ -n "$native" && -n "$exported" && -n "$work" && -n "${RELEASE_SIGNING_KEY:-}" ]] || { echo "$usage (and RELEASE_SIGNING_KEY)" >&2; exit 2; }
mkdir -p "$work"
work="$(cd "$work" && pwd)"
server="http://127.0.0.1:$port"
export RELEASE_BASE_URL="$server/base" RELEASE_DELTA_URL="$server/delta" INDEMMA_LAUNCHER_TEST_HTTP=1
root="$HOME/Library/Application Support/indemma-game"
[[ ! -e "$root" ]] || { echo "release_check.sh: $root is there already" >&2; exit 2; }
step() { echo "== release_check: $*" >&2; }

step "the test launcher app"
python3 tools/release/macapp/launcher_app.py cfg "$work/launcher.cfg"
python3 tools/release/macapp/launcher_app.py make "$exported/launcher.pck" "$work/launcher.cfg" "$work/indemma-launcher-macos.zip"

publish() {
  local name="$1"
  step "build $name"
  tools/release/build.sh --platform=macos "$work/$name" --native="$native" --test-exports="$2" \
    --launcher-app="$work/indemma-launcher-macos.zip" ${3:+--previous="$3"}
  python3 tools/release/merge.py --out "$work/$name.json" "$work/$name/packs/manifest.json"
  cp "$work/$name/packs/manifest.json" "$work/$name.platform.json"
  cp "$work/$name.json" "$work/$name/packs/manifest.json"
  python3 tools/release/sign.py sign "$work/$name/packs/manifest.json" --key "$RELEASE_SIGNING_KEY" >&2
  python3 tools/release/publish_base.py --manifest "$work/$name/packs/manifest.json" --dir "$work/$name" \
    --stage "$work/stage-$name" --tag "v0.0.0-macos-check"
  rm -rf "$work/served/base"
  mkdir -p "$work/served"
  ln -s "$work/stage-$name" "$work/served/base"
}

python3 -m http.server "$port" --bind 127.0.0.1 --directory "$work/served" > "$work/server.log" 2>&1 &
server_pid=$!
cleanup() { kill "$server_pid" 2> /dev/null || true; pkill -f "indemma-game/launcher" 2> /dev/null || true; }
trap cleanup EXIT
mkdir -p "$work/served"
publish r1 "$exported" ""

step "install the app as a player does"
mkdir -p "$work/Applications"
ditto -x -k "$work/stage-r1/indemma-launcher-macos.zip" "$work/Applications"
app="$work/Applications/Indemma.app"
codesign --verify --deep --strict --verbose=2 "$app"
spctl --assess --type execute --verbose=4 "$app" 2>&1 || echo "release_check: spctl refuses it (expected: ad hoc, not notarized)"

start_app() {
  local log="$work/$1.log"
  step "start the app ($1)"
  "$app/Contents/MacOS/Indemma" --headless > "$log" 2>&1 &
  local started=$SECONDS
  until grep -q "^launcher: step READY" "$log" || grep -q "^launcher: step FAILED" "$log"; do
    (( SECONDS - started < 600 )) || { tail -40 "$log" >&2; echo "release_check: no READY in 600 s" >&2; exit 1; }
    sleep 2
  done
  sleep 2
  pkill -f "indemma-game/launcher" 2> /dev/null || true
  pkill -f "Indemma.app/Contents/MacOS/Indemma" 2> /dev/null || true
  grep -E "^launcher: " "$log" >&2
  ! grep -q "^launcher: step FAILED" "$log" || { echo "release_check: the launcher failed ($1)" >&2; exit 1; }
}

installed() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["release"])' "$root/packs/manifest.json"; }
release_of() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["release"])' "$work/$1.json"; }

start_app first
grep -q "^launcher: step RESTARTING" "$work/first.log" || { echo "release_check: the app did not start the installed launcher" >&2; exit 1; }
[[ "$(installed)" == "$(release_of r1)" ]] || { echo "release_check: installed $(installed), not $(release_of r1)" >&2; exit 1; }
for file in indemma launcher libband_body.dylib libgag_index.dylib libmumecore_godot.dylib override.cfg indemma.pck launcher.pck launcher.cfg; do
  [[ -s "$root/$file" ]] || { echo "release_check: $file is not installed" >&2; exit 1; }
done
[[ -x "$root/indemma" && -x "$root/launcher" ]] || { echo "release_check: the engine is not executable" >&2; exit 1; }
codesign --verify --verbose=1 "$root/indemma"
for dylib in "$root"/lib*.dylib; do codesign --verify --verbose=1 "$dylib"; done

start_app again
! grep -q "^launcher: fetched " "$work/again.log" || { echo "release_check: a second start fetched again" >&2; exit 1; }
grep -q "^launcher: step RESTARTING" "$work/again.log" || { echo "release_check: the app did not hand over" >&2; exit 1; }

step "a second release that changes one pack"
mkdir -p "$work/exported2"
cp "$exported/launcher.pck" "$work/exported2/launcher.pck"
changed="$(python3 tools/release/macapp/change_one_pack.py "$exported/full.pck" "$work/exported2/full.pck")"
publish r2 "$work/exported2" "$work/r1"
start_app update
[[ "$(installed)" == "$(release_of r2)" ]] || { echo "release_check: installed $(installed), not $(release_of r2)" >&2; exit 1; }
fetched="$(grep -c "^launcher: fetched " "$work/update.log" || true)"
grep -E "^launcher: fetched " "$work/update.log" >&2 || true
[[ "$fetched" == 1 ]] || { echo "release_check: the update fetched $fetched files, not the one changed pack ($changed)" >&2; exit 1; }
grep -q "^launcher: fetched packs/$changed.pck" "$work/update.log" \
  || { echo "release_check: the update did not fetch $changed" >&2; exit 1; }

step "start the installed game"
APPCHECK_LOG="$work/game-arm64.log" tools/release/macapp/appcheck.sh --arch=arm64 --seconds=900 "$root/indemma"
APPCHECK_LOG="$work/game-x86_64.log" tools/release/macapp/appcheck.sh --arch=x86_64 --seconds=900 "$root/indemma"
step "passed: installed $(release_of r1), updated to $(release_of r2) fetching only $changed, the game started"
