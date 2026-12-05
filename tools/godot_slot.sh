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
#   is strict: the first in line is waited for even where a later one could have started.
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
# - A MEMORY BUDGET (2026-11-07: the desktop ran out of 30 GB RAM and 29 GB swap with 12 slots, two quick gates, a bake
#   and captures together, and its GPU driver wedged). A Godot starts small and grows while it loads the map, to 3.5-5.6 GB
#   for a full map, so a check of the free memory at its start lets several start together and all grow past the machine.
#   The limit is therefore at most MemTotal / GODOT_SLOT_GB slots (machine.conf or the environment, GB one Godot may
#   grow to; 4.5 unless set, 0 turns it off), whatever GODOT_SLOTS says.
#
# - THE PLAYER'S GAME COMES FIRST (FIX.827; 2026-12-03 the user's game swapped to death beside a bake and test Godots). The limit
#   stays MemTotal / GODOT_SLOT_GB (the ceiling); beside a busy slot a new start also needs (MemAvailable -
#   PLAYER_RESERVE_GB) to hold another GODOT_SLOT_GB (a running bake's memory is in it), and nothing starts while
#   /proc/pressure/memory `some avg10` is over PRESSURE_MAX (GODOT_SLOT_PRESSURE names another file, for tests). The command
#   runs in the machine's one systemd user slice, indemma-work.slice (MemoryHigh = MemTotal - PLAYER_RESERVE_GB, CPUWeight and
#   IOWeight WORK_CPU_WEIGHT and WORK_IO_WEIGHT; WORK_SLICE=0, or no user systemd, runs it as before), and while the user's game
#   runs at PLAYER_NICE in the idle I/O class (tools/lib/machine.sh). All of these are machine.conf keys (tools/machine.sh).
# - A LIGHT JOB'S TIMEOUT IS CAPPED (2026-11-14: two off-screen capture Godots sat at 99% CPU for 60-80 min under long timeouts
#   and a package's exclusive step waited behind them). GODOT_SLOT_TIMEOUT above GODOT_SLOT_TIMEOUT_MAX (900; 0 for none),
#   or 0, runs for the cap, unless the caller is a package's own (GODOT_SLOT_PACKAGE) or sets GODOT_SLOT_UNCAPPED=1 (a release bake).
# - HANGS ARE STOPPED FOR A PACKAGE. While a package's own job waits for slots, every 10 s it looks at who holds them: a
#   godot_slot.sh job whose command has run longer than the cap (since it got its slot, not since it joined the line) that is
#   not a package's or uncapped, or an `--exclusive` waiter holding slots (an older
#   copy of this script does that) gets SIGTERM; each is a line `HANG: stopped ... for package NAME` in runs.log and in the
#   laptop channel (GODOT_SLOT_CHANNEL, else <storage>/laptop-channel/FROM-LAPTOP.md, when that file exists).
# - AN --EXCLUSIVE WAITER NEVER HOLDS SLOTS WHILE IT WAITS: it takes all of them in one look or none.
#   Nor, while a package is live and it is not the package's own, a place in line: it drops its ticket until the package ends
#   (a ticket at the head would stall every waiter behind it, the package's gate among them; 2026-11-29).
#
# As before: it waits while the 1-minute load average is above GODOT_SLOT_LOAD (machine.conf or the environment; 12 unless
# set, 0 turns it off; PERF.51 slot rule A) and while less than
# GODOT_SLOT_MEM_GB (6; 0 turns it off) is available (MemAvailable, at the start; the budget above covers the growth). The command runs at
# NICE (machine.conf; 0 unless set; PLAYER_NICE while the user plays) under a timeout (GODOT_SLOT_TIMEOUT, 900 s by default, 0 for none) and its exit code is returned; 124 means
# it was timed out, 75 that no slot came within GODOT_SLOT_WAIT seconds (7200 by default; 3600 until 2026-10-07).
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
package="" package_status=0 package_wait=""
while (( $# )); do
  case "$1" in
    --exclusive) exclusive=1; shift ;;
    --limit) show_limit=1; shift ;;
    --package=*) package="${1#--package=}"; shift ;;
    --package-status) package_status=1; shift ;;
    --package-wait) package_wait=7200; shift ;;
    --package-wait=*) package_wait="${1#--package-wait=}"; shift ;;
    *) break ;;
  esac
