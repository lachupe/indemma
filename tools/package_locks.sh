#!/usr/bin/env bash
set -uo pipefail
(( $# )) || { echo "package_locks.sh: give the command to run" >&2; exit 2; }
cd "$(dirname "$0")/.."
wait_s="${PACKAGE_LOCK_WAIT:-7200}"
bake_lock="${BAKE_LOCK:-$(python3 tools/store_paths.py storage)/bake.lock}"
exec 7>>"$bake_lock" || { echo "package_locks.sh: cannot open $bake_lock" >&2; exit 5; }
waiting_mark="$(dirname "$bake_lock")/package-waiting"
echo "$$ $(date +%s) $*" > "$waiting_mark"
trap '[[ "$(cut -d" " -f1 "$waiting_mark" 2>/dev/null)" == "$$" ]] && rm -f "$waiting_mark"' EXIT
if ! flock -n 7; then
  echo "package_locks.sh: waiting for the bake lock $bake_lock (a bake runs; the package is not live yet, nothing held meanwhile)" >&2
  flock -w "$wait_s" 7 || { echo "package_locks.sh: the bake lock was not free within $wait_s s" >&2; exit 75; }
fi
rm -f "$waiting_mark"; trap - EXIT
export BAKE_LOCK_HELD=1
exec "$@"
