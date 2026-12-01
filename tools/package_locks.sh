#!/usr/bin/env bash
# THE ONE LOCK ORDER (2026-11-15): a landing package takes the bake lock and the props lock BEFORE it marks itself as a package
# (tools/godot_slot.sh --package) or holds any slot, then runs COMMAND with both held:
#
#   tools/package_locks.sh COMMAND [ARG ...]        (tools/land_package.sh starts itself through it)
#
# Why. A bake (bake/release.sh --run, a preview bake's land step) holds <storage>/bake.lock for its whole run and needs Godot slots in
# between; a props bake holds <storage>/props-bake.lock the same way. A package that was already marked held the slots back from
# everyone outside it and then waited for those locks in its own bake: the lock's holder waited for a slot, the package for the lock,
# for ever (2026-11-14, again 2026-11-15 on a worktree that had the first fix). With this order a package never WAITS FOR A LOCK
# WHILE LIVE: while a bake or props bake from outside runs, the package is not live yet (it waits here, holding nothing, so that
# bake gets every slot); once the package is live no one outside holds a lock (they wait for the package holding nothing, or for the
# locks held here). Locks are only ever taken in the order bake, then props; nobody else takes both.
# COMMAND runs with BAKE_LOCK_HELD=1 (bake/release.sh then takes no lock of its own); tools/props_bake.sh takes none inside a package.
# The locks are inherited file descriptors 7 and 6: a child that must outlive the package (the next package) closes them (7>&- 6>&-).
# BAKE_LOCK and PROPS_BAKE_LOCK name other files (tests); PACKAGE_LOCK_WAIT is the seconds to wait for them (7200; exit 75 then).
set -uo pipefail
(( $# )) || { echo "package_locks.sh: give the command to run" >&2; exit 2; }
cd "$(dirname "$0")/.."
wait_s="${PACKAGE_LOCK_WAIT:-7200}"
storage=""
[[ -n "${BAKE_LOCK:-}" && -n "${PROPS_BAKE_LOCK:-}" ]] || storage="$(python3 tools/store_paths.py storage)"
bake_lock="${BAKE_LOCK:-$storage/bake.lock}"
props_lock="${PROPS_BAKE_LOCK:-$storage/props-bake.lock}"
exec 7>>"$bake_lock" || { echo "package_locks.sh: cannot open $bake_lock" >&2; exit 5; }
exec 6>>"$props_lock" || { echo "package_locks.sh: cannot open $props_lock" >&2; exit 5; }
# A package WAITING for the locks says so in a marker beside the bake lock (pid, start, command): a preview that would start
# now waits for it instead of taking the lock ahead of it (flock is not first come, first served; packages waited 30-45 min
# behind previews started after them, 2026-11-16). The marker goes once the locks are held (or this fails).
waiting_mark="$(dirname "$bake_lock")/package-waiting"
echo "$$ $(date +%s) $*" > "$waiting_mark"
trap '[[ "$(cut -d" " -f1 "$waiting_mark" 2>/dev/null)" == "$$" ]] && rm -f "$waiting_mark"' EXIT
for pair in "7 bake $bake_lock" "6 props $props_lock"; do
  read -r fd what file <<< "$pair"
  if ! flock -n "$fd"; then
    echo "package_locks.sh: waiting for the $what lock $file (a $what bake runs; the package is not live yet, nothing held meanwhile)" >&2
    flock -w "$wait_s" "$fd" || { echo "package_locks.sh: the $what lock was not free within $wait_s s" >&2; exit 75; }
  fi
done
rm -f "$waiting_mark"; trap - EXIT
export BAKE_LOCK_HELD=1
exec "$@"
