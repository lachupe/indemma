#!/usr/bin/env bash
# Is a checkout's Godot class cache current? Godot finds a class_name only through .godot/global_script_class_cache.cfg,
# which only an import writes; a checkout moved to a commit with a new class_name keeps the old cache, and every script
# naming the class fails to parse (2026-11-21: PERF.35's ModelSet, the after-tours drew no textures and no terrain).
# run.sh checks the same before every start; this is for the tools that start Godot directly (headless_gpu_run.sh).
#
#   tools/class_cache.sh check [PROJECT]    exit 0 current, 1 out of date (the differing classes on stderr)
#   tools/class_cache.sh ensure [PROJECT]   check; when out of date, one import through PROJECT/run.sh, then check again
set -uo pipefail
export LC_ALL=C
action="${1:-check}" project="$(cd "${2:-$(dirname "$0")/..}" && pwd)"
check() {
  local declared cached path
  declared="$(cd "$project" && grep -rhoP '^class_name\s+\K\w+' --include='*.gd' src bake tools tests 2>/dev/null | sort -u)"
  cached="$(grep -oP '"class": &"\K\w+' "$project/.godot/global_script_class_cache.cfg" 2>/dev/null | sort -u)"
  if [[ "$declared" != "$cached" ]]; then
    echo "class_cache: $project is out of date: $(comm -3 <(echo "$declared") <(echo "$cached") | tr -d '\t' | tr '\n' ' ')" >&2
    return 1
  fi
  while read -r path; do
    [[ -f "$project/${path#res://}" ]] || { echo "class_cache: $project names a missing script $path" >&2; return 1; }
  done < <(grep -oP '"path": "\Kres://[^"]+' "$project/.godot/global_script_class_cache.cfg" 2>/dev/null)
}
case "$action" in
  check) check ;;
  ensure)
    check && exit 0
    echo "class_cache: importing $project once (headless)" >&2
    (cd "$project" && ./run.sh --headless --import > "$project/.godot/class-cache-import.log" 2>&1)
    check ;;
  *) echo "class_cache: check|ensure [PROJECT]" >&2; exit 2 ;;
esac
