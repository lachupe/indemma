#!/usr/bin/env bash
# Brings THIS checkout to a commit and to what that commit needs, in one place (AGT.2, FEAT.135): the store's packs, the
# native libraries and the Godot import. Landing, the verifier, the remote gate and the worktree setup each carried a
# different subset of these steps; each now makes one call.
#
#   tools/sync_checkout.sh [--to=REV] [--from=REV] [--local] [--no-import] [--background] [--workflow]
#
#   --to=REV      first move to REV: `git merge --ff-only` on a branch, `git checkout --detach` on a detached HEAD
#                 (nothing when HEAD is REV already). Without it the checkout stays where it is.
#   --guard=DIR   only ask: exit 75 when a game or the editor runs from DIR, else 0; nothing moves (land.sh before it moves the shared checkout)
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
# the import found no Godot slot or a game runs from this checkout and --to would move it (neither pass nor failure), else 0.
set -uo pipefail
cd "$(dirname "$0")/.."

to="" from="" guard="" local_pull=0 import=1 background=0 workflow=0
for argument in "$@"; do
  case "$argument" in
    --to=*) to="${argument#--to=}" ;;
    --from=*) from="${argument#--from=}" ;;
    --guard=*) guard="${argument#--guard=}" ;;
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

game_runs_here() {
  local process name arguments here dir="$1"
  here="$(cd "$dir" && pwd -P)"
  for process in /proc/[0-9]*; do
    [[ -O "$process" ]] || continue
    { name="$(< "$process/comm")"; } 2>/dev/null || continue
    case "$name" in godot_slot*) continue ;; Godot*|godot*) ;; *) continue ;; esac
    arguments=(); mapfile -d '' -t arguments 2>/dev/null < "$process/cmdline" || continue
    [[ " ${arguments[*]} " == *" --headless "* ]] && continue
    [[ "$(readlink "$process/cwd" 2>/dev/null)" == "$here" ]] && return 0
    [[ " ${arguments[*]} " == *" --path $dir "* || " ${arguments[*]} " == *" --path $here "* ]] && return 0
  done
  return 1
}

refuse_while_game_runs() {
  game_runs_here "$1" || return 0
  say "a game or the editor runs from this checkout: close it, then run this again (moving the code under it breaks it) NOT FINISHED" >&2
  return 75
}

if [[ -n "$guard" ]]; then
  refuse_while_game_runs "$guard"
  exit $?
fi

if [[ -n "$to" ]]; then
  target="$(git rev-parse --verify -q "$to^{commit}")" || { say "cannot resolve $to" >&2; exit 1; }
  [[ -n "$from" ]] || from="$(git rev-parse HEAD)"
  if [[ "$target" != "$(git rev-parse HEAD)" ]]; then
    refuse_while_game_runs "$PWD" || exit 75
    git checkout -q -- ':(glob)**/*.import' 2>/dev/null
    LC_ALL=C comm -12 <(git ls-files --others --exclude-standard -- '*.uid' | LC_ALL=C sort) \
             <(git ls-tree -r --name-only "$target" | grep '\.uid$' | LC_ALL=C sort) | xargs -r rm -f --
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
matches() { (( ! known )) && return 0; grep -q -E "$1" <(printf '%s\n' "${changed[@]}"); }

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

