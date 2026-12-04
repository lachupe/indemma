#!/usr/bin/env bash
# Starts the exported macOS test app headless (FEAT.426) and waits until the game has loaded its map: the native
# libraries load at the engine's start (a missing or refused dylib is an error line), the map and the baked world come
# from the app's own pack. --arch=x86_64 runs the app's Intel half under Rosetta 2.
#
#   tools/release/macapp/appcheck.sh [--arch=arm64|x86_64] [--seconds=N] <Indemma.app>
#
# Passes on the game's "Loaded N map rooms" line with no GDExtension error before it; the app is then stopped. Nothing is
# drawn (headless): Metal and MoltenVK are untested here.
set -euo pipefail
usage="usage: tools/release/macapp/appcheck.sh [--arch=arm64|x86_64] [--seconds=N] <Indemma.app>"
arch="" seconds=600 app=""
for argument in "$@"; do
  case "$argument" in
    --arch=arm64|--arch=x86_64) arch="${argument#--arch=}" ;;
    --seconds=*) seconds="${argument#--seconds=}" ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) [[ -z "$app" ]] || { echo "$usage" >&2; exit 2; }; app="$argument" ;;
  esac
done
[[ -n "$app" && -d "$app/Contents/MacOS" ]] || { echo "$usage" >&2; exit 2; }
arch="${arch:-$(uname -m)}"
binary="$(find "$app/Contents/MacOS" -maxdepth 1 -type f -perm -u+x | head -1)"
[[ -n "$binary" ]] || { echo "appcheck.sh: no executable in $app/Contents/MacOS" >&2; exit 1; }
log="${APPCHECK_LOG:-$(mktemp -t appcheck)}"
arch -"$arch" "$binary" --headless > "$log" 2>&1 &
pid=$!
started=$SECONDS loaded=""
while kill -0 "$pid" 2> /dev/null && (( SECONDS - started < seconds )); do
  if grep -qE '^Loaded [0-9]+ map rooms' "$log"; then loaded=1; break; fi
  sleep 2
done
kill "$pid" 2> /dev/null || true
wait "$pid" 2> /dev/null || true
errors="$(grep -E "Can't open dynamic library|GDExtension|dlopen|ERROR: .*(native|\.dylib)" "$log" || true)"
grep -E '^Loaded [0-9]+ map rooms|^Godot Engine|Metal|Vulkan|MoltenVK|^ERROR' "$log" | head -40 >&2 || true
echo "appcheck.sh: $(grep -c '^ERROR' "$log" || true) ERROR lines in all; the whole log: $log" >&2
if [[ -n "$errors" ]]; then
  echo "appcheck.sh: the native libraries did not load ($arch):" >&2; echo "$errors" >&2; exit 1
fi
[[ -n "$loaded" ]] || { echo "appcheck.sh: no map loaded within $seconds s ($arch); the log's end:" >&2; tail -40 "$log" >&2; exit 1; }
echo "appcheck.sh: $(grep -E '^Loaded [0-9]+ map rooms' "$log" | head -1) ($arch, $(( SECONDS - started )) s)" >&2
