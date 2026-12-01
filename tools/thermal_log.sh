#!/usr/bin/env bash
# Writes a line every 10 s with the time, the load, the memory available, the power profile, the number of Godot
# processes and EVERY thermal zone as type=degrees, to <storage>/perf/thermal-<date>.log (THERMAL_LOG_DIR names another folder, THERMAL_LOG_EVERY
# other seconds). The crash-watch log of 2026-10-07 kept only the hottest zone, so it could not show a board sensor
# (SEN1..SEN6, critical at 80 C on the ThinkPad) nearing its limit; tools/godot_slot.sh gates on those sensors.
#
#   tools/thermal_log.sh start | stop | status
#
# One logger for the machine (its pid in thermal-log.pid beside the logs); each line is synced to disk, so that the
# last lines before a shutdown survive it. Reading it: `grep -o 'SEN3=[0-9.]*' thermal-2026-10-07.log | sort -t= -k2 -n | tail -1`.
set -uo pipefail
source "$(dirname "$0")/lib/machine.sh"
dir="${THERMAL_LOG_DIR:-$(python3 "$(dirname "$0")/store_paths.py" storage)/perf}"
every="${THERMAL_LOG_EVERY:-10}"
pid_file="$dir/thermal-log.pid"
running() {
  local pid
  { read -r pid < "$pid_file"; } 2>/dev/null || return 1
  [[ -n "$pid" && -d "/proc/$pid" ]] && grep -q thermal_log "/proc/$pid/cmdline" 2>/dev/null
}
line() {
  local type t load mem profile="" zones=""
  read -r load < /proc/loadavg
  mem="$(awk '/^MemAvailable:/ { printf "%d", $2 / 1024 }' /proc/meminfo)"
  { read -r profile < /sys/firmware/acpi/platform_profile; } 2>/dev/null
  profile="$(power_profile)"; [[ -n "$profile" ]] || { read -r profile < /sys/firmware/acpi/platform_profile; } 2>/dev/null
  while read -r type t; do
    [[ -n "$t" ]] && zones+=" $type=$(( t / 1000 )).$(( (t % 1000) / 100 ))"
  done < <(thermal_zones /sys/class/thermal)
  local godots; godots="$(godot_count)"
  printf '%(%Y-%m-%dT%H:%M:%S)T load=%s mem_avail_MB=%s profile=%s godots=%s%s\n' -1 "${load%% *}" "$mem" "${profile:-?}" "$godots" "$zones"
}
case "${1:-}" in
  start)
    mkdir -p "$dir"
    if running; then echo "thermal_log.sh: already running (pid $(cat "$pid_file"))"; exit 0; fi
    source "$(dirname "$0")/lib/detach.sh"; detach "$0" loop > /dev/null 2>&1
    sleep 0.5
    running && echo "thermal_log.sh: started (pid $(cat "$pid_file")), writing $dir/thermal-$(date +%F).log" ;;
  loop)
    echo "$$" > "$pid_file"
    while true; do
      log="$dir/thermal-$(date +%F).log"
      line >> "$log"
      sync "$log" 2>/dev/null
      sleep "$every"
    done ;;
  stop)
    if running; then kill "$(cat "$pid_file")" && rm -f "$pid_file" && echo "thermal_log.sh: stopped"
    else echo "thermal_log.sh: not running"; fi ;;
  status)
    if running; then echo "thermal_log.sh: running (pid $(cat "$pid_file")), writing $dir/thermal-$(date +%F).log"; tail -n 1 "$dir/thermal-$(date +%F).log" 2>/dev/null
    else echo "thermal_log.sh: not running"; exit 1; fi ;;
  *) echo "usage: tools/thermal_log.sh start|stop|status" >&2; exit 2 ;;
esac
