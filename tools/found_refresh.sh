#!/usr/bin/env bash
# The found layer's refresh (docs/current/map-knowledge.md, "The found layer"): data/overlays/found.json brought up to date after
# a landing changed a shipped layer (spaces.json, pandora.json, readings.json ...), in one command that takes nothing
# it cannot explain. Only the session that owns found.json runs it, on a tree with no merge in progress.
#
#   tools/found_refresh.sh --map=/path/to/adra.xml [--dry-run] [--base=REV]
#
# It finds the layers found.json was made from (the commits that last changed found.json, newest first, or --base; the
# tool takes the first whose layers give the header's own hash), lists the commits that touched data/overlays, the
# rules' settings and the layout's code since, and starts ONE headless Godot (tools/found.gd refresh), which:
#   run -> every entry of the diff grouped by space, with the hand entry or layer change that explains it -> accept
#   (only when every entry is explained and the rules are as found.json was made with) -> bake-input -> status.
# ORDER (BAKE.16 step 1): this refresh -> the world bake -> step 8 (found land). found.json holds only what does not depend on the baked
# land, so a bake never makes it stale and there is no second refresh. The placement answers (the fits), which read
# the land, are found_land.json in the bake's folder, written once after the bake by step 8 (bake/layout_py/found_tool.py).
# Exit 0: found.json is fresh (changed or byte for byte as it was; commit it by name). Exit 1: refused or failed, the
# unexplained entries listed and found.json as it was: `python3 -m bake.layout_py.found_review review`, then accept or reject there by hand, `bake-input`,
# `status`. Exit 2: usage. Exit 75: no Godot slot came, run it again. --dry-run writes nothing.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # SCRATCH, as release.sh
map="" dry=() base=""
for argument in "$@"; do
  case "$argument" in
    --map=*) map="${argument#--map=}" ;;
    --dry-run) dry=(--dry-run) ;;
    --base=*) base="${argument#--base=}" ;;
    *) echo "found_refresh.sh: unknown argument $argument" >&2; exit 2 ;;
  esac
done
[[ -n "$map" && -f "$map/map.txt" ]] || { echo "found_refresh.sh: --map=<the map seed> is needed" >&2; exit 2; }
gitdir="$(git rev-parse --git-dir)"
if [[ -e "$gitdir/MERGE_HEAD" ]] || git status --porcelain | grep -q '^\(UU\|AA\|DU\|UD\) '; then
  echo "found_refresh.sh: a merge is in progress here; finish it first (found.json is never hand-merged: take either side, then refresh)" >&2
  exit 2
fi
found="data/overlays/found.json"
work="$(mktemp -d "$SCRATCH/found-refresh.XXXXXX")"
trap 'rm -rf "$work"' EXIT
if [[ -n "$base" ]]; then
  bases=("$(git rev-parse "$base")") || exit 2
else
  mapfile -t bases < <(git log -4 --format=%H -- "$found")
fi
[[ ${#bases[@]} -gt 0 ]] || { echo "found_refresh.sh: no commit holds $found" >&2; exit 2; }
# What may change what the tool finds, beside the layers: listed for the reader, with the layers' commits.
watched=(data/overlays data/world/rule_settings.json src/map tools/found_gd/layout/space_rules.gd src/shared/map/map_layout.gd tools/found_gd/rooms/map_buildings.gd tools/found_gd/ground/map_elevation.gd tools/found_gd/ground/terrain_facts.gd tools/found_gd/ground/layout_land.gd tools/found.gd tools/found_gd/steps/found_tool.gd)
since=""
for sha in "${bases[@]}"; do
  dir="$work/${sha:0:10}"
  mkdir -p "$dir"
  while read -r path; do
    [[ "$path" == "$found" ]] && continue
    git show "$sha:$path" > "$dir/$(basename "$path")" 2>/dev/null
  done < <(git ls-tree --name-only "$sha" data/overlays/ | grep -E '\.json(\.gz)?$')     
  git log -1 --format='%h %<(60,trunc)%s (%cd)' --date=format:'%Y-%m-%d %H:%M' "$sha" > "$dir/base.txt"
  : > "$dir/commits.tsv"
  while read -r path; do
    [[ "$path" == "$found" ]] && continue
    name="$(basename "$path")"
    [[ "$path" == data/overlays/* ]] || name="$path"
    git log --format="$name%x09%h %s" "$sha..HEAD" -- "$path" >> "$dir/commits.tsv"
  done < <(git diff --name-only "$sha" HEAD -- "${watched[@]}")
  while read -r state path; do
    [[ "$path" == "$found" || -z "$path" ]] && continue
    name="$(basename "$path")"
    [[ "$path" == data/overlays/* ]] || name="$path"
    printf '%s\t(not committed: %s)\n' "$name" "$state" >> "$dir/commits.tsv"
  done < <(git status --porcelain -- "${watched[@]}")
  since="${since:+$since,}$dir"
done
if [[ ${#dry[@]} -eq 0 ]]; then
  mkdir -p "$work/backup"
  for kept in "$found" ".found/found.diff.json" ".found/found.run.json"; do
    [[ -f "$kept" ]] && cp -p "$kept" "$work/backup/$(basename "$kept")"
  done
fi
echo "found_refresh.sh: started $(date +%H:%M:%S); the layers as of ${bases[0]:0:10} ($(cat "$work/${bases[0]:0:10}/base.txt"))"
./run.sh --headless --no-header --script tools/found.gd -- --map="$map" --since="$since" "${dry[@]}" refresh
code=$?
echo "found_refresh.sh: ended $(date +%H:%M:%S), exit $code"
if [[ $code -eq 0 && ${#dry[@]} -eq 0 ]]; then
  ./run.sh --headless --no-header --script tests/found_equivalence_smoke.gd -- --map="$map"
  code=$?
  echo "found_refresh.sh: stored == computed (tests/found_equivalence_smoke.gd), exit $code"
  if [[ $code -ne 0 ]]; then
    for kept in "$found" ".found/found.diff.json" ".found/found.run.json"; do
      if [[ -f "$work/backup/$(basename "$kept")" ]]; then
        cp -p "$work/backup/$(basename "$kept")" "$kept"
      else
        rm -f "$kept"
      fi
    done
    echo "found_refresh.sh: equivalence check failed; restored $found and .found state" >&2
  fi
fi
[[ $code -eq 0 ]] && ! git diff --quiet -- "$found" && echo "found_refresh.sh: $found changed; commit it by name with the change it follows (git add $found)"
exit $code
