# shellcheck shell=bash
# The disk floor (FIX.789): a landing makes no new worktree and starts no bake while the free space where it would write
# is under DISK_FLOOR_GB (machine.conf; default 40, 0 = off). On 2026-12-01 the test machine's disk filled twice (21:00,
# 00:41): queued landings each held a 4-7 GB worktree, and a store push on the full disk lost the world pack (FIX.788).
#
#   source tools/lib/disk_floor.sh
#   disk_floor_ok PATH WHAT    0 when PATH's filesystem has at least the floor free; else prints why (naming WHAT) and 1.
# DISK_FREE_GB in the environment stands in for the measured free space (the tests).

disk_free_gb() {
  if [[ -n "${DISK_FREE_GB:-}" ]]; then echo "$DISK_FREE_GB"; return; fi
  local path="$1"
  while [[ ! -e "$path" && "$path" != / ]]; do path="$(dirname "$path")"; done
  df -P -k "$path" 2>/dev/null | awk 'NR == 2 { printf "%d\n", $4 / 1048576 }'
}

disk_floor_ok() {
  local path="$1" what="$2" floor free
  floor="${DISK_FLOOR_GB:-}"
  if [[ -z "$floor" ]]; then
    floor="$(bash "$(dirname "${BASH_SOURCE[0]}")/../machine.sh" --export 2>/dev/null | sed -n 's/^DISK_FLOOR_GB=//p')"
  fi
  [[ "$floor" =~ ^[0-9]+$ ]] || floor=40
  (( floor > 0 )) || return 0
  free="$(disk_free_gb "$path")"
  [[ "$free" =~ ^[0-9]+$ ]] || return 0
  if (( free < floor )); then
    echo "DISK FLOOR: $free GB free on $(df -P "$path" 2>/dev/null | awk 'NR == 2 { print $6 }'), under the floor of $floor GB" \
      "(DISK_FLOOR_GB in machine.conf): $what not started. Free space first (skill indemma-cleanup: landed worktrees," \
      "storage/tmp, old trial and gate runs), then start it again." >&2
    return 1
  fi
  return 0
}
