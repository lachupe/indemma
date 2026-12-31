#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source tools/machine.sh   # NICE, SCRATCH (TMPDIR): tools/machine.sh
source tools/lib/tool_user.sh
# --quiet (T2): the whole engine log goes to a file, INDEMMA_QUIET_LOGS ($TMPDIR/indemma-quiet) / NAME-TIME-PID.log,
# and only test_support's verdict lines, the FAILED CHECK and SKIPPED lines and the log's path are shown; when the run
# fails, also up to 8 of the engine's SCRIPT ERROR / ERROR lines. The exit code is the engine's.
#   ./run.sh --quiet --headless --script tests/X_smoke.gd -- --map=...
if [[ " $* " == *" --quiet "* && -z "${INDEMMA_QUIET_CHILD:-}" ]]; then
  quiet_args=() quiet_name=run quiet_previous=""
  for argument in "$@"; do
    [[ "$argument" == --quiet ]] || quiet_args+=("$argument")
    case "$quiet_previous" in --script) quiet_name="$(basename "$argument" .gd)" ;; esac
    quiet_previous="$argument"
  done
  quiet_dir="${INDEMMA_QUIET_LOGS:-$TMPDIR/indemma-quiet}"
  mkdir -p "$quiet_dir"
  quiet_log="$quiet_dir/$quiet_name-$(date +%H%M%S)-$$.log"
  quiet_code=0
  INDEMMA_QUIET_CHILD=1 "$0" "${quiet_args[@]}" > "$quiet_log" 2>&1 || quiet_code=$?
  grep -E '^(test_support:|FAILED CHECK|  SKIPPED|SKIPPED)' "$quiet_log"  || true
  (( quiet_code == 0 )) || grep -E '^(SCRIPT ERROR|ERROR)' "$quiet_log" | head -n 8 || true
  echo "run.sh: exit $quiet_code; log $quiet_log"
  exit "$quiet_code"
fi
source ./map.conf
engine="$(engine_path)"   # GODOT_BIN (environment, else machine.conf), else the one default (tools/lib/machine.sh)
if [[ ! -x "$engine" ]]; then
  engine="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$engine" ]]; then
  echo 'Godot 4.7.2 required. Set GODOT_BIN to its executable.' >&2
  exit 1
fi
# The room buffer's ceiling: the rooms the game keeps built beyond the ones it draws (the frames it has been in, later
# the rooms built ahead of a walk) take at most INDEMMA_ROOM_BUDGET_GB gigabytes, 8 by default, fractions allowed
# (src/runtime/world/memory_budget.gd; the game's own settings can only lower it, and it shrinks by itself when memory runs
# short). `--room-budget-gb=N` here sets the variable for this run: INDEMMA_ROOM_BUDGET_GB=4 ./run.sh, or
# ./run.sh --room-budget-gb=4. Not an OS limit, which would kill the game instead of shrinking its buffer.
kept=()
for argument in "$@"; do
  case "$argument" in
    --room-budget-gb=*) export INDEMMA_ROOM_BUDGET_GB="${argument#--room-budget-gb=}" ;;
    *) kept+=("$argument") ;;
  esac