done
(( $# || show_limit || package_status )) || [[ -n "$package_wait" ]] || { echo "godot_slot.sh: give the command to run" >&2; exit 2; }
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
thermal_dir="${GODOT_SLOT_THERMAL_DIR:-/sys/class/thermal}"
if [[ -n "${GODOT_SLOT_DIR:-}" ]]; then
  dir="$GODOT_SLOT_DIR"
else
  dir="$(git rev-parse --git-common-dir 2>/dev/null || echo "${TMPDIR:-/tmp}")/godot-slots"
fi
mkdir -p "$dir/queue"
dir="$(cd "$dir" && pwd)"

# PACKAGES FIRST (the user, 2026-11-07: a landing package must not wait behind trials and light jobs). `--package=NAME
# COMMAND` runs COMMAND (a package runner: merge, bake, gate, land) without a slot of its own and writes
# `godot-slots/package` (pid, start time, NAME) while it runs; everything it starts carries GODOT_SLOT_PACKAGE=<its pid>.
# While a package is live, a waiter without that mark takes no slot (it waits, saying why) and the package's own waiters
# count only each other's tickets (`queue/p<time><pid>`); bake/release.sh refuses a --run outside the package (exit 75).
# `--package-status` prints the live package and exits 0 when one runs that the caller is not part of, else 1.
# `--package-wait[=S]` waits until no such package runs (S seconds at most, 7200 unless given; exit 75 then): what a tool does
# BEFORE it takes a lock of its own (tools/preview_bake.sh, tools/props_bake.sh), so that it never holds one while it waits.
# THE BAKE LOCK'S HOLDER GOES ON (2026-11-15): a job from outside the package that holds the bake lock (BAKE_LOCK_HELD=1,
# bake/release.sh: a preview bake that began before the package) still gets its slots. The package's own bake waits for that
# lock, so holding the bake back deadlocked the two: the preview held the lock and waited for a slot, the package held the
# slots and waited for the lock.
# LIGHT JOBS GO BESIDE THE PACKAGE (the user, 2026-11-17: "sessions should not wait like this, the bake should not be a stop
# the world blocker"; a 50 s test had waited 51 min behind packages run back to back). A package spends most of its ~40 min in
# its bake, which takes few slots. So an outside waiter that is not --exclusive may take a slot while a package is live, but
# only (a) while none of the package's own waiters is in line (its `queue/p` tickets: the package's gates take free slots
# first) and (b) up to the limit less GODOT_SLOT_PACKAGE_RESERVE slots (2 unless set; 0 lets it use all), which stay for the
# package. On a limit of 2 or less nothing outside starts, as before. Bakes outside the package (bake/release.sh,
# tools/preview_bake.sh, tools/props_bake.sh) and an outside --exclusive import still wait for its end.
# THE LANDING QUEUE'S HOLDER GOES ON (2026-11-16): likewise a job of the landing that holds the landing queue
# (LANDING_QUEUE_HELD=1, tools/land.sh). A package's land.sh waits in that queue, so holding the landing's import back
# deadlocked them for 40 min (feat/landscape-view and m1115ba).
package_file="$dir/package" pkg_pid="" pkg_name=""
package_live() {
  local at
  pkg_pid="" pkg_name=""
  { read -r pkg_pid at pkg_name < "$package_file"; } 2>/dev/null || return 1
  if [[ -n "$pkg_pid" && -n "$at" && "$(proc_start "$pkg_pid")" == "$at" ]]; then return 0; fi
  rm -f "$package_file"; pkg_pid="" pkg_name=""; return 1
}
member=0
package_live && [[ "${GODOT_SLOT_PACKAGE:-}" == "$pkg_pid" ]] && member=1
if (( package_status )); then
  if package_live && (( ! member )); then echo "package $pkg_name runs (pid $pkg_pid): packages first"; exit 0; fi
  exit 1
fi
if [[ -n "$package_wait" ]]; then
  said=0
  while package_live && (( ! member )); do
    (( said )) || { echo "godot_slot.sh: package $pkg_name runs (pid $pkg_pid): waiting for its end, $package_wait s at most" >&2; said=1; }
    (( SECONDS < package_wait )) || { echo "godot_slot.sh: package $pkg_name still runs after $package_wait s" >&2; exit 75; }
    sleep "${GODOT_SLOT_POLL:-2}"
  done
  (( $# )) || exit 0
fi
if [[ -n "$package" ]]; then
  # One package at a time: the next waits for the one before to end (tools/land_package.sh starts the next as it ends).
  waited_for=""
  while package_live && [[ "$pkg_pid" != "$$" ]]; do
    [[ "$waited_for" == "$pkg_pid" ]] || { echo "godot_slot.sh: package $pkg_name runs (pid $pkg_pid); $package waits for its end" >&2; waited_for="$pkg_pid"; }
    sleep "${GODOT_SLOT_POLL:-2}"
  done
  echo "$$ $(proc_start $$) $package" > "$package_file.$$" && mv "$package_file.$$" "$package_file"
  trap 'rm -f "$package_file"' EXIT
  GODOT_SLOT_PACKAGE=$$ "$@"
  exit $?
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
# The machine's limit for this caller now, in $eff; $limit_why says so when the power profile lowered it.
profile="" profile_at=-1000 profile_said=0 eff=2 limit_why=""
effective() {
  eff="$(machine_slots)"
  if [[ "${GODOT_SLOTS:-}" =~ ^[0-9]+$ ]] && (( GODOT_SLOTS >= 1 && GODOT_SLOTS < eff )); then eff=$GODOT_SLOTS; fi
  local by_mem
  machine_resolve PLAYER_RESERVE_GB; reserve_gb="$machine_value"
  by_mem="$(awk -v gb="$godot_gb" '/^MemTotal:/ { if (gb > 0) { n = int($2 / (gb * 1048576)); print (n < 1 ? 1 : n) } }' "$meminfo" 2>/dev/null)"
  memory_why=""
  if [[ "$by_mem" =~ ^[0-9]+$ ]] && (( by_mem < eff )); then eff=$by_mem; memory_why=", $godot_gb GB a Godot: $by_mem fit in memory"; fi
  if (( SECONDS - profile_at >= 30 )); then
    profile_at=$SECONDS
    profile="$(power_profile)"
  fi
  limit_why="$memory_why"
  if [[ "$profile" == performance ]]; then
    eff=1
    limit_why=", the power profile is performance: one Godot at a time"
    if (( ! profile_said && ! show_limit )); then
      profile_said=1
      echo "godot_slot.sh: the power profile is performance (the machine shut down twice under it, 2026-10-07): one Godot at a time; \`powerprofilesctl set balanced\` lifts this" >&2
    fi
  fi
}
if (( show_limit )); then effective; echo "$eff"; exit 0; fi

# A Light job's timeout is capped; a package's own jobs and GODOT_SLOT_UNCAPPED=1 (the release bake) are not.
if [[ "$cap" =~ ^[1-9][0-9]*$ ]] && (( ! member )) && [[ "${GODOT_SLOT_UNCAPPED:-0}" != 1 ]]; then
  if [[ "$limit" =~ ^[0-9]+$ ]] && (( limit > cap )); then
    echo "godot_slot.sh: timeout $limit s capped at $cap s (GODOT_SLOT_TIMEOUT_MAX; a package's jobs and GODOT_SLOT_UNCAPPED=1 are exempt)" >&2
    limit="$cap"
  elif [[ "$limit" == 0 ]]; then
    limit="$cap"
  fi
fi

headless=0
for a in "$@"; do [[ "$a" == --headless ]] && { headless=1; break; }; done
# PERF.51 slot rule B: a --headless Godot is charged HEADLESS_GB when the machine sets it (what runs.log's peak= column shows
# such runs take); an off-screen capture is not --headless and keeps GODOT_SLOT_GB.
if (( headless )) && [[ "$godot_gb" != 0 ]]; then
  machine_resolve HEADLESS_GB
  [[ -n "$machine_value" ]] && godot_gb="$machine_value"
fi
# PERF.51 slot rule B: the most memory the command held, in KB, into this file (tools/lib/peak_rss.py); record() writes it.
peak_file="$dir/queue/.peak.$$"
peak=()
command -v python3 > /dev/null 2>&1 && [[ -f "$(dirname "$0")/lib/peak_rss.py" ]] \
  && peak=(python3 -I "$(dirname "$0")/lib/peak_rss.py" "$peak_file" --)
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
  if [[ "$limit" == 0 ]]; then "${work_wrap[@]}" "${peak[@]}" "${work_prio[@]}" "${hide[@]}" "${pin[@]}" "${oom[@]}" "$@"
  else "${work_wrap[@]}" "${peak[@]}" "${work_prio[@]}" "${hide[@]}" "${pin[@]}" "${oom[@]}" timeout -k 30 "$limit" "$@"; fi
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

# Called from inside a slot (GODOT_SLOT_HELD names the slots this helper's caller runs in, and they are taken)?
nested=() inside=0
if (( exclusive )) && [[ "${GODOT_SLOT_HELD:-}" =~ ^[0-9]+(\ [0-9]+)*$ ]]; then
  inside=1
  for i in $GODOT_SLOT_HELD; do
    exec {fd}>> "$dir/slot.$i"
    flock -n "$fd" && inside=0
    exec {fd}>&-
  done
  (( inside )) && nested=($GODOT_SLOT_HELD)
fi

ticket=""
yield=0
[[ "${GODOT_SLOT_YIELD:-0}" == 1 ]] && (( ! exclusive )) && yield=1
take_ticket() {
  local mark=""
  (( yield )) && mark=y
  (( member )) && mark=p
  micros
  [[ -n "$ticket" ]] || ticket="$dir/queue/$mark$(printf '%016d%08d' "$now" "$$")"
  echo "$$ $(born $$)" > "$dir/queue/.new.$$" && mv "$dir/queue/.new.$$" "$ticket"
}
ahead=0
look_ahead() {
  local t pid at
  ahead=0
  [[ -e "$ticket" ]] || take_ticket
  for t in "$dir"/queue/[0-9]* "$dir"/queue/y[0-9]* "$dir"/queue/p[0-9]*; do
    # An ordinary waiter counts the ordinary tickets older than its own; a yielding one every ordinary ticket and
    # the yielding ones older than its own; a package's waiter only the package's tickets older than its own, and no
    # one else counts those (the others take no slot while the package is live).
    case "$member:$yield:${t##*/}" in
      1:*:p*) [[ "${t##*/}" < "${ticket##*/}" ]] || continue ;;
      1:*) continue ;;
      0:*:p*) continue ;;
      0:0:y*) continue ;;
      0:1:[0-9]*) ;;
      *) [[ "${t##*/}" < "${ticket##*/}" ]] || continue ;;
    esac
    { read -r pid at < "$t"; } 2>/dev/null || continue
    if [[ -n "$pid" && -n "$at" && "$(born "$pid")" == "$at" ]]; then ahead=$(( ahead + 1 )); else rm -f "$t"; fi
  done
}

