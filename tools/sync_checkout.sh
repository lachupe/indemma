#!/usr/bin/env bash
# Brings THIS checkout to a commit and to what that commit needs, in one place (AGT.2, FEAT.135): the store's packs, the
# native libraries and the Godot import. Landing, the verifier, the remote gate and the worktree setup each carried a
# different subset of these steps; each now makes one call.
#
#   tools/sync_checkout.sh [--to=REV] [--from=REV] [--local] [--no-import] [--background] [--workflow]
#
#   --to=REV      first move to REV: `git merge --ff-only` on a branch, `git checkout --detach` on a detached HEAD
#                 (nothing when HEAD is REV already). Without it the checkout stays where it is.
#   --from=REV    the commit the checkout was at before (a merge made HEAD move: land.sh passes its pre-merge HEAD);
#                 default, the HEAD before --to. With neither, nothing is known to be unchanged: every step runs.
#   --local       the store pull reads only this machine's store checkout (no fetch from GitHub)
#   --no-import   do not run the Godot import (worktree setup, which copies the shared checkout's import cache)
#   --background  the import is started detached (the shared checkout after a landing); the other steps run here
#   --workflow    the shared checkout after a landing: when the diff holds a harness folder (.claude, .agents, .codex),
#                 tools/workspace_links.py --advance brings ../.indemma-workflow to origin/main and relinks; never with --local
#
# Steps, each printed as one `sync_checkout:` line: tools/store.sh pull when `tools/store.sh check` finds a file of data/store.json missing or differing; the native libraries
# (tools/native_libs.py restore, which builds one when the sources changed and the cache lacks it); the import
# (./run.sh --headless --import under .godot/import.lock and godot_slot.sh --exclusive) when the diff holds an asset, the
# store record, native/ or an .import file. The asset pattern lives here and nowhere else. Exit 1 when the move, the pull
# or a foreground import failed ("NOT FINISHED": the tests that need those files would fail for another reason), 75 when
# the import found no Godot slot (neither pass nor failure), else 0.
set -uo pipefail
cd "$(dirname "$0")/.."

to="" from="" local_pull=0 import=1 background=0 workflow=0
for argument in "$@"; do
  case "$argument" in
    --to=*) to="${argument#--to=}" ;;
    --from=*) from="${argument#--from=}" ;;
    --local) local_pull=1 ;;
    --no-import) import=0 ;;
    --background) background=1 ;;
    --workflow) workflow=1 ;;
    *) echo "sync_checkout: unknown argument $argument" >&2; exit 5 ;;
  esac
done
say() { echo "sync_checkout: $*"; }
status=0

# Files Godot imports (and the store record, native/, .import files): a diff that holds one needs the pull/import.
asset_re='\.(glb|gltf|fbx|obj|blend|png|jpg|jpeg|webp|svg|wav|ogg|mp3|ttf|otf)$|^data/store\.json$|^native/|\.import$'

if [[ -n "$to" ]]; then
  target="$(git rev-parse --verify -q "$to^{commit}")" || { say "cannot resolve $to" >&2; exit 1; }
  [[ -n "$from" ]] || from="$(git rev-parse HEAD)"
  if [[ "$target" != "$(git rev-parse HEAD)" ]]; then
    # The importer rewrites *.import files and writes a .uid beside each new script: put them back / out of the way.
    git checkout -q -- ':(glob)**/*.import' 2>/dev/null
    comm -12 <(git ls-files --others --exclude-standard -- '*.uid' | sort) \
             <(git ls-tree -r --name-only "$target" | grep '\.uid$' | sort) | xargs -r rm -f --
    if git symbolic-ref -q HEAD > /dev/null; then move=(git merge -q --ff-only "$target"); else move=(git checkout -q --detach "$target"); fi
    if "${move[@]}"; then say "at $(git rev-parse --short HEAD) (from $(git rev-parse --short "$from"))"
    else say "could not move to $(git rev-parse --short "$target") (changes in the way?) NOT FINISHED" >&2; exit 1; fi
  else
    say "already at $(git rev-parse --short HEAD)"
  fi
fi

if [[ -n "$from" ]]; then
  mapfile -t changed < <(git diff --name-only "$from" HEAD)
  known=1
else
  changed=(); known=0
fi
matches() { (( ! known )) && return 0; printf '%s\n' "${changed[@]}" | grep -q -E "$1"; }

if (( workflow && ! local_pull )) && [[ -e ../.indemma-workflow/.git && -f tools/workspace_links.py ]] && matches '^\.(claude|agents|codex)/'; then
  python3 tools/workspace_links.py --workspace=.. --advance || say "the workflow checkout or a workspace link did not follow (its line above)" >&2
fi
# A script added, removed or renamed, or a class_name line changed: Godot's global class list (.godot/
# global_script_class_cache.cfg) is only rebuilt by an import, and without it every script naming the new class fails
# to parse (2026-11-01: PropLand, the whole map stopped building in the main checkout).
classes_changed() {
  (( ! known )) && return 0
  [[ -n "$(git diff --name-only --diff-filter=ADR "$from" HEAD -- '*.gd')" ]] && return 0
  [[ -n "$(git diff --name-only -G'^class_name' "$from" HEAD -- '*.gd')" ]]
}

# The pull is decided by the files, not by git history (FIX.360: after land.sh --no-tests the remembered commit already was
# the new HEAD, the diff was empty and three stale world files stayed): `tools/store.sh check` compares every file
# data/store.json names with the checkout's, and any that is missing or differs means a pull.
store_stale() { ! tools/store.sh check > /dev/null 2>&1; }
if [[ -f data/store.json ]] && grep -q '"packs"' data/store.json && store_stale; then
  pull=(tools/store.sh pull); (( local_pull )) && pull+=(--local)
  pull_log="$(mktemp)"
  if "${pull[@]}" > "$pull_log" 2>&1; then say "store pull done"
  else tail -n 8 "$pull_log" >&2; say "tools/store.sh pull failed NOT FINISHED" >&2; status=1; fi
  rm -f "$pull_log"
else
  say "store pull not needed"
fi

if [[ -f tools/native_libs.py ]]; then
  restore=(python3 tools/native_libs.py restore); matches '^native/' || restore+=(--no-build)
  "${restore[@]}" > /dev/null 2>&1 && say "native libraries in place" || { say "native libraries: restore reported an error (the GDScript fallback is used)" >&2; }
fi

if (( import )) && { matches "$asset_re" || classes_changed; }; then
  mkdir -p .godot
  run_import() { flock .godot/import.lock tools/godot_slot.sh --exclusive ./run.sh --headless --import > .godot/land-import.log 2>&1; }
  if (( background )); then
    source tools/lib/detach.sh
    detach bash -c 'flock .godot/import.lock tools/godot_slot.sh --exclusive ./run.sh --headless --import > .godot/land-import.log 2>&1' >/dev/null 2>&1
    say "import started in the background (.godot/land-import.log)"
  else
    run_import; code=$?
    if (( code == 0 )); then say "import done"
    elif (( code == 75 )); then say "no Godot slot for the import (not a failure: run again) NOT FINISHED" >&2; (( status )) || status=75
    else say "the import failed with $code (.godot/land-import.log) NOT FINISHED" >&2; status=1; fi
  fi
else
  say "import not needed"
fi
exit "$status"
