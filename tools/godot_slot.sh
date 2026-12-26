#!/usr/bin/env bash
# Runs a command in one of the machine's Godot slots, so that every session's tools, probes, imports and tests together
# stay within one limit, whatever each caller's own parallelism: tests/run_all.sh (and so tools/land.sh) takes one slot
# per test. Since 2026-10-07 (the dev-speed report, storage/perf/dev-speed/REPORT.md beside the checkout, measures 1 and 2;
# the ThinkPad shut down twice that day within half a minute of three map tests started together):
#
# - ONE LIMIT FOR THE MACHINE: GODOT_SLOTS in `<git common dir>/machine.conf` (tools/machine.sh: the machine's
#   settings, NICE, STAGGER, SCRATCH too; 2 when unset). The user changes it by editing the file; waiters see it
#   at their next look. GODOT_SLOTS in the environment may only LOWER it for that caller, never raise it.
#   `tools/godot_slot.sh --limit` prints the limit that holds for the caller now.
# - FIRST COME, FIRST SERVED. A waiter writes a ticket under `godot-slots/queue/` (the time in microseconds, then its
#   pid) and takes a slot only when its ticket is the oldest of a live process; a ticket whose process is gone is
#   removed by whoever sees it. Once a minute a waiter says on stderr how many are ahead and what holds it. The order
#   is strict but for memory (FEAT.591, the user, 2026-12-09: "6 slots 30GB, but only 1 slot and 12Gb taken - let some
#   tests run?!"): a waiter the memory rule refuses marks its ticket (`queue/.big.<ticket>`: since when, when last,
#   its charge), and a later ordinary waiter with a smaller charge does not count that ticket; the same memory rule then
#   decides whether it starts. After GODOT_SLOT_PASS_S seconds (300) of being passed the refused waiter holds the line
#   again, so the running ones end and it starts. An --exclusive waiter, a yielding one and a package's own are never
#   passed and pass nobody.
# - YIELDING (2026-10-07, for tools/verifier.sh). With GODOT_SLOT_YIELD=1 a waiter lets everyone else go first: its
#   ticket is `queue/y<time><pid>`, which no other waiter counts, and it takes a slot only when no live ticket of the
#   ordinary kind is waiting at all, older or newer, and no older yielding one. So a background run starts each of its
#   Godots only into an empty queue; one already running is not stopped.
# - STAGGERED STARTS, A SETTING OF THE MACHINE (off unless set; the user, 2026-10-21: the 20 s default left the desktop
#   idle more than once). Where STAGGER (machine.conf, or the environment of that caller) holds N > 0 (20 on the
#   ThinkPad, a heat guard), nothing starts within N seconds of the last start through this helper
#   (`godot-slots/last-start`, written under `start.lock`), nor while a Godot process younger than that is running (one
#   an older copy of this script started, or the user's game): two map loads never burst together. Missing, empty
#   or 0: no waiting.
# - A TEMPERATURE GATE. Nothing starts while the hottest thermal zone is over GODOT_SLOT_HOT_C (80) or a board sensor
#   (a zone of type SEN1..SEN6, critical at 80 on the ThinkPad) is over GODOT_SLOT_SEN_C (70); 0 turns either off, and
#   where no zone can be read there is no gate. Not for ever: after GODOT_SLOT_HOT_WAIT seconds (600) of being hot
#   with no slot taken at all, the command starts anyway and says so.
# - THE POWER PROFILE. While `powerprofilesctl get` says `performance` (both shutdowns happened under it) the limit is
#   1, and a line says why. Without the command, nothing.
# - `--exclusive` waits for and holds EVERY slot: for an import, which is a burst on every core (run.sh's class-cache
#   import and land.sh's two imports use it). Called from inside a slot (a test's run.sh finding its class cache
#   stale), it does not queue and does not wait for the others to end, which could never end for two such at once: it
#   takes the slots that are free, so that nothing new starts meanwhile, and passes the same gates.
# - AFFINITY. A command carrying `--headless` (a test, a probe, an import) runs under `taskset` on the cores whose top
#   frequency is below the machine's highest (the efficiency and low-power cores; 4-13 on the ThinkPad), which leaves
#   the two fast cores to the user's game and desktop. An off-screen capture keeps every core. GODOT_SLOT_CPUS names
#   the cores for any command (`GODOT_SLOT_CPUS=0-13`), `GODOT_SLOT_CPUS=all` turns it off.
# - A LINE PER COMMAND in `godot-slots/runs.log`: when it started, the seconds it waited and ran, its exit code, the most
#   memory it held (`peak=` MB, its largest process: tools/lib/peak_rss.py; `-` when unknown), the worktree, HEAD and what it
#   was. A command that never got a slot has `ran=-`.
#
# The slots themselves are what they were, lock files `godot-slots/slot.N` shared by every worktree, which the kernel
# releases when the command ends, however it ends: a worktree still running the older copy of this script (every
# worktree runs its own, until it merges main) and this one exclude each other. The older copy knows no queue, no
# stagger and no gate and takes slot.0 up to its own GODOT_SLOTS; this one counts every slot.N taken, whoever took it.
#
# - MEMORY: each command is charged its own measured peak; docs/manual/store-and-machine.md#godot-slots-and-memory.
# - A LIGHT JOB'S TIMEOUT IS CAPPED (2026-11-14: two off-screen capture Godots sat at 99% CPU for 60-80 min under long timeouts
#   and a package's exclusive step waited behind them). GODOT_SLOT_TIMEOUT above GODOT_SLOT_TIMEOUT_MAX (900; 0 for none),
#   or 0, runs for the cap, unless the caller is a package's own (GODOT_SLOT_PACKAGE) or sets GODOT_SLOT_UNCAPPED=1 (a release bake).
# - AN --EXCLUSIVE WAITER NEVER HOLDS SLOTS WHILE IT WAITS: it takes all of them in one look or none.
#   Nor, while a package is live and it is not the package's own, a place in line: it drops its ticket until the package ends
#   (a ticket at the head would stall every waiter behind it, the package's gate among them; 2026-11-29).
#
# As before: it waits while the 1-minute load average is above GODOT_SLOT_LOAD (machine.conf or the environment; 12 unless
# set, 0 turns it off; PERF.51 slot rule A) and while less than
# GODOT_SLOT_MEM_GB (6; 0 turns it off) is available (MemAvailable, at the start; the budget above covers the growth). The command runs at
# NICE (machine.conf; 0 unless set; PLAYER_NICE while the user plays) under a timeout (GODOT_SLOT_TIMEOUT, 900 s by default, 0 for none) and its exit code is returned; 124 means
# it was timed out, 75 that no slot came within GODOT_SLOT_WAIT seconds (7200 by default; 3600 until 2026-10-07).
# Each 75 leaves its reason in godot-slots/refused.log; `--refusal=SINCE` prints this worktree's largest since that second as KEY<tab>REASON.
# `--room=KEY` takes nothing and says whether KEY could start once the slots' own commands have ended: 0 yes, 1 not now, 3 never, 2 no answer.
# GODOT_SLOT_DIR names another slots directory (its queue, locks and log; the limit and stagger still come from machine.conf,
# which a test points elsewhere with MUME_MACHINE_CONF) and GODOT_SLOT_THERMAL_DIR another /sys/class/thermal (both for
# tests/test_godot_slot.py). The helpers it shares with the other tools are in tools/lib/machine.sh. Every Godot of the
# command runs with GODOT_SLOT_HELD set: tools/headless_gpu_run.sh refuses to start without it (exit 75); GODOT_SLOT_POLL is the seconds between two looks (2).
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/perf_probe.gd -- --load --fps=60
#   tools/godot_slot.sh --exclusive ./run.sh --headless --import
set -uo pipefail
exclusive=0
show_limit=0
package="" package_status=0 package_wait="" refusal_since="" room=0 room_key=""
while (( $# )); do
  case "$1" in
    --exclusive) exclusive=1; shift ;;
    --limit) show_limit=1; shift ;;
    --package=*) package="${1#--package=}"; shift ;;
    --package-status) package_status=1; shift ;;
    --refusal=*) refusal_since="${1#--refusal=}"; shift ;;
    --room=*) room=1 room_key="${1#--room=}"; shift ;;
    --package-wait) package_wait=7200; shift ;;
    --package-wait=*) package_wait="${1#--package-wait=}"; shift ;;
    *) break ;;
  esac
