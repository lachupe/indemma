#!/usr/bin/env bash
# The props bake (FEAT.126 stage 2): the word rules' dump of every room (tools/bake_props.gd --dump, one headless Godot)
# and then tools/props_bake.py, which decides every room's props from the whole reading and writes data/overlays/props.json
# with the digest of its inputs in the header. The layer is not loaded by the client yet (stage 3).
#
#   tools/props_bake.sh [--map=/path/to/adra.xml] [--report=DIR] [--dry-run]
#
# --report=DIR: the bake report (bake-report.json: every reading prop, row and exit by outcome) and the diff against
# today (diff-report.json, diff-rooms.tsv: rooms that change, by reason). --dry-run writes no layer.
# Exit 0: baked. Exit 1: a kind has no registry row or an outcome is outside the declared set (the bake stops), or the
# dump failed. Exit 2: usage. Exit 75: no Godot slot came, or a landing package still ran after two hours: run it again.
# One props bake at a time on the machine, and none beside a landing package (2026-11-14: two workers' props bakes ran while a
# package started): it waits for the package first, holding nothing, then for <storage>/props-bake.lock. A package's own
# props bake takes neither. The run is a recorded job, props-<worktree name> (tools/lib/job.sh; tools/wait_for.sh waits for it).
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # SCRATCH
map="" report=() dry=()
for argument in "$@"; do
  case "$argument" in
    --map=*) map="${argument#--map=}" ;;
    --report=*) report=("$argument") ;;
    --dry-run) dry=(--dry-run) ;;
    *) echo "props_bake.sh: unknown argument $argument" >&2; exit 2 ;;
  esac
done
[[ -n "$map" ]] || map="$(python3 tools/store_paths.py map)"
[[ -f "$map/map.txt" ]] || { echo "props_bake.sh: no map at $map (--map=...)" >&2; exit 2; }
if [[ -z "${GODOT_SLOT_PACKAGE:-}" ]]; then
  tools/godot_slot.sh "--package-wait=${PROPS_PACKAGE_WAIT:-7200}" || exit 75
  # The lock is the one tools/package_locks.sh takes: PROPS_BAKE_LOCK names it (a test points it at its scratch), else <storage>/props-bake.lock.
  exec 8>>"${PROPS_BAKE_LOCK:-$(python3 tools/store_paths.py storage)/props-bake.lock}"
  flock -n 8 || { echo "props_bake.sh: another props bake runs on this machine; waiting for it"; flock 8; }
fi
source tools/lib/job.sh
job_begin "props-$(basename "$PWD")" - "props_bake $*"
work="$(mktemp -d "$SCRATCH/props-bake.XXXXXX")"
trap 'code=$?; rm -rf "$work"; job_end "$code"' EXIT
tools/godot_slot.sh ./run.sh --headless --script tools/bake_props.gd -- --dump "--map=$map" "--out=$work/dump.json" || exit $?
[[ -s "$work/dump.json" ]] || { echo "props_bake.sh: the word dump failed" >&2; exit 1; }
python3 tools/props_bake.py "--map=$map" "--dump=$work/dump.json" "${report[@]}" "${dry[@]}"