report_store_pull_failure() {
  local pull_log="$1"
  python3 - "$pull_log" <<'PY'
import collections, json, subprocess, sys

log_path = sys.argv[1]
try:
    log_lines = open(log_path, encoding="utf-8", errors="replace").read().splitlines()
except OSError:
    log_lines = []

emitted = 0
for line in log_lines:
    if line.startswith("tools/store.sh pull:"):
        print(f"sync_checkout: store pull error: {line}")
        emitted += 1

rep = None
try:
    raw_json = subprocess.run(
        ["tools/store.sh", "check", "--json"],
        capture_output=True,
        text=True,
        check=False,
    ).stdout
except OSError:
    raw_json = ""
if raw_json.strip():
    try:
        parsed = json.loads(raw_json)
        if isinstance(parsed, dict):
            rep = parsed
    except ValueError:
        rep = None

if rep is not None:
    def emit_rows(kind, rows):
        count = 0
        grouped = collections.OrderedDict()
        for entry in rows:
            if not isinstance(entry, dict) or entry.get("where") == "old":
                continue
            where = entry.get("where") or entry.get("store") or "store"
            store = entry.get("store") or where
            label = f"pack {store}" if where == "pack" else (store if where == store else f"{where}/{store}")
            why = entry.get("why") or ""
            grouped.setdefault((label, why), []).append(entry.get("path") or entry.get("file") or "?")
        for (label, why), paths in grouped.items():
            sample = ", ".join(paths[:5])
            if len(paths) > 5:
                sample += f", ... (+{len(paths) - 5} more)"
            detail = f" ({why})" if why else ""
            print(f"sync_checkout: store check reason: {kind} [{label}] ({len(paths)}): {sample}{detail}")
            count += 1
        return count

    emitted += emit_rows("missing", rep.get("missing") or [])
    emitted += emit_rows("differing", rep.get("differing") or [])

    dropped = [str(p) for p in (rep.get("dropped") or [])]
    if dropped:
        sample = ", ".join(dropped[:5])
        if len(dropped) > 5:
            sample += f", ... (+{len(dropped) - 5} more)"
        print(f"sync_checkout: store check reason: dropped ({len(dropped)}): {sample}")
        emitted += 1

    for note in rep.get("notes") or []:
        text = str(note)
        if text.startswith(("a release checkout:", "a library checkout:", "kept set ")):
            continue
        if "not in keep/ here" in text or "old copies " in text:
            continue
        print(f"sync_checkout: store check reason: {text}")
        emitted += 1

if emitted == 0 and log_lines:
    for line in log_lines[-20:]:
        print(line)
PY
}

store_stale() { ! tools/store.sh check > /dev/null 2>&1; }
if [[ -f data/store.json ]] && grep -q '"packs"' data/store.json && store_stale; then
  pull=(tools/store.sh pull); (( local_pull )) && pull+=(--local)
  if [[ -f tools/machine.sh ]]; then source tools/machine.sh; fi
  pull_log="$(mktemp "${SCRATCH:-${TMPDIR:?}}/sync-pull.XXXXXXXX")" || exit 1
  if "${pull[@]}" > "$pull_log" 2>&1; then
    rm -f "$pull_log"
    say "store pull done"
  else
    report_store_pull_failure "$pull_log" >&2
    say "tools/store.sh pull failed (full log: $pull_log) NOT FINISHED" >&2
    status=1
  fi
else
  say "store pull not needed"
fi

if [[ -f tools/native_libs.py ]]; then
  restore=(python3 tools/native_libs.py restore); matches '^native/' || restore+=(--no-build)
  if ! restored="$("${restore[@]}" 2>&1)"; then
    printf '%s\n' "$restored" | tail -n 20 >&2
    say "native libraries: restore reported an error (above; the GDScript fallback is used)" >&2
  elif absent="$(grep '^native: no ' <<< "$restored")"; then
    while IFS= read -r line; do say "native libraries: ${line#native: }"; done <<< "$absent"
  else
    say "native libraries in place"
  fi
fi

if (( import )) && { matches "$asset_re" || classes_changed; }; then
  mkdir -p .godot
  import_command=(flock .godot/import.lock bash -c 'exec tools/godot_slot.sh --exclusive ./run.sh --headless --import > .godot/land-import.log 2>&1')
  if (( background )); then
    source tools/lib/detach.sh
    detach "${import_command[@]}" >/dev/null 2>&1
    say "import started in the background (.godot/land-import.log)"
  else
    "${import_command[@]}"; code=$?
    if (( code == 0 )); then say "import done"
    elif (( code == 75 )); then say "no Godot slot for the import (not a failure: run again) NOT FINISHED" >&2; (( status )) || status=75
    else say "the import failed with $code (.godot/land-import.log) NOT FINISHED" >&2; status=1; fi
  fi
else
  say "import not needed"
fi
exit "$status"