done
(( $# || show_limit || package_status || room )) || [[ -n "$package_wait$refusal_since" ]] || { echo "godot_slot.sh: give the command to run" >&2; exit 2; }
# The machine's settings and helpers (tools/machine.sh, tools/lib/machine.sh).
source "$(dirname "$0")/machine.sh"
wait_s="${GODOT_SLOT_WAIT:-7200}"
limit="${GODOT_SLOT_TIMEOUT:-900}"
cap="${GODOT_SLOT_TIMEOUT_MAX:-900}"
machine_resolve GODOT_SLOT_LOAD; max_load="${machine_value:-12}"
min_mem_gb="${GODOT_SLOT_MEM_GB:-6}"
machine_resolve GODOT_SLOT_GB; godot_gb="${machine_value:-4.5}"
meminfo="${GODOT_SLOT_MEMINFO:-/proc/meminfo}"
stagger=0
hot_c="${GODOT_SLOT_HOT_C:-80}"
sen_c="${GODOT_SLOT_SEN_C:-70}"
hot_wait="${GODOT_SLOT_HOT_WAIT:-600}"
poll="${GODOT_SLOT_POLL:-2}"
pass_s="${GODOT_SLOT_PASS_S:-300}"
pass_fresh=15
package_mem_wait="${GODOT_SLOT_PACKAGE_MEM_WAIT:-600}"
thermal_dir="${GODOT_SLOT_THERMAL_DIR:-/sys/class/thermal}"
to_us() {
  if [[ "$1" =~ ^[0-9]+$ ]]; then printf '%s000000' "$1"
  else awk -v s="$1" 'BEGIN { printf "%.0f", s * 1000000 }'; fi
}
wait_us="$(to_us "$wait_s")"
hot_wait_us="$(to_us "$hot_wait")"
if [[ -n "${GODOT_SLOT_DIR:-}" ]]; then
  dir="$GODOT_SLOT_DIR"
else
  dir="$(git rev-parse --git-common-dir 2>/dev/null || echo "${TMPDIR:-/tmp}")/godot-slots"
fi
mkdir -p "$dir/queue"
dir="$(cd "$dir" && pwd)"
refusals="$dir/refused.log"
here_worktree() { git rev-parse --show-toplevel 2>/dev/null || pwd; }
if [[ -n "$refusal_since" ]]; then
  [[ "$refusal_since" =~ ^[0-9]+$ ]] || { echo "godot_slot.sh: --refusal=SINCE takes seconds since 1970" >&2; exit 2; }
  [[ -f "$refusals" ]] || exit 1
  awk -F '\t' -v since="$refusal_since" -v wt="$(here_worktree)" '$1 >= since && $2 == wt && (!found || $3 + 0 >= most) { most = $3 + 0; line = $4 "\t" $5; found = 1 }
    END { if (found) print line; exit !found }' "$refusals"
  exit
fi

owns_slot() {
  local slot="$dir/slot.$1" pid=$$ info
  while [[ "$pid" =~ ^[0-9]+$ ]] && (( pid > 1 )); do
    for info in /proc/"$pid"/fdinfo/*; do
      [[ "/proc/$pid/fd/${info##*/}" -ef "$slot" ]] || continue
      grep -qE '^lock:[[:space:]]+[0-9]+:[[:space:]]+FLOCK[[:space:]]+ADVISORY[[:space:]]+WRITE[[:space:]]' "$info" 2>/dev/null && return 0
    done
    pid="$(proc_parent "$pid")"
  done
  return 1
}
nested=() inside=0
if (( $# && ! show_limit && ! package_status )) && [[ "${GODOT_SLOT_HELD:-}" =~ ^[0-9]+(\ [0-9]+)*$ ]]; then
  for i in $GODOT_SLOT_HELD; do
    [[ " ${nested[*]} " != *" $i "* ]] && owns_slot "$i" && nested+=("$i")
  done
  if (( ${#nested[@]} )); then
    inside=1
    if (( ! exclusive )) || [[ -n "$package" ]]; then
      echo "godot_slot.sh: command already holds a slot; run ${GODOT_SLOT_COMMAND:-the outer command} directly, without tools/godot_slot.sh" >&2
      exit 2
    fi
  fi
fi

supervisor=(python3 -I "$(dirname "$0")/lib/peak_rss.py")
active_child="" active_at="" stop_code=0
request_stop() {
  (( stop_code )) || stop_code="$1"
  if [[ -n "$active_at" && "$(proc_start "$active_child")" == "$active_at" && "$(proc_parent "$active_child")" == "$$" ]]; then
    kill -TERM "$active_child" 2>/dev/null || true
  fi
}
watch_signals() {
  trap 'request_stop 143' TERM
  trap 'request_stop 130' INT
  trap 'request_stop 129' HUP
}
supervise() {
  (( ! stop_code )) || return "$stop_code"
  local code
  "${supervisor[@]}" "$@" <&0 & active_child=$!
  active_at="$(proc_start "$active_child")"
  (( ! stop_code )) || request_stop "$stop_code"
  while true; do
    wait "$active_child"; code=$?
    [[ -n "$active_at" && "$(proc_start "$active_child")" == "$active_at" ]] || break
  done
  active_child="" active_at=""
  (( ! stop_code )) || return "$stop_code"
  return "$code"
}

package_file="$dir/package" package_mark="$dir/package.live" pkg_pid="" pkg_name=""
package_live() {
  local probe at
  pkg_pid="" pkg_name=""
  [[ -f "$package_mark" ]] || return 1
  exec {probe}< "$package_mark" || return 1
  if flock -s -n "$probe"; then exec {probe}>&-; return 1; fi
  exec {probe}>&-
  { read -r pkg_pid at pkg_name < "$package_file"; } 2>/dev/null
  return 0
}
member=0
package_live && [[ "${GODOT_SLOT_PACKAGE:-}" == "$pkg_pid" ]] && member=1
if [[ -n "${GODOT_SLOT_DIR:-}" ]]; then lease_file="$dir/machine-lease.json"
else lease_file="${MUME_STORAGE:-$dir/../../../storage}/machine-lease.json"; fi
lease_line=""
lease_refuses() {
  [[ -e "$lease_file" ]] && (( ! member )) || return 1
  lease_line="$(python3 -B "$(dirname "$0")/machine_lease.py" check)"
  (( $? == 75 ))
}
if (( package_status )); then
  if package_live && (( ! member )); then echo "package $pkg_name runs (pid $pkg_pid): packages first"; exit 0; fi
  if lease_refuses; then echo "$lease_line"; exit 0; fi
  exit 1
fi
if [[ -n "$package_wait" ]]; then
  trap 'run_record ended' EXIT
  pw_us="$(to_us "$package_wait")"
  pw_began="${EPOCHREALTIME/[.,]/}"
  said=0
  while package_live && (( ! member )); do
    (( said )) || { echo "godot_slot.sh: package $pkg_name runs (pid $pkg_pid): waiting for its end, $package_wait s at most" >&2; said=1; run_record asked "--for=package $pkg_name"; }
    (( ${EPOCHREALTIME/[.,]/} - pw_began < pw_us )) || { echo "godot_slot.sh: package $pkg_name still runs after $package_wait s" >&2; exit 75; }
    sleep "${GODOT_SLOT_POLL:-2}"
  done
  said=0
  while lease_refuses; do
    (( said )) || { echo "godot_slot.sh: waiting, $package_wait s at most: $lease_line" >&2; said=1; run_record asked "--for=the machine, held for a package"; }
    (( ${EPOCHREALTIME/[.,]/} - pw_began < pw_us )) || { echo "godot_slot.sh: still after $package_wait s: $lease_line" >&2; exit 75; }
    sleep "${GODOT_SLOT_POLL:-2}"
  done
  (( $# )) || exit 0
fi
if [[ -n "$package" ]]; then
  package_owned=0
  package_cleanup() {
    (( ! package_owned )) || rm -f "$package_file"
    rm -f "$package_file.$$"
    run_record ended
  }
  trap package_cleanup EXIT
  watch_signals
  exec {package_lock}>> "$package_mark" || exit 1
  if ! flock -x -n "$package_lock"; then
    { read -r pkg_pid _ pkg_name < "$package_file"; } 2>/dev/null
    echo "godot_slot.sh: package ${pkg_name:-?} runs (pid ${pkg_pid:-?}); $package waits for its end" >&2
    run_record asked --kind=package "--name=$package" "--for=package ${pkg_name:-?}"
    supervise "" -- flock -x "$package_lock" || exit "$?"
  fi
  (( ! stop_code )) || exit "$stop_code"
  package_owned=1
  echo "$$ $(proc_start $$) $package" > "$package_file.$$" && mv "$package_file.$$" "$package_file" || exit 1
  run_record started --kind=package "--name=$package"
  lease_beat "$package"
  supervise "" -- env GODOT_SLOT_PACKAGE="$$" "$@" {package_lock}>&-
  code=$?
  if [[ -e "$lease_file" ]] && python3 -B "$(dirname "$0")/machine_lease.py" holds "$package"; then python3 -B "$(dirname "$0")/machine_lease.py" renew "$package"; fi
  exit "$code"
fi

# A live waiter of the package's own (a `queue/p` ticket whose process lives): outside jobs then take no new slot.
package_waiting() {
  local t pid at
  for t in "$dir"/queue/p[0-9]*; do
    { read -r pid at < "$t"; } 2>/dev/null || continue
    [[ -n "$pid" && -n "$at" && "$(born "$pid")" == "$at" ]] && return 0
  done
  return 1
}
machine_resolve GODOT_SLOT_PACKAGE_RESERVE; package_reserve="$machine_value"   # PERF.51 slot rule C: a machine key
[[ "$package_reserve" =~ ^[0-9]+$ ]] || package_reserve=2
beside=0
micros() { now="${EPOCHREALTIME/[.,]/}"; }
profile="" profile_at=-1000 profile_said=0 count_limit=2 budget_gb="" limit_why=""
effective() {
  count_limit="$(machine_slots)"
  if [[ "${GODOT_SLOTS:-}" =~ ^[0-9]+$ ]] && (( GODOT_SLOTS >= 1 && GODOT_SLOTS < count_limit )); then count_limit=$GODOT_SLOTS; fi
  player_reserve
  budget_gb="$(awk -v gb="$godot_gb" -v n="$count_limit" '/^MemTotal:/ { if (gb > 0) { fit = int($2 / (gb * 1048576)); fit = (fit < 1 ? 1 : fit); print (fit < n ? fit : n) * gb } }' "$meminfo" 2>/dev/null)"
  if (( SECONDS - profile_at >= 30 )); then
    profile_at=$SECONDS
    profile="$(power_profile)"
  fi
  limit_why=""
  if [[ "$profile" == performance ]]; then
    count_limit=1
    limit_why=", the power profile is performance: one Godot at a time"
    if (( ! profile_said && ! show_limit )); then
      profile_said=1
      echo "godot_slot.sh: the power profile is performance (the machine shut down twice under it, 2026-10-07): one Godot at a time; \`powerprofilesctl set balanced\` lifts this" >&2
    fi
  fi
}
if (( show_limit )); then effective; echo "$count_limit"; exit 0; fi

cap_us=0
if [[ "$cap" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then cap_us="$(to_us "$cap")"; fi
if (( cap_us > 0 && ! member )) && [[ "${GODOT_SLOT_UNCAPPED:-0}" != 1 ]]; then
  if [[ "$limit" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    limit_us="$(to_us "$limit")"
    if (( limit_us > cap_us )); then
      echo "godot_slot.sh: timeout $limit s capped at $cap s (GODOT_SLOT_TIMEOUT_MAX; a package's jobs and GODOT_SLOT_UNCAPPED=1 are exempt)" >&2
      limit="$cap"
    elif (( limit_us == 0 )); then
      limit="$cap"
    fi
  fi
fi

headless=0
for a in "$@"; do [[ "$a" == --headless ]] && { headless=1; break; }; done
command_key() {
  local words=() a previous="" key=""
  [[ -n "${GODOT_SLOT_KEY:-}" ]] && { echo "$GODOT_SLOT_KEY"; return; }
  for a in "$@"; do
    case "$previous|$a" in --script\|*|-s\|*) key="$a" ;; *\|--script=*) key="${a#--script=}" ;; *\|--import) [[ -n "$key" ]] || key="import" ;; esac
    [[ "$a" == -- ]] && break
    previous="$a"
  done
  if [[ -z "$key" ]]; then
    for a in "${@:1:4}"; do a="${a//[[:space:]]/_}"; words+=("${a:0:40}"); done
    key="${words[*]}"
  fi
  echo "$key"
}
what="$(command_key "$@")"
(( ! room )) || what="$room_key"
unset GODOT_SLOT_KEY
peaks_record="$dir/peaks.json"
charge_gb="$godot_gb"
if [[ "$godot_gb" != 0 ]] && (( ! exclusive )) && command -v python3 > /dev/null 2>&1; then
  charge_gb="$(python3 -I "$(dirname "$0")/../bake/shared/slot_charge.py" charge "$peaks_record" "$what" "$godot_gb" 2>/dev/null)"
  [[ "$charge_gb" =~ ^[0-9]+(\.[0-9]+)?$ ]] || charge_gb="$godot_gb"
fi
peak_file="$dir/queue/.peak.$$"
# The cores below the machine's top frequency, as a taskset list; nothing where they are all alike or cannot be read.
slow_cpus() {
  local c f top=0 list=""
  for c in /sys/devices/system/cpu/cpu[0-9]*; do
    { read -r f < "$c/cpufreq/cpuinfo_max_freq"; } 2>/dev/null || return 0
    (( f > top )) && top=$f
  done
  for c in /sys/devices/system/cpu/cpu[0-9]*; do
    read -r f < "$c/cpufreq/cpuinfo_max_freq"
    (( f < top )) && list+="${c##*cpu} "
  done
  [[ -n "$list" ]] && tr ' ' '\n' <<< "${list% }" | sort -n | paste -sd,
}
cpus="${GODOT_SLOT_CPUS:-}"
[[ -z "$cpus" ]] && (( headless )) && cpus="$(slow_cpus)"
[[ "$cpus" == all ]] && cpus=""
if [[ -n "$cpus" ]] && ! taskset -c "$cpus" true 2>/dev/null; then cpus=""; fi

# THE OOM KILLER TAKES A GODOT FIRST (2026-12-01: four capture Godots grew to ~7 GB each and the out-of-memory state wedged
# the test machine for 80 min). The command and every child run with oom_score_adj GODOT_SLOT_OOM_ADJ (500 unless set; 0
# leaves it as inherited), so when memory runs out the kernel kills a slot's job, not the desktop, the driver or a session.
# Raising one's own score needs no privilege; where `choom` (util-linux) is missing, nothing changes.
oom=()
oom_adj="${GODOT_SLOT_OOM_ADJ:-500}"
oom_own="$(cat /proc/self/oom_score_adj 2>/dev/null || echo 0)"
# Only ever raised: lowering it again would need privilege and make the command fail.
if [[ "$oom_adj" =~ ^[1-9][0-9]*$ && "$oom_own" =~ ^-?[0-9]+$ ]] && (( oom_adj <= 1000 && oom_adj > oom_own )) \
    && command -v choom > /dev/null 2>&1; then oom=(choom -n "$oom_adj" --); fi
run() {
  # A --headless run gets no display at all: Godot's own error alert (zenity) ignores --headless and put a dialog on
  # the user's screen on 2026-10-01 (a bare export template with no .pck). xvfb-run sets its own DISPLAY afterwards.
  local hide=() pin=()
  (( headless )) && hide=(env -u DISPLAY -u WAYLAND_DISPLAY)
  [[ -n "$cpus" ]] && pin=(taskset -c "$cpus")
  # A Godot binary called directly (not through run.sh) writes the game's user://logs/godot.log unless told
  # otherwise, and probes overwrote the user's live game log twice on 2026-10-01/02. Give it a log of its own.
  case "${1##*/}" in
    Godot*|linux_release*|linux_debug*|indemma_*.x86_64)
      local a given=0; for a in "$@"; do [[ "$a" == --log-file || "$a" == --log-file=* ]] && given=1; [[ "$a" == -- ]] && break; done
      if (( ! given )); then
        local dir="${INDEMMA_TOOL_LOGS:-$HOME/.local/share/indemma-tools/logs}"; mkdir -p "$dir"
        set -- "$1" --log-file "$dir/direct-$(date +%Y%m%d-%H%M%S)-$$.log" "${@:2}"
      fi ;;
  esac
  # FIX.827: in the machine's one work slice, and lowered while the user plays (tools/lib/machine.sh work_slice_prepare, work_priority).
  work_slice_prepare
  work_priority
  if [[ "$limit" == 0 ]]; then supervise "$peak_file" -- "${work_wrap[@]}" "${work_prio[@]}" "${hide[@]}" "${pin[@]}" "${oom[@]}" "$@"
  else supervise "$peak_file" -- "${work_wrap[@]}" "${work_prio[@]}" "${hide[@]}" "${pin[@]}" "${oom[@]}" timeout -k 30 "$limit" "$@"; fi
}
load_ok() { awk -v max="$max_load" '{ exit !(max == 0 || $1 < max) }' /proc/loadavg 2>/dev/null; }
mem_ok() { awk -v min="$min_mem_gb" '/^MemAvailable:/ { exit !($2 >= min * 1048576) }' "$meminfo" 2>/dev/null; }
# Fails while a zone is too hot, with the zone in $hot_why.
thermal_ok() {
  hot_why=""
  local type t top=-1000000 top_type=""
  while read -r type t; do
    [[ -n "$t" ]] || continue
    if (( t > top )); then top=$t; top_type="$type"; fi
    if [[ "$type" =~ ^SEN[1-6]$ ]] && (( sen_c > 0 && t > sen_c * 1000 )); then
      hot_why="hot: $type at $(( t / 1000 )) C, over $sen_c"
    fi
  done < <(thermal_zones "$thermal_dir")
  if (( hot_c > 0 && top > hot_c * 1000 )); then hot_why="hot: $top_type at $(( top / 1000 )) C, over $hot_c"; fi
  [[ -z "$hot_why" ]]
}
# The machine's stagger now, in $stagger: STAGGER (the environment's, else machine.conf's), else 0.
stagger_now() { stagger="$(machine_stagger)"; }
stagger_ok() {
  stagger_now
  (( stagger > 0 )) || return 0
  local last=0
  { read -r last < "$dir/last-start"; } 2>/dev/null
  [[ "$last" =~ ^[0-9]+$ ]] || last=0
  micros
  (( now - last >= stagger * 1000000 )) || return 1
  ! godot_young "$stagger"
}
# The kernel's start time of a process, which tells a pid from a later process given the same (proc_start, the lib).
born() { proc_start "$1"; }

user_exclusive=0
if (( exclusive && ! member && ! inside )); then
  { read -r git_dir; read -r git_common; } < <(git rev-parse --path-format=absolute --git-dir --git-common-dir 2>/dev/null || true)
  [[ -n "${git_dir:-}" && "$git_dir" == "${git_common:-}" ]] && user_exclusive=1
fi
ticket=""
yield=0
[[ "${GODOT_SLOT_YIELD:-0}" == 1 ]] && (( ! exclusive )) && yield=1
take_ticket() {
  local mark=""
  (( yield )) && mark=y
  (( member )) && mark=p
  (( user_exclusive )) && mark=u
  micros
  [[ -n "$ticket" ]] || ticket="$dir/queue/$mark$(printf '%016d%08d' "$now" "$$")"
  echo "$$ $(born $$)" > "$dir/queue/.new.$$" && mv "$dir/queue/.new.$$" "$ticket"
}
refused=0 starved=0 off_line=0 out_said=0 impossible=0 big_since=0
big_mark() { echo "$dir/queue/.big.${1##*/}"; }
note_too_big() {
  local mark
  [[ -n "$ticket" ]] || return 0
  mark="$(big_mark "$ticket")"
  (( big_since )) || big_since=$EPOCHSECONDS
  echo "$big_since $EPOCHSECONDS $charge_gb" > "$mark.new" && mv "$mark.new" "$mark"
}
forget_too_big() { [[ -z "$ticket" ]] || rm -f "$(big_mark "$ticket")" "$(big_mark "$ticket").new"; }
passable() {
  local since last gb
  { read -r since last gb < "$(big_mark "$1")"; } 2>/dev/null || return 1
  [[ "$since" =~ ^[0-9]+$ && "$last" =~ ^[0-9]+$ && "$gb" =~ ^[0-9]+(\.[0-9]+)?$ ]] || return 1
  (( EPOCHSECONDS - last <= pass_fresh && EPOCHSECONDS - since < pass_s )) || return 1
  awk -v own="$charge_gb" -v theirs="$gb" 'BEGIN { exit !(own < theirs) }'
}
ahead=0
look_ahead() {
  local t pid at
  ahead=0
  (( off_line )) || [[ -e "$ticket" ]] || take_ticket
  for t in "$dir"/queue/[0-9]* "$dir"/queue/y[0-9]* "$dir"/queue/p[0-9]* "$dir"/queue/u[0-9]*; do
    case "$user_exclusive:$member:$yield:${t##*/}" in
      1:*:*:u*) [[ "${t##*/}" < "${ticket##*/}" ]] || continue ;;
      1:*) continue ;;
      0:1:*:u*) ;;
      0:1:*:p*) [[ "${t##*/}" < "${ticket##*/}" ]] || continue ;;
      0:1:*) continue ;;
      0:0:*:u*) ;;
      0:0:*:p*) continue ;;
      0:0:0:y*) continue ;;
      0:0:1:[0-9]*) ;;
      *) [[ "${t##*/}" < "${ticket##*/}" ]] || continue
         (( member || yield || exclusive )) || ! passable "$t" || continue ;;
    esac
    { read -r pid at < "$t"; } 2>/dev/null || continue
    if [[ -n "$pid" && -n "$at" && "$(born "$pid")" == "$at" ]]; then ahead=$(( ahead + 1 )); else rm -f "$t"; fi
  done
}