# A package's waiter stops what blocks it: SIGTERM to a Light job whose command ran longer than the cap (not a package's, not uncapped) and to an
# --exclusive waiter that holds slots. Best effort (fuser and /proc); at most every 10 s.
last_hang_look=-100
channel_file() {
  [[ -n "${GODOT_SLOT_CHANNEL:-}" ]] && { echo "$GODOT_SLOT_CHANNEL"; return; }
  echo "$(python3 "$(dirname "$0")/store_paths.py" storage 2>/dev/null)/laptop-channel/FROM-LAPTOP.md"
}
stop_hangs() {
  (( member )) || return 0
  (( SECONDS - last_hang_look >= 10 )) || return 0
  last_hang_look=$SECONDS
  local pid args kids age env reason target channel seen=" "
  for pid in $(fuser "$dir"/slot.* 2>/dev/null); do
    pid="${pid//[^0-9]/}"
    [[ -n "$pid" && "$pid" != "$$" && "$seen" != *" $pid "* ]] || continue
    seen+="$pid "
    args="$(tr '\0' ' ' < "/proc/$pid/cmdline" 2>/dev/null)"
    [[ "$args" == *godot_slot.sh* ]] || continue
    env="$(tr '\0' '\n' < "/proc/$pid/environ" 2>/dev/null)"
    env=$'\n'"$env"$'\n'
    [[ "$env" == *$'\nGODOT_SLOT_PACKAGE='"$pkg_pid"$'\n'* || "$env" == *$'\nGODOT_SLOT_UNCAPPED=1\n'* ]] && continue
    # The job's age is its command's, the oldest child (started when the slot was taken), never the helper's own: the
    # helper started when it joined the line, so its age counts the wait too (2026-12-04: waited 3501.7 s + ran 36.9 s was
    # stopped as "running 3537 s" the moment it got its slot; Fable's exits3 review, R-hang).
    kids="$(pgrep -o -P "$pid")"
    age=""
    [[ -n "$kids" ]] && age="$(ps -o etimes= -p "$kids" 2>/dev/null | tr -d ' ')"
    reason=""
    if [[ "$args" == *--exclusive* && -z "$kids" ]]; then reason="an --exclusive waiter holding slots"
    elif [[ "$cap" =~ ^[1-9][0-9]*$ && "$age" =~ ^[0-9]+$ ]] && (( age > cap )) && [[ -n "$kids" ]]; then reason="a job running ${age} s, over the ${cap} s cap"; fi
    [[ -n "$reason" ]] || continue
    target="${kids:-$pid}"
    kill -TERM "$target" 2>/dev/null || continue
    what="${args#*godot_slot.sh }"
    line="HANG: stopped pid $pid (${what:0:80}), $reason, for package $pkg_name ($(date +%H:%M))"
    echo "godot_slot.sh: $line" >&2
    printf '%(%Y-%m-%dT%H:%M:%S)T %s\n' -1 "$line" >> "$dir/runs.log" 2>/dev/null
    channel="$(channel_file)"
    [[ -f "$channel" ]] && printf '\n%s\n' "$line" >> "$channel"
  done
}

