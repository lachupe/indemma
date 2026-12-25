#!/usr/bin/env bash
set -uo pipefail
(( $# )) || { echo "package_locks.sh: give the command to run" >&2; exit 2; }
cd "$(dirname "$0")/.."
wait_s="${PACKAGE_LOCK_WAIT:-7200}"
bake_lock="${BAKE_LOCK:-$(python3 tools/store_paths.py storage)/bake.lock}"
exec 7>>"$bake_lock" || { echo "package_locks.sh: cannot open $bake_lock" >&2; exit 5; }
waiting_mark="$(dirname "$bake_lock")/package-waiting"
mark() { echo "$$ $(date +%s) $*" > "$waiting_mark"; }
mark "$@"
trap '[[ "$(cut -d" " -f1 "$waiting_mark" 2>/dev/null)" == "$$" ]] && rm -f "$waiting_mark"' EXIT
take_bake_lock() {
  flock -n 7 && return 0
  echo "package_locks.sh: waiting for the bake lock $bake_lock (a bake runs; the package is not live yet, nothing held meanwhile)" >&2
  if ! flock -w "$wait_s" 7; then
    refused="the bake lock was not free within $wait_s s"
    echo "package_locks.sh: $refused" >&2
    if [[ "${3:-}" == */land_package.sh ]]; then
      python3 tools/landing_queue.py hold "--reason=$refused" "--lock=$bake_lock" "--after=$$" ${LAND_PACKAGE_QUEUED_AT:+"--queued-at=$LAND_PACKAGE_QUEUED_AT"} -- "${@:4}" >&2 \
        || python3 -B tools/status.py notify package "coordinator: a package did NOT START: $refused; the queue could not take it back, start it by hand: tools/land_package.sh ${*:4}"
    fi
    exit 75
  fi
}
take_bake_lock "$@"
said=""
while lease_line="$(python3 -B tools/machine_lease.py check)"; (( $? == 75 )); do
  flock -u 7
  rm -f "$waiting_mark"
  [[ -n "$said" ]] || { echo "package_locks.sh: waiting without the bake lock: $lease_line" >&2; said=1; }
  while sleep "${MACHINE_LEASE_POLL:-15}"; python3 -B tools/machine_lease.py check > /dev/null; (( $? == 75 )); do :; done
  mark "$@"
  take_bake_lock "$@"
done
rm -f "$waiting_mark"; trap - EXIT
export BAKE_LOCK_HELD=1
exec "$@"