# A package's waiter stops what blocks it: SIGTERM to a Light job whose command ran longer than the cap (not a package's, not uncapped) and to an
# --exclusive waiter that holds slots. Best effort (fuser and /proc); at most every 10 s.
last_hang_look=-100
stop_hangs() {
  (( member )) || return 0
  (( SECONDS - last_hang_look >= 10 )) || return 0
  last_hang_look=$SECONDS
  local pid args command_pid command_at age env reason target target_at wrapper_at what line child child_at children word argv child_argv seen=" "
  for pid in $(fuser "$dir"/slot.* 2>/dev/null); do
    pid="${pid//[^0-9]/}"
    [[ -n "$pid" && "$pid" != "$$" && "$seen" != *" $pid "* ]] || continue
    seen+="$pid "
    wrapper_at="$(born "$pid")"
    [[ -n "$wrapper_at" ]] || continue
    { mapfile -d '' -t argv < "/proc/$pid/cmdline"; } 2>/dev/null || continue
    [[ "${argv[1]:-}" == */godot_slot.sh || "${argv[1]:-}" == godot_slot.sh ]] || continue
    args="${argv[*]} "
    env="$(tr '\0' '\n' 2>/dev/null < "/proc/$pid/environ")"
    env=$'\n'"$env"$'\n'
    [[ "$env" == *$'\nGODOT_SLOT_PACKAGE='"$pkg_pid"$'\n'* || "$env" == *$'\nGODOT_SLOT_UNCAPPED=1\n'* ]] && continue
    children="$(pgrep -P "$pid")"
    command_pid="" command_at=""
    for child in $children; do
      child_at="$(born "$child")"
      [[ -n "$child_at" ]] || continue
      { mapfile -d '' -t child_argv < "/proc/$child/cmdline"; } 2>/dev/null || continue
      for word in "${child_argv[@]}"; do
        [[ "$word" == "$dir/queue/.peak.$pid" ]] && { command_pid="$child"; command_at="$child_at"; break 2; }
      done
    done
    age=""
    [[ -n "$command_pid" ]] && age="$(ps -o etimes= -p "$command_pid" 2>/dev/null | tr -d ' ')"
    reason=""
    if [[ "$args" == *--exclusive* && -z "$children" ]]; then reason="an --exclusive waiter holding slots"
    elif (( cap_us > 0 )) && [[ "$age" =~ ^[0-9]+$ ]] && (( age * 1000000 > cap_us )) && [[ -n "$command_pid" ]]; then reason="a job running ${age} s, over the ${cap} s cap"; fi
    [[ -n "$reason" ]] || continue
    target="${command_pid:-$pid}" target_at="${command_at:-$wrapper_at}"
    [[ "$(born "$pid")" == "$wrapper_at" && "$(born "$target")" == "$target_at" ]] || continue
    [[ -z "$command_pid" || "$(proc_parent "$command_pid")" == "$pid" ]] || continue
    kill -TERM "$target" 2>/dev/null || continue
    what="${args#*godot_slot.sh }"
    line="HANG: stopped pid $pid (${what:0:80}), $reason, for package $pkg_name ($(date +%H:%M))"
    echo "godot_slot.sh: $line" >&2
    printf '%(%Y-%m-%dT%H:%M:%S)T %s\n' -1 "$line" >> "$dir/runs.log" 2>/dev/null
    python3 -B "$(dirname "$0")/status.py" notify slots "$line" || true
  done
}