done
set -- ${kept[@]+"${kept[@]}"}
# Supply the default map when starting the game. Test scripts are deliberately
# left alone: they require an explicit -- --map= so a run cannot quietly
# validate a different world than the one named on the command line.
supply_map=1
separator=0
test_script=0
game_run=1
previous=""
for argument in "$@"; do
  case "$argument" in
    --script|--script=*) game_run=0 ;;
  esac
  case "$argument" in
    --map=*|--script|--script=*) supply_map=0 ;;
    --) separator=1 ;;
  esac
  case "$previous|$argument" in
    --script\|tests/*|--script\|res://tests/*|*\|--script=tests/*|*\|--script=res://tests/*) test_script=1 ;;
  esac
  previous="$argument"
done
# Developer mode (FEAT.77): on for a game run where the machine says DEV_MODE=1 (tools/machine.sh), never for a --script
# run, so that every test and tool sees the same game on every machine.
if [[ "$game_run" == 1 && "${DEV_MODE:-0}" == 1 ]]; then export INDEMMA_DEV_MODE=1; else unset INDEMMA_DEV_MODE; fi
# The map against the one the bake in data/world was made from (FEAT.47): a different map misplaces rooms on the
# baked land, so the run warns, naming both sha256 (tools/store_check.py map-warn; cached, so a run does not hash
# 29 MB each time). Only a map of the bake's file name (adra.xml) is looked at, not a test's made-up one. It never
# stops the run. INDEMMA_MAP_CHECK=0 skips it.
if [[ "${INDEMMA_MAP_CHECK:-1}" != 0 ]]; then
  checked_map="$MUME_MAP"
  for argument in "$@"; do
    case "$argument" in --map=*) checked_map="${argument#--map=}" ;; esac
  done
  python3 tools/store_check.py map-warn "$checked_map" || true
fi
# Godot finds a class_name only through .godot/global_script_class_cache.cfg, which only an import writes. A merge
# that brings a new class_name leaves the checkout's cache without it, and every script naming the class fails to
# parse: the game, the tests and the capture the geo tool starts (2026-09-30: CastRing, CharSheet and GroupFrames
# missing, map_explorer.gd unparsed). So the classes the scripts declare are checked against the cache, and where
# they differ one import runs first, under a lock so that no two Godots import into one .godot at once. Its exit
# code is not trusted (4.7.2 may crash on the way out, after writing the cache): the check is made again.
# The import is a burst on every core, so it goes through tools/godot_slot.sh --exclusive (2026-10-07): it waits for
# every Godot slot on the machine, and no test starts beside it (from inside a test's slot it takes the free ones).
# The game's own start waits two minutes at most for that and then imports as before, beside whatever runs.
declared_classes() {
  grep -rhoP '^class_name\s+\K\w+' --include='*.gd' src bake tools tests 2>/dev/null | sort -u
}
cached_classes() {
  [[ -f .godot/global_script_class_cache.cfg ]] || return 0
  grep -oP '"class": &"\K\w+' .godot/global_script_class_cache.cfg | sort -u
}
cache_current() {
  [[ "$(declared_classes)" == "$(cached_classes)" ]] || return 1
  local path
  while read -r path; do
    [[ -f "${path#res://}" ]] || return 1
  done < <(grep -oP '"path": "\Kres://[^"]+' .godot/global_script_class_cache.cfg 2>/dev/null)
}
# An asset whose import settings changed (a landing turned the meshy icons' pictures to VRAM compression, 2026-11-25)
# and was not imported since cannot be loaded by the game, which does not import: "Failed loading resource" for every
# such model in the user's play of 2026-11-28. tools/stale_imports.py finds them (an .import whose dest file is missing,
# its source there); they import with the class cache.
imports_current() {
  python3 tools/stale_imports.py --quiet 2>/dev/null
  (( $? != 1 ))
}
if [[ " $* " != *" --import "* ]] && ! { cache_current && imports_current; }; then
  echo "run.sh: the class cache or an asset's import is out of date; importing once (headless) first" >&2
  mkdir -p .godot
  (
    interactive=0
    import_wait="${GODOT_SLOT_WAIT:-7200}"
    if [[ " $* " != *" --headless "* ]] && (( ! test_script )); then
      interactive=1
      deadline=$((SECONDS + 120))
      flock -w 120 9 || { echo "run.sh: checkout import is still busy; run again" >&2; exit 75; }
      import_wait=$((deadline - SECONDS))
    else
      flock 9
    fi
    if ! { cache_current && imports_current; }; then
      import_code=0
      if [[ -x tools/godot_slot.sh ]] && (( ! interactive || import_wait > 0 )); then
        GODOT_SLOT_WAIT="$import_wait" GODOT_SLOT_TIMEOUT="${INDEMMA_TIMEOUT:-900}" tools/godot_slot.sh --exclusive \
          "$engine" --path "$PWD" --headless --import > .godot/run-import.log 2>&1 || import_code=$?
      else
        import_code=75
      fi
      if (( import_code == 75 )) && { { [[ ! -x tools/godot_slot.sh ]] && ! cache_current; } || { (( interactive )) && ! { cache_current && imports_current; }; }; }; then
        nice -n "$NICE" timeout -k 30 "${INDEMMA_TIMEOUT:-900}" "$engine" --path "$PWD" --headless --import >> .godot/run-import.log 2>&1 || true
      elif (( import_code == 75 )) && { ! cache_current || { (( test_script )) && ! imports_current; }; }; then
        echo "run.sh: NO SLOT for the import (neither pass nor failure; run it again)" >&2
        exit 75
      fi
    fi
  ) 9> .godot/import.lock
  if ! cache_current; then
    echo "run.sh: the class cache is still out of date; see .godot/run-import.log, or run: ./run.sh --headless --import" >&2
    (( test_script )) && exit 1
  fi
  imports_current || { echo "run.sh: some assets' import is still stale after the import:" >&2; python3 tools/stale_imports.py >&2 || (( ! test_script )); }
  touched="$(git status --short -- '*.import' 2>/dev/null || true)"
  if [[ -n "$touched" ]]; then
    echo "run.sh: note, $(wc -l <<< "$touched") .import files differ from git (the import, or work in progress; left as they are):" >&2
    head -n 5 <<< "$touched" >&2
  fi
fi
# A test runs as the game runs, the reach preload on (MapWindow.reach_enabled, TODO P.13): since stage 2 (2026-10-02)
# a room built ahead of the body costs the main thread 4-5 ms and the whole suite is green with it. It was off for a
# test script before (stage 1: a full reach was tens of seconds of 16-45 ms frames in every test that opens the map).
# INDEMMA_REACH=off in the environment still switches it off, for a machine short of memory: a full reach is a
# thousand rooms and more, about a gigabyte a test, six tests at a time.
if (( test_script )) && [[ -z "${XDG_DATA_HOME:-}" && -n "${INDEMMA_TEST_DATA:-}" ]]; then
  export XDG_DATA_HOME="$INDEMMA_TEST_DATA"
  mkdir -p "$XDG_DATA_HOME"
elif (( test_script )) && [[ -z "${XDG_DATA_HOME:-}" ]]; then
  test_users="$SCRATCH/test-user"
  mkdir -p "$test_users"
  for test_user in "$test_users"/*/; do
    [[ -d "$test_user" ]] || continue
    test_pid="$(basename "$test_user")"
    [[ "$test_pid" =~ ^[0-9]+$ ]] && ! kill -0 "$test_pid" 2> /dev/null && rm -rf "${test_users:?}/${test_pid:?}"
  done
  project_name="$(grep -oP '^config/name="\K[^"]+' project.godot)"
  shared_user="$HOME/.local/share/indemma-tests/godot/app_userdata/$project_name"
  own_user="$test_users/$$/godot/app_userdata/$project_name"
  mkdir -p "$own_user"
  for warm in cache shader_cache vulkan sync; do
    mkdir -p "$shared_user/$warm"
    ln -sfn "$shared_user/$warm" "$own_user/$warm"
  done
  export XDG_DATA_HOME="$test_users/$$" INDEMMA_OWN_USER=1
fi
if [[ -z "${XDG_DATA_HOME:-}" ]] && (( ! test_script )) && draws_as_tool "$@"; then
  enter_tool_user
fi
# Every worktree's tests share that user://, and so the space rules' cache in it, whose key hashes only the rules' own
# scripts: a test read a result another worktree's code had made (TODO T.15). A test's cache lies in a folder named by
# the hash of every script and shader under src/ (SpaceRulesLoad.CODE_KEY, about 50 ms); the shader caches stay shared.
if (( test_script )) && [[ -z "${INDEMMA_CODE_KEY:-}" ]]; then
  INDEMMA_CODE_KEY="$(find src -type f \( -name '*.gd' -o -name '*.gdshader' -o -name '*.gdshaderinc' \) -print0 \
    | sort -z | xargs -0 md5sum | md5sum | cut -c1-12)"
  export INDEMMA_CODE_KEY
fi
if (( supply_map )); then
  if [[ ! -f "$MUME_MAP/map.txt" ]]; then
    echo "Default map not found: $MUME_MAP (edit map.conf or set MUME_MAP)" >&2
  fi
  (( separator )) || set -- "$@" --
  set -- "$@" "--map=$MUME_MAP"
fi
game=1
for argument in "$@"; do
  case "$argument" in
    --script|--script=*|-s|--headless|--import|--editor|-e|--export-*|--doctor|--version|--help|-h) game=0 ;;
    --) break ;;
  esac
