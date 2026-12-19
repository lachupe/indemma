#!/usr/bin/env bash
# Readies a git worktree of Indemma for its first headless run: the main checkout's Godot cache (.godot, with its
# imported models and class cache), the
# files kept in the store (S1, 2026-10-21: the bake's outputs, the item pictures, the models and textures; data/store.json
# "checkout") and the native libraries (native/bin, from the build cache).
#
#   tools/worktree_setup.sh            (from the worktree's root; run it again any time: it only fills what is missing)
#   tools/worktree_setup.sh --check    ready? exit 0 yes, 3 no (one line says what is missing); quick_gate.sh and land.sh
#                                      run it and, when not ready, run the setup once (S1b, 2026-10-21)
#
# The store's files: `tools/store.sh pull --local` (no fetch from GitHub). The models, the item pictures and the
# MumeDB pictures are hard links to the main checkout's copies where those are the ones this branch records (same
# filesystem; about 1.1 GB that is not copied again), the bake's files in data/world are copies (a bake writes them in
# place). Where the main checkout's copy is another one, the store checkout's is copied. A file is replaced by renaming
# a new one over it, never written through, so a link is never changed under the main checkout; a tool that rewrites
# a model or a picture in a worktree must do the same (write a new file, rename it over) or it changes the main
# checkout's too: `tools/store.sh check` in the main checkout names such a file, `tools/store.sh pull` there mends it.
#
set -euo pipefail
cd "$(dirname "$0")/.."
main="$(cd "$(git rev-parse --git-common-dir)/.." && pwd)"
rm -f "$(git rev-parse --path-format=absolute --git-common-dir)"/bake-pools/peaks.json{,.lock}
# The readiness check (cheap: counts, no hashes, but the world pack's: its files by sha256, through store_check's cache of
# sums, BAKE.17: a count passed a data/world of another release). A first Godot run in a worktree makes its own near-empty
# .godot/imported (1,112 of 32,368 files on 2026-10-21) and every smoke then fails with thousands of "Cannot open file
# res://.godot/imported/..." errors; a pack not pulled fails tests with FileNotFoundError (data/world/height.bin).
extension_list() {
  local file folder
  while IFS= read -r file; do
    folder="$(dirname "$file")"
    while [[ "$folder" != . && ! -e "$folder/.gdignore" ]]; do folder="$(dirname "$folder")"; done
    if [[ "$folder" == . ]]; then echo "res://$file"; fi
  done < <(git ls-files '*.gdextension' | sort)
}
count_files() { [[ -d "$1" ]] && find -L "$1" -type f 2>/dev/null | wc -l || echo 0; }
missing_list() {
  local missing=() want have pack folder
  if [[ -d "$main/.godot/imported" ]]; then
    # Live files only (tools/import_cache.py): a pruned cache has fewer files than main's and is still ready.
    have=$(python3 tools/import_cache.py ready --from "$main" 2>/dev/null) || missing+=("import cache ($have live files)")
  fi
  if [[ -f data/store.json ]]; then
    while IFS=' ' read -r pack folder want; do
      have=$(count_files "$folder")
      (( have * 20 >= want * 19 )) || missing+=("pack $pack ($have of $want files)")
    done < <(python3 tools/release_set.py counts 2>/dev/null || python3 -c 'import json; [print(k, v["folder"], v["files"]) for k, v in json.load(open("data/store.json")).get("packs", {}).items() if k != "world"]')
    local world
    if [[ -f tools/store_check.py ]]; then
      world="$(python3 tools/store_check.py world-ready 2>/dev/null)" || missing+=("${world:-the world pack (tools/store_check.py world-ready failed)}")
    fi
  fi
  [[ "$(extension_list)" == "$(cat .godot/extension_list.cfg 2>/dev/null)" ]] || missing+=(".godot/extension_list.cfg as the project's .gdextension files")
  local lib
  # A library renamed or dropped (tools/native_libs.py OLD_LIBS, FEAT.427) may still be in the main checkout: not missing.
  local old
  old=" $(python3 -c 'import sys; sys.path.insert(0, "tools"); import native_libs; print(" ".join(f"lib{n}.so" for n in native_libs.OLD_LIBS))' 2> /dev/null) "
  for lib in "$main"/native/bin/*.so; do
    [[ "$old" == *" $(basename "$lib") "* ]] && continue
    [[ -e "$lib" && ! -e "native/bin/$(basename "$lib")" ]] && missing+=("native/bin/$(basename "$lib")")
  done
  # Present is not enough: a library built from other sources (native/bin/lib*.so.key, tools/native_libs.py) runs another
  # build's code in the native tests (FIX.384).
  if [[ -f tools/native_libs.py ]]; then
    local stale
    stale="$(python3 tools/native_libs.py ready 2>/dev/null)" || missing+=("${stale:-the native libraries (tools/native_libs.py ready failed)}")
  fi
  (IFS=,; echo "${missing[*]}" | sed 's/,/, /g')
}
if [[ "${1:-}" == "--check" ]]; then
  if [[ "$main" == "$PWD" ]]; then exit 0; fi
  gone="$(missing_list)"
  [[ -z "$gone" ]] && exit 0
  echo "worktree not ready, missing: $gone; run tools/worktree_setup.sh"
  exit 3
fi
if [[ "$main" == "$PWD" ]]; then
  echo "This is the main checkout: tools/store.sh pull and tools/native_libs.py put the store's files and the native" >&2
  echo "libraries in place (docs/setup.md); nothing else to set up." >&2
  exit 0
fi
if [[ -f data/store.json ]] && grep -q '"packs"' data/store.json; then
  # The pull is idempotent: a file already at the recorded version is left alone. (The native libraries are restored at
  # the end of this script; the import is the copy of main's cache below, not a Godot run.)
  tools/sync_checkout.sh --local --no-import || echo "tools/sync_checkout.sh: not everything is here (above)" >&2
fi
# The import cache comes after the store pull: import_cache.py decides "live" from this checkout's own
# .import files, which the packs bring (before them, a prune or fill would drop nearly every file).
if [[ ! -d .godot ]]; then
  # PERF.51 step 9: everything but the import cache is copied (small: the class and uid caches, shader caches); the
  # import cache's live files are HARD-LINKED (tools/import_cache.py fill), not copied: 3.5 GB and minutes per worktree
  # before. Godot's safe save renames a new file over a name, which breaks a link and never writes through it, so a
  # reimport here never changes main's file (tools/import_cache.py, safety rules 4 and 6). Stale files are not brought.
  mkdir -p .godot/imported
  for f in "$main/.godot"/* "$main/.godot"/.[!.]*; do
    [[ -e "$f" && "${f##*/}" != imported ]] || continue
    cp -a "$f" ".godot/${f##*/}"
  done
  python3 tools/import_cache.py fill --from "$main" || true
  echo "Copied $main/.godot, its import cache as hard links"
elif [[ -d "$main/.godot" ]]; then
  # A .godot made by a first Godot run is nearly empty: fill what it lacks, never overwrite its own (newer) files.
  mkdir -p .godot/imported
  python3 tools/import_cache.py fill --from "$main" || true
  for f in uid_cache.bin global_script_class_cache.cfg; do
    [[ -e ".godot/$f" || ! -e "$main/.godot/$f" ]] || cp -an "$main/.godot/$f" ".godot/$f"
  done
  echo "Filled the missing files of .godot/imported from $main/.godot"
fi
mkdir -p .godot && extension_list > .godot/extension_list.cfg
python3 tools/native_libs.py restore || echo "native libraries: the GDScript fallback is used (native/README.md)" >&2
python3 tools/records.py ensure > /dev/null || echo "records: no copy of the records branch here (tools/records.py ensure, above)" >&2