package_starved="$dir/package.starved"
starved_too_long() {
  local pid since last now_s=$EPOCHSECONDS
  (( member )) && ! compgen -G "$dir/pool.*" > /dev/null || return 1
  { read -r pid since last < "$package_starved"; } 2>/dev/null
  [[ "${pid:-}" == "$pkg_pid" && "${since:-}" =~ ^[0-9]+$ && "${last:-}" =~ ^[0-9]+$ ]] && (( now_s - last <= package_mem_wait )) || since=$now_s
  echo "$pkg_pid $since $now_s" > "$package_starved.$$" && mv "$package_starved.$$" "$package_starved"
  (( now_s - since >= package_mem_wait ))
}
held=() why="" hot_from=-1 hot_said=0 granted=-
release() { local i fd; for i in "${!held[@]}"; do fd="${held[$i]}"; exec {fd}>&-; done; held=(); }
admit_charges() {
  local charges=("$dir"/charge.*)
  if [[ -z "$budget_gb" ]] || (( exclusive )); then
    [[ -e "${charges[0]}" ]] || return 0
    python3 -I "$(dirname "$0")/../bake/shared/slot_charge.py" sweep "$dir"
    return
  fi
  python3 -I "$(dirname "$0")/../bake/shared/slot_charge.py" admit "$dir" "$charge_gb" "$budget_gb" "$reserve_gb" "$godot_gb" "$meminfo" "$@"
}
attempt() {
  local i fd lock busy=0 count=4 highest ok=1 first=1 room verdict busy_slots=()
  exec {lock}>> "$dir/start.lock"
  if ! flock -w 10 "$lock"; then exec {lock}>&-; why="another start is being decided"; return 1; fi
  effective
  (( count_limit > count )) && count=$count_limit
  for i in "$dir"/slot.*; do
    highest="${i##*.}"
    [[ "$highest" =~ ^[0-9]+$ ]] && (( highest + 1 > count )) && count=$(( highest + 1 ))
  done
  for (( i = 0; i < count; i++ )); do
    [[ -n "${held[$i]:-}" || " ${nested[*]:-} " == *" $i "* ]] && continue
    exec {fd}>> "$dir/slot.$i"
    if flock -n "$fd"; then held[$i]=$fd; else exec {fd}>&-; busy=$(( busy + 1 )); busy_slots+=("$i"); fi
  done
  if (( exclusive )); then
    if (( busy > 0 && ! inside )); then why="every slot is wanted, $busy still taken"; ok=0; fi
  else
    if (( busy >= count_limit )); then why="$busy of $count_limit slots taken$limit_why"; ok=0
    elif (( beside && busy >= count_limit - package_reserve )); then
      why="package $pkg_name runs: $busy of $count_limit slots taken, $package_reserve kept for it"; ok=0
    fi
  fi
  if (( ok )); then
    room="$(admit_charges "${busy_slots[@]}")"
    verdict=$?
    if (( verdict )) && [[ -z "$room" ]]; then
      if (( busy )); then why="$what: slot_charge.py gave no answer (exit $verdict)"; ok=0; fi
    elif (( verdict )); then
      why="$what: $room"; ok=0; refused=1
      (( verdict == 3 )) && impossible=1
      (( verdict == 4 )) && starved=1
    fi
  fi
  if (( ! exclusive )); then
    for i in "${!held[@]}"; do
      if (( first && ok )); then first=0; else fd="${held[$i]}"; exec {fd}>&-; unset "held[$i]"; fi
    done
  fi
  if (( ok )) && ! load_ok; then why="the load is over $max_load"; ok=0; fi
  if (( ok )) && ! mem_ok; then why="under $min_mem_gb GB of memory available"; ok=0; fi
  if (( ok )) && ! pressure_ok; then why="the memory pressure is over PRESSURE_MAX (/proc/pressure/memory some avg10)"; ok=0; fi
  if thermal_ok; then
    hot_from=-1
  else
    micros
    if (( busy > 0 )); then hot_from=-1
    elif (( hot_from < 0 )); then hot_from=$now
    fi
    if (( busy == 0 && now - hot_from >= hot_wait_us )); then
      if (( ok && ! hot_said )); then
        hot_said=1
        echo "godot_slot.sh: still $hot_why after $hot_wait s with no Godot in any slot; starting anyway" >&2
      fi
    elif (( ok )); then
      why="$hot_why"; ok=0
    fi
  fi
  if (( ok )) && ! stagger_ok; then why="stagger: another Godot started less than $stagger s ago"; ok=0; fi
  if (( ok )); then
    micros
    granted=$now
    echo "$now" > "$dir/last-start"
    if (( ! exclusive )); then
      for i in "${!held[@]}"; do echo "$$ $(born $$) $charge_gb" > "$dir/.charge.$i.$$" && mv -f "$dir/.charge.$i.$$" "$dir/charge.$i"; done
    fi
  else
    release
  fi
  exec {lock}>&-
  (( ok ))
}
record() {
  local code="$1"
  local peak_kb="" peak_mb=-
  { read -r peak_kb < "$peak_file"; } 2>/dev/null; rm -f "$peak_file"
  [[ "$peak_kb" =~ ^[0-9]+$ ]] && peak_mb=$(( (peak_kb + 512) / 1024 ))
  [[ "$peak_mb" =~ ^[0-9]+$ ]] && (( ! exclusive )) \
    && python3 -I "$(dirname "$0")/../bake/shared/slot_charge.py" note "$peaks_record" "$what" "$peak_mb" "$code" "$godot_gb" 2>/dev/null
  printf '%(%Y-%m-%dT%H:%M:%S)T waited=%s ran=%s code=%s peak=%s%s granted=%s wt=%s sha=%s cmd=%s\n' "$started_s" "$waited" "$ran" "$code" \
    "$peak_mb" "$( (( exclusive )) && echo ' exclusive=1')" "$granted" "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" \
    "$(git rev-parse --short HEAD 2>/dev/null || echo -)" "$what" >> "$dir/runs.log" 2>/dev/null
}
seconds_since() { micros; awk -v a="$1" -v b="$now" 'BEGIN { printf "%.1f", (b - a) / 1000000 }'; }

