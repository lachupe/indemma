#!/usr/bin/env bash
set -euo pipefail
usage="usage: tools/release/macapp/appcheck.sh [--arch=arm64|x86_64] [--seconds=N] <Indemma.app | program>"
arch="" seconds=600 target=""
for argument in "$@"; do
  case "$argument" in
    --arch=arm64|--arch=x86_64) arch="${argument#--arch=}" ;;
    --seconds=*) seconds="${argument#--seconds=}" ;;
    -*) echo "$usage" >&2; exit 2 ;;
    *) [[ -z "$target" ]] || { echo "$usage" >&2; exit 2; }; target="$argument" ;;
  esac
done
[[ -n "$target" ]] || { echo "$usage" >&2; exit 2; }
arch="${arch:-$(uname -m)}"
if [[ -d "$target" ]]; then
  binary="$(find "$target/Contents/MacOS" -maxdepth 1 -type f -perm -u+x | head -1)"
else
  binary="$target"
fi
[[ -n "$binary" && -x "$binary" ]] || { echo "appcheck.sh: no executable at $target" >&2; exit 1; }
binary="$(cd "$(dirname "$binary")" && pwd)/$(basename "$binary")"
log="${APPCHECK_LOG:-$(mktemp -t appcheck)}"
(cd "$(dirname "$binary")" && exec arch -"$arch" "$binary" --headless) > "$log" 2>&1 &
pid=$!
started=$SECONDS loaded=""
while kill -0 "$pid" 2> /dev/null && (( SECONDS - started < seconds )); do
  if grep -qE '^Loaded [0-9]+ map rooms' "$log"; then loaded=1; break; fi
  grep -q '^Start-up memory' "$log" && break
  sleep 2
done
if [[ -z "$loaded" ]] && kill -0 "$pid" 2> /dev/null; then
  sample "$pid" 5 -file "$log.sample.txt" > /dev/null 2>&1 || true
fi
kill "$pid" 2> /dev/null || true
wait "$pid" 2> /dev/null || true
while IFS= read -r -d '' found; do
  cp "$found" "$log.$(basename "$found")"
done < <(find "$HOME/Library/Application Support" -path '*/logs/*' \( -name 'startup.jsonl' -o -name 'godot*.log' \) -newer "$binary" -print0 2> /dev/null)
errors="$(grep -E "Can't open dynamic library|GDExtension|dlopen|ERROR: .*(native|\.dylib)|is not a key, a mouse button" "$log" || true)"
grep -E '^Loaded [0-9]+ map rooms|^Godot Engine|Metal|Vulkan|MoltenVK|^ERROR|^WARNING' "$log" | sort | uniq -c | sort -rn | head -40 >&2 || true
echo "appcheck.sh: $(grep -c '^ERROR' "$log" || true) ERROR lines in all; the whole log: $log" >&2
if [[ -n "$errors" ]]; then
  echo "appcheck.sh: the native libraries or the bindings failed ($arch):" >&2; echo "$errors" | sort -u >&2; exit 1
fi
map_rooms=""
for stages in "$log".startup.jsonl; do
  [[ -f "$stages" ]] && map_rooms="$(python3 -c 'import json,sys
rows=[json.loads(l) for l in open(sys.argv[1]) if l.strip()]
done=[r for r in rows if r.get("stage")=="map" and r.get("state")=="done"]
print(done[-1].get("done","") if done else "")' "$stages")"
done
if [[ -z "$loaded" && -n "$map_rooms" ]]; then
  echo "appcheck.sh: the map was read, $map_rooms rooms ($arch, $(( SECONDS - started )) s); the start after it, as a store with only the CC0 packs gives it:" >&2
  python3 -c 'import json,sys
for l in open(sys.argv[1]):
    r=json.loads(l)
    if r.get("state")=="failed": print("  ", r.get("stage"), "failed:", r.get("error") or r.get("note"))' "$log".startup.jsonl >&2
  exit 0
fi
if [[ -z "$loaded" ]]; then
  echo "appcheck.sh: no map loaded within $seconds s ($arch); the log's end:" >&2; tail -40 "$log" >&2
  for stages in "$log".startup.jsonl; do [[ -f "$stages" ]] && { echo "appcheck.sh: the start-up stages:" >&2; tail -30 "$stages" >&2; }; done
  [[ -f "$log.sample.txt" ]] && { echo "appcheck.sh: the stuck process's threads:" >&2; grep -E '^ *[0-9]+ Thread_|^ +\+ ?[!:| ]*[0-9]+ ' "$log.sample.txt" | head -150 >&2; }
  exit 1
fi
echo "appcheck.sh: $(grep -E '^Loaded [0-9]+ map rooms' "$log" | head -1) ($arch, $(( SECONDS - started )) s)" >&2