held=() why="" hot_from=-1 hot_said=0
release() { local i fd; for i in "${!held[@]}"; do fd="${held[$i]}"; exec {fd}>&-; done; held=(); }
# One look by the first in line: 0 with the slot (or every slot) held, every gate passed and the start written down.
attempt() {
  local i fd lock busy=0 count=4 highest ok=1 first=1 room
  exec {lock}>> "$dir/start.lock"
  if ! flock -w 10 "$lock"; then exec {lock}>&-; why="another start is being decided"; return 1; fi
  effective
  (( eff > count )) && count=$eff
  for i in "$dir"/slot.*; do
    highest="${i##*.}"
    [[ "$highest" =~ ^[0-9]+$ ]] && (( highest + 1 > count )) && count=$(( highest + 1 ))
  done
  for (( i = 0; i < count; i++ )); do
    [[ -n "${held[$i]:-}" || " ${nested[*]:-} " == *" $i "* ]] && continue
    exec {fd}>> "$dir/slot.$i"
    if flock -n "$fd"; then held[$i]=$fd; else exec {fd}>&-; busy=$(( busy + 1 )); fi
  done
  if (( exclusive )); then
    if (( busy > 0 && ! inside )); then why="every slot is wanted, $busy still taken"; ok=0; fi
  else
    if (( busy >= eff )); then why="$busy of $eff slots taken$limit_why"; ok=0
    elif (( beside && busy >= eff - package_reserve )); then
      why="package $pkg_name runs: $busy of $eff slots taken, $package_reserve kept for it"; ok=0
    fi
    for i in "${!held[@]}"; do
      if (( first && ok )); then first=0; else fd="${held[$i]}"; exec {fd}>&-; unset "held[$i]"; fi
    done
  fi
  if (( ok )) && ! load_ok; then why="the load is over $max_load"; ok=0; fi
  if (( ok )) && ! mem_ok; then why="under $min_mem_gb GB of memory available"; ok=0; fi
  # FIX.827: from what is free now, not the whole RAM: beside a running Godot or bake, another starts only while it fits in
  # MemAvailable less the player's reserve, and none while the memory pressure is high. Into an empty set of slots one may
  # always start (the work slice's MemoryHigh holds it back from the player's memory).
  if (( ok && ! exclusive && busy > 0 )) && [[ "$godot_gb" != 0 ]]; then
    room="$(free_slots "$godot_gb")"
    if [[ "$room" =~ ^[0-9]+$ ]] && (( room < 1 )); then why="no room for another $godot_gb GB Godot beside the $reserve_gb GB kept for the player"; ok=0; fi
  fi
  if (( ok )) && ! pressure_ok; then why="the memory pressure is over PRESSURE_MAX (/proc/pressure/memory some avg10)"; ok=0; fi
  if thermal_ok; then
    hot_from=-1
  else
    # Hot with nothing in any slot: the heat is not ours, and waiting for ever would help nobody.
    if (( busy > 0 )); then hot_from=-1
    elif (( hot_from < 0 )); then hot_from=$SECONDS
    fi
    if (( busy == 0 && SECONDS - hot_from >= hot_wait )); then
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
    echo "$now" > "$dir/last-start"
  elif (( ! exclusive || ! inside )); then
    release   # a waiter holds nothing between two looks; an exclusive one too (from inside a slot it keeps the free ones)
  fi
  exec {lock}>&-
  (( ok ))
}
# One line for godot-slots/runs.log: $1 the exit code, $2 the seconds it ran (- when it never started).
record() {
  local words=() a previous="" what=""
  shift 2
  for a in "$@"; do
    case "$previous|$a" in --script\|*|-s\|*) what="$a" ;; *\|--script=*) what="${a#--script=}" ;; *\|--import) [[ -n "$what" ]] || what="import" ;; esac
    [[ "$a" == -- ]] && break
    previous="$a"
  done
  if [[ -z "$what" ]]; then
    for a in "${@:1:4}"; do a="${a//[[:space:]]/_}"; words+=("${a:0:40}"); done
    what="${words[*]}"
  fi
  local peak_kb="" peak_mb=-
  { read -r peak_kb < "$peak_file"; } 2>/dev/null; rm -f "$peak_file"
  [[ "$peak_kb" =~ ^[0-9]+$ ]] && peak_mb=$(( (peak_kb + 512) / 1024 ))
  printf '%(%Y-%m-%dT%H:%M:%S)T waited=%s ran=%s code=%s peak=%s%s wt=%s sha=%s cmd=%s\n' "$started_s" "$waited" "$ran" "$code" \
    "$peak_mb" "$( (( exclusive )) && echo ' exclusive=1')" "$(git rev-parse --show-toplevel 2>/dev/null || pwd)" \
    "$(git rev-parse --short HEAD 2>/dev/null || echo -)" "$what" >> "$dir/runs.log" 2>/dev/null
}
seconds_since() { micros; awk -v a="$1" -v b="$now" 'BEGIN { printf "%.1f", (b - a) / 1000000 }'; }