room_for() {
  local charges=("$dir"/charge.*) slots=() file needs verdict
  effective
  if [[ -n "$budget_gb" ]]; then
    for file in "${charges[@]}"; do [[ -e "$file" ]] && slots+=("${file##*.}"); done
    needs="$(awk -v a="$charge_gb" -v b="$min_mem_gb" 'BEGIN { print (a > b ? a : b) }')"
    why="$(python3 -I "$(dirname "$0")/../bake/shared/slot_charge.py" admit "$dir" "$needs" 1000000 "$reserve_gb" "$godot_gb" "$meminfo" "${slots[@]}")"
    verdict=$?
    case "$verdict" in
      0|1) [[ "$verdict" == 0 || -n "$why" ]] || { echo "slot_charge.py gave no answer"; return 2; } ;;
      3) echo "$what: $why"; return 3 ;;
      4) echo "$what: $why"; return 1 ;;
      *) echo "slot_charge.py gave no answer (exit $verdict)"; return 2 ;;
    esac
  elif ! mem_ok; then echo "under $min_mem_gb GB of memory available"; return 1; fi
  load_ok || { echo "the load is over $max_load"; return 1; }
  pressure_ok || { echo "the memory pressure is over PRESSURE_MAX"; return 1; }
  thermal_ok || { echo "$hot_why"; return 1; }
}
if (( room )); then room_for; exit; fi