done
# A script or an import is killed after INDEMMA_TIMEOUT seconds (900 by default; 0 for none), and 30 s later for good if
# it ignores that: Godot 4.7.2 can hang in quit(), and a script without _initialize() never runs at all, and one such
# run held a session for hours (archive: reviews/2026-10-01-tests-and-process.md (git tag docs-archive-2026-10-21)). Exit 124 means it was timed out.
if (( ! game )); then
  log=()
  if (( ! test_script )); then
    log_given=0 log_name=run
    previous=""
    for argument in "$@"; do
      case "$argument" in
        --log-file|--log-file=*) log_given=1 ;;
        --script=*) log_name="$(basename "${argument#--script=}" .gd)" ;;
        --import) log_name=import ;;
        --) break ;;
      esac
      case "$previous" in --script|-s) log_name="$(basename "$argument" .gd)" ;; esac
      previous="$argument"
    done
    if (( ! log_given )); then
      log_dir="${INDEMMA_TOOL_LOGS:-$HOME/.local/share/indemma-tools/logs}"
      mkdir -p "$log_dir"
      find "$log_dir" -maxdepth 1 -name '*.log' -mtime +7 -delete 2>/dev/null || true
      log=(--log-file "$log_dir/$log_name-$(date +%Y%m%d-%H%M%S)-$$.log")
    fi
  fi
  # A --headless run gets no display at all: Godot's error alert (zenity) ignores --headless and put a dialog on the
  # user's screen on 2026-10-01. xvfb-run sets its own DISPLAY around run.sh and passes no --headless, so is untouched.
  for argument in "$@"; do
    case "$argument" in --headless) unset DISPLAY WAYLAND_DISPLAY; break ;; --) break ;; esac
  done
  audio=()
  if runs_script "$@"; then silent_audio "$@"; fi
  limit="${INDEMMA_TIMEOUT:-900}"
  for argument in "$@"; do
    case "$argument" in
      --script|--script=*|-s|--import)
        # INDEMMA_ENGINE_WRAP: words put before the engine, so that a tracer sees the engine and what it starts and
        # not this script's own look at every script (tests/run_all.sh --record-deps: strace).
        if [[ "$limit" != 0 ]]; then
          exec timeout -k 30 "$limit" ${INDEMMA_ENGINE_WRAP:-} "$engine" --path "$PWD" --max-fps 0 "${log[@]}" ${audio[@]+"${audio[@]}"} "$@"
        fi ;;
      --) break ;;
    esac
  done
  exec ${INDEMMA_ENGINE_WRAP:-} "$engine" --path "$PWD" --max-fps 0 "${log[@]}" ${audio[@]+"${audio[@]}"} "$@"