micros
asked=$now
started_s=$EPOCHSECONDS
(( inside )) || take_ticket
trap 'rm -f "$ticket" "$dir/queue/.new.$$"' EXIT
trap 'exit 143' TERM
trap 'exit 130' INT
trap 'exit 129' HUP
deadline=$(( SECONDS + wait_s ))
said=$SECONDS
while true; do
  ahead=0 why=""
  # An outside --exclusive waiter holds no place in line while a package is live (2026-11-29, 21:43-22:33: a fresh worktree's
  # first import took the head of the queue while s1129p ran; it waited for the package, the package's land.sh waited in the
  # landing queue behind a gate whose test waited behind that ticket: 50 min of nothing). Like a yielding waiter it drops its
  # ticket and takes a fresh one, at the back, when the package has ended. As the bake lock and landing queue rules of 11-15/16.
  if (( exclusive && ! member && ! inside )) && [[ "${BAKE_LOCK_HELD:-}" != 1 && "${LANDING_QUEUE_HELD:-}" != 1 ]] && package_live; then
    [[ -z "$ticket" ]] || { rm -f "$ticket"; ticket=""; }
  else
    (( inside )) || look_ahead
  fi
  beside=0
  if (( ! member && ! inside )) && [[ "${BAKE_LOCK_HELD:-}" != 1 && "${LANDING_QUEUE_HELD:-}" != 1 ]] && package_live; then
    if (( exclusive )); then why="package $pkg_name runs (pid $pkg_pid): packages first (an --exclusive job waits for its end)"
    elif package_waiting; then why="package $pkg_name runs (pid $pkg_pid): its own jobs wait for slots, they go first"
    else beside=1; fi
  fi
  if [[ "$why" == package\ * ]] && (( ! beside )); then :
  elif (( ahead == 0 )) && attempt; then break; fi
  (( member )) && stop_hangs
  if (( SECONDS >= deadline )); then
    echo "godot_slot.sh: no slot for ${wait_s} s ($ahead ahead; ${why:-waiting in line})" >&2
    waited="$(seconds_since "$asked")" ran=- code=75
    record "$code" "$ran" "$@"
    exit 75
  fi
  if (( SECONDS - said >= 60 )); then
    said=$SECONDS
    if (( ahead > 0 )); then echo "godot_slot.sh: waiting, $ahead ahead$( (( yield )) && echo ' (yielding to every other waiter)') ($(( SECONDS )) s so far)" >&2
    else echo "godot_slot.sh: waiting, 0 ahead: $why ($(( SECONDS )) s so far)" >&2
    fi
  fi
  # The one wait on the whole machine's behalf; callers need no pgrep or sleep loops of their own.
  sleep "$poll"
done
rm -f "$ticket"
trap - EXIT TERM INT HUP
waited="$(seconds_since "$asked")"
started_s=$EPOCHSECONDS
micros
began=$now
export GODOT_SLOT_HELD="${!held[*]}"
[[ -n "$GODOT_SLOT_HELD" ]] || unset GODOT_SLOT_HELD
run "$@"
code=$?
ran="$(seconds_since "$began")"
record "$code" "$ran" "$@"
exit "$code"