note_refusal() {
  local lock why_line="${1//[$'\t\n']/ }"
  exec {lock}>> "$refusals.lock"
  flock -w 10 "$lock"
  { tail -n 49 "$refusals" 2>/dev/null; printf '%s\t%s\t%s\t%s\t%s\n' "$EPOCHSECONDS" "$(here_worktree)" "$charge_gb" "${what//[$'\t\n']/ }" "$why_line"; } > "$refusals.$$" \
    && mv -f "$refusals.$$" "$refusals"
  exec {lock}>&-
}

slot_wait_said=""
tell_slot_wait() {
  local text="a slot"
  if (( ahead > 0 )); then text="a slot, $ahead ahead"
  elif (( refused )); then text="memory"
  else
    case "$why" in
      package\ *) text="package $pkg_name" ;;
      "the load"*) text="a lower load" ;;
      *"of memory available"|"the memory pressure"*) text="memory" ;;
      hot*) text="the machine to cool down" ;;
      "every slot"*) text="all slots to be free" ;;
    esac
  fi
  [[ "$text" == "$slot_wait_said" ]] && return
  slot_wait_said="$text"
  run_record asked "--key=$what" "--folder=$dir" "--limit=$count_limit" "--for=$text"
}
micros
asked=$now
started_s=$EPOCHSECONDS
slot_cleanup() {
  forget_too_big
  rm -f "$ticket" "$dir/queue/.new.$$" "$peak_file"
  run_record ended
}
trap slot_cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP
(( inside )) || take_ticket
said=$SECONDS
while true; do
  if (( ! inside && ! user_exclusive )) && lease_refuses; then
    echo "godot_slot.sh: not started (neither pass nor failure): $lease_line" >&2
    note_refusal "$lease_line"
    waited="$(seconds_since "$asked")" ran=- code=75
    record "$code"
    exit 75
  fi
  ahead=0 why="" refused=0 starved=0
  if (( exclusive && ! member && ! inside && ! user_exclusive )) && [[ "${BAKE_LOCK_HELD:-}" != 1 && "${LANDING_QUEUE_HELD:-}" != 1 ]] && package_live; then
    [[ -z "$ticket" ]] || { rm -f "$ticket"; ticket=""; }
  else
    (( inside )) || look_ahead
  fi
  beside=0
  if (( ! member && ! inside && ! user_exclusive )) && [[ "${BAKE_LOCK_HELD:-}" != 1 && "${LANDING_QUEUE_HELD:-}" != 1 ]] && package_live; then
    if (( exclusive )); then why="package $pkg_name runs (pid $pkg_pid): packages first (an --exclusive job waits for its end)"
    elif package_waiting; then why="package $pkg_name runs (pid $pkg_pid): its own jobs wait for slots, they go first"
    else beside=1; fi
  fi
  if [[ "$why" == package\ * ]] && (( ! beside )); then :
  elif (( ahead == 0 )) && attempt; then break; fi
  if (( refused && ! starved && ! member && ! yield && ! exclusive )); then note_too_big; else forget_too_big; fi
  give_up=0
  if (( starved )); then
    (( out_said )) || echo "godot_slot.sh: waiting out of line for memory no slot's command holds: $why" >&2
    out_said=1
    rm -f "$ticket"
    big_since=0
    if starved_too_long; then give_up=1; fi
  fi
  off_line=$starved
  (( member )) && stop_hangs
  if (( impossible || give_up || ${EPOCHREALTIME/[.,]/} - asked >= wait_us )); then
    (( refused )) && why+="; $(python3 -I "$(dirname "$0")/../bake/shared/slot_charge.py" gave_up "$peaks_record" "$what" "$godot_gb")"
    if (( give_up )); then
      line="NO MEMORY: package $pkg_name's job was not started, other programs held the memory for $package_mem_wait s: $why"
      echo "godot_slot.sh: $line" >&2
      printf '%(%Y-%m-%dT%H:%M:%S)T %s\n' -1 "$line" >> "$dir/runs.log" 2>/dev/null
      python3 -B "$(dirname "$0")/status.py" notify slots "$line" || true
    elif (( impossible )); then echo "godot_slot.sh: not started: $why" >&2
    else
      why="no slot for ${wait_s} s ($ahead ahead; ${why:-waiting in line})"
      echo "godot_slot.sh: $why" >&2
    fi
    note_refusal "$why"
    waited="$(seconds_since "$asked")" ran=- code=75
    record "$code"
    exit 75
  fi
  if (( SECONDS - said >= 60 )); then
    said=$SECONDS
    if (( ahead > 0 )); then echo "godot_slot.sh: waiting, $ahead ahead$( (( yield )) && echo ' (yielding to every other waiter)') ($(( SECONDS )) s so far)" >&2
    else echo "godot_slot.sh: waiting, 0 ahead: $why ($(( SECONDS )) s so far)" >&2
    fi
  fi
  tell_slot_wait
  # The one wait on the whole machine's behalf; callers need no pgrep or sleep loops of their own.
  sleep "$poll"
done
forget_too_big
(( ! member || exclusive )) || rm -f "$package_starved"
rm -f "$ticket"
watch_signals
waited="$(seconds_since "$asked")"
started_s=$EPOCHSECONDS
micros
began=$now
slots=("${nested[@]}" "${!held[@]}")
export GODOT_SLOT_HELD="${slots[*]}"
printf -v GODOT_SLOT_COMMAND '%q' "$1"
export GODOT_SLOT_COMMAND
run_record started "--key=$what" "--folder=$dir" "--limit=$count_limit" "--slots=${slots[*]}"
[[ -z "${MACHINE_LEASE:-}" || ! -e "$lease_file" ]] || (( member )) || lease_beat "$MACHINE_LEASE"
run "$@"
code=$?
ran="$(seconds_since "$began")"
record "$code"
[[ -z "${MACHINE_LEASE:-}" ]] || lease_refuses || true
exit "$code"