fi
export INDEMMA_RELAUNCH_CODE=75
export INDEMMA_AFTER_SAVE_CODE=76
# FIX.826: run.sh is the developer's game, so it keeps the system's core dumps for debugging (the user, 2026-12-03:
# "We'd better keep em to be able to debug?" ... "I guess so"); players' starts (the release's play.sh, the launcher) write
# none. INDEMMA_CORE_DUMPS=0 turns them off here too.
[[ ${INDEMMA_CORE_DUMPS:-1} == 0 ]] && ulimit -c 0
for argument in "$@"; do
  case "$argument" in
    --rendering-method|--rendering-method=*) export INDEMMA_RENDERER_PINNED=1 ;;
    --) break ;;
  esac
done
user_data_dir() {
  local name
  name="$(sed -n 's/^config\/name="\([^"]*\)"/\1/p' project.godot | head -n 1)"
  if [[ "$(uname -s)" == Darwin ]]; then
    printf '%s/Library/Application Support/Godot/app_userdata/%s\n' "$HOME" "$name"
  else
    printf '%s/godot/app_userdata/%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}" "$name"
  fi
}
wait_pipeline_cache() {
  python3 tools/pipeline_cache_check.py --wait "$(user_data_dir)/vulkan" || true
}
saves=0
waited=0
switched=0
just_switched=0
while :; do
  before=$SECONDS
  INDEMMA_SAVE_WAITED_S=$waited wait_pipeline_cache
  waited=$(( waited + SECONDS - before ))
  began=$SECONDS
  code=0
  INDEMMA_AFTER_SAVES=$saves INDEMMA_SAVE_WAITED_S=$waited "$engine" --path "$PWD" "$@" || code=$?
  ran=$(( SECONDS - began ))
  if (( code == 76 && saves < 2 )); then
    saves=$(( saves + 1 ))
    just_switched=0
    echo "run.sh: the last game has finished saving; starting again" >&2
  elif (( code == 75 && switched == 0 )); then
    switched=1
    just_switched=1
    export INDEMMA_RESTARTED=1
    echo "run.sh: the game quit to switch renderer for this GPU (not a crash); starting it once more" >&2
  else
    break
  fi
  waited=$(( waited + ran ))
done
if (( just_switched && code > 128 && code != 130 && code != 143 && ran < 10 )); then
  cfg="$(user_data_dir)/renderer.cfg"
  if [[ -f "$cfg" ]]; then
    sed -i '/^renderer\/rendering_method=/d' "$cfg"
    echo "run.sh: the game died at once with the renderer it chose; its line is out of $cfg," \
      "so the next start comes up on Forward+ and takes the start ladder's next renderer" >&2
  fi
fi
exit "$code"
