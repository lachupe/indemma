# tools/lib/machine.sh: the helpers the gate, landing and probe scripts share (AGT.7, FEAT.135), written once and
# SOURCED (`source "$(dirname "$0")/lib/machine.sh"`; tools/machine.sh does, and adds the machine's settings). Sourcing
# defines functions and nothing else: no file is read, written or made until a function is called.
#
#   conf_path                the machine's settings file: MUME_MACHINE_CONF, else `<git common dir>/machine.conf`
#   conf_get KEY             the file's value of KEY (shell KEY=value lines, `#` comments, quotes trimmed), read anew;
#                            empty when the file or the key is missing. The ONE parser: store_paths.py reads
#                            `tools/machine.sh --export` instead of parsing the file itself.
#   machine_default KEY      the default of a setting (the one safe on a laptop)
#   machine_resolve KEY      the value and its source in $machine_value and $machine_from: the environment's, else the
#                            file's, else the default (GODOT_SLOTS never takes the environment: it may only lower the
#                            limit for one caller, see tools/godot_slot.sh)
#   machine_export           every setting, `KEY=value` lines, resolved; `tools/machine.sh --export` prints it
#   engine_path              the Godot executable: GODOT_BIN (environment, else machine.conf), else the one default
#   test_host                the ssh name of the test machine, for the tools that reach it from another one
#                            (remote_gate.sh, verify_tickets.py, mapedit_batch.py; `tools/machine.sh --test-host` prints it):
#                            TEST_HOST (environment, else machine.conf), else `arch`, the one fallback (orga review 9)
#   require_integrator TOOL  exit 5 with a clear message unless ROLE (environment, else machine.conf) is integrator: the
#                            landing commands land.sh and land_package.sh call it (AGENTS.md "Integrate", orga review 1)
#   proc_start PID           the kernel's start time of a process (field 22 of /proc/PID/stat), which tells a live pid
#                            from a reused one; the comm may hold spaces and parentheses; empty when it is gone
#   hottest_zone [DIR]       "TYPE MILLIDEGREES" of the hottest thermal zone (DIR: /sys/class/thermal, or
#                            GODOT_SLOT_THERMAL_DIR); nothing where none can be read. thermal_zones prints all of them
#   power_profile            `powerprofilesctl get`, or nothing
#   godot_count              the Godot processes running now (comm Godot*/godot*, any version, not godot_slot.sh);
#                            godot_young S: one younger than S seconds runs; proc_parent PID: its parent
#   work_slice_prepare       FIX.827: sets $work_wrap, the words that run a command in the machine's one work slice
#                            (`systemd-run --user --scope ... --slice=indemma-work.slice`), after setting the slice's MemoryHigh
#                            (MemTotal less player_reserve), CPUWeight and IOWeight; empty where WORK_SLICE is 0, the caller is
#                            in the slice already (its limits are set anew all the same), or the machine has no user systemd (said once a boot)
#   player_playing           succeeds while the user's game runs: a Godot (or an exported game) that is not headless, runs
#                            no --script and was not started through the slots (no GODOT_SLOT_HELD); GODOT_SLOT_PLAYER=1|0, or
#                            a file that holds 1 or 0, says so instead (tests). An open launcher or editor counts, and so does a
#                            game that hangs, until its process is gone
#   player_reserve           the GB kept free for the player now, in $reserve_gb: PLAYER_RESERVE_GB while player_playing, else 0
#   work_priority            sets $work_prio, the words that lower a command while the user plays: `nice -n PLAYER_NICE
#                            ionice -c 3` (never below NICE), else `nice -n NICE`
#   pressure_ok              fails while the memory pressure (`some avg10` of GODOT_SLOT_PRESSURE, else /proc/pressure/memory)
#                            is over PRESSURE_MAX percent; no file or PRESSURE_MAX 0: no gate
#   run_record STATE ...     tells the machine's list of runs what this script does (FEAT.741, tools/status_run_records.py: asked --for=TEXT,
#                            started, ended; --kind=, --name=, --branch=): 2 s at most, and never a failure
#   ready_or_stop FILE [WHO] in a worktree: the import cache, the packs and the native libraries must be there, else run
#                            tools/worktree_setup.sh once, else exit 5 ("NOT READY", not a test failure)
machine_lib_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# The settings file of this process: machine.sh sets machine_conf_file once; else it is looked for. (An exported
# MACHINE_CONF of a parent shell is never trusted: a child with another MUME_MACHINE_CONF must read its own.)
conf_file() {
  if [[ -n "${machine_conf_file+x}" ]]; then echo "$machine_conf_file"; else conf_path; fi
}
conf_path() {
  if [[ -n "${MUME_MACHINE_CONF:-}" ]]; then echo "$MUME_MACHINE_CONF"; return; fi
  local common
  common="$(git -C "$machine_lib_root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
  [[ -n "$common" ]] && echo "$common/machine.conf"
  return 0
}
conf_get() {
  local file; file="$(conf_file)"
  [[ -n "$file" && -f "$file" ]] || return 0
  awk -v k="$1" '/^[ \t]*#/ { next } { i = index($0, "="); if (i && substr($0, 1, i - 1) ~ "^[ \t]*" k "[ \t]*$") v = substr($0, i + 1) }
    END { gsub(/^[ \t"\047]+|[ \t"\047]+$/, "", v); print v }' "$file"
}

machine_keys="GODOT_SLOTS GODOT_SLOT_GB GODOT_SLOT_LOAD GODOT_SLOT_PACKAGE_RESERVE PLAYER_RESERVE_GB PRESSURE_MAX WORK_SLICE WORK_CPU_WEIGHT WORK_IO_WEIGHT PLAYER_NICE DISK_FLOOR_GB VERIFY_TIMEOUT GATE_JOBS GATE_TOKENS STAGGER PYTHON_JOBS NICE SCRATCH BAKE_WORKERS BAKE_JOBS BAKE_STEPS DEV_MODE GODOT_BIN BLENDER_BIN SCREEN CAPTURES FAR_TILES ROLE TEST_HOST REHEARSAL_KEEPS"
machine_default() {
  case "$1" in
    GODOT_SLOTS) echo 2 ;;
    STAGGER|NICE|DEV_MODE) echo 0 ;;
    SCREEN|CAPTURES) echo ask ;;
    FAR_TILES) echo off ;;
    ROLE) echo worker ;;
    PYTHON_JOBS) echo 6 ;;
    REHEARSAL_KEEPS) echo 4 ;;
    GATE_TOKENS) echo 3 ;;
    GODOT_SLOT_GB) echo 4.5 ;;
    GODOT_SLOT_LOAD) echo 12 ;;
    GODOT_SLOT_PACKAGE_RESERVE) echo 2 ;;
    PLAYER_RESERVE_GB) echo 8 ;;
    PRESSURE_MAX) echo 10 ;;
    WORK_SLICE|BAKE_STEPS) echo 1 ;;
    WORK_CPU_WEIGHT|WORK_IO_WEIGHT) echo 20 ;;
    PLAYER_NICE) echo 15 ;;
    DISK_FLOOR_GB) echo 40 ;;
    VERIFY_TIMEOUT) echo 600 ;;
    SCRATCH)
      # A caller's TMPDIR other than /tmp; else the storage beside the checkout, never /tmp (a RAM tmpfs).
      if [[ -n "${TMPDIR:-}" && "${TMPDIR%/}" != /tmp ]]; then echo "$TMPDIR"
      else
        local common; common="$(git -C "$machine_lib_root" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
        echo "$(dirname "$(dirname "${common:-$machine_lib_root/.git}")")/storage/tmp"
      fi ;;
    GODOT_BIN) echo "$HOME/.local/share/godot-4.7.2/Godot_v4.7.2-stable_linux.x86_64" ;;
    BLENDER_BIN) echo "$HOME/opt/blender/blender" ;;
    *) echo "" ;;
  esac
}
# A value the setting may hold, else its default.
machine_valid() {
  case "$1" in
    GODOT_SLOTS|PYTHON_JOBS|GATE_TOKENS|REHEARSAL_KEEPS|BAKE_STEPS) [[ "$2" =~ ^[1-9][0-9]*$ ]] ;;
    GATE_JOBS|BAKE_WORKERS|BAKE_JOBS) [[ -z "$2" || "$2" =~ ^[1-9][0-9]*$ ]] ;;
    STAGGER|NICE) [[ "$2" =~ ^[0-9]+$ ]] ;;
    PLAYER_NICE) [[ "$2" =~ ^[0-9]+$ ]] && (( $2 <= 19 )) ;;
    PLAYER_RESERVE_GB|PRESSURE_MAX) [[ "$2" =~ ^[0-9]+(\.[0-9]+)?$ ]] ;;
    WORK_SLICE) [[ "$2" == 0 || "$2" == 1 ]] ;;
    WORK_CPU_WEIGHT|WORK_IO_WEIGHT) [[ "$2" =~ ^[1-9][0-9]*$ ]] && (( $2 <= 10000 )) ;;
    GODOT_SLOT_GB) [[ "$2" =~ ^[0-9]+(\.[0-9]+)?$ ]] ;;
    GODOT_SLOT_LOAD) [[ "$2" =~ ^[0-9]+(\.[0-9]+)?$ ]] ;;
    GODOT_SLOT_PACKAGE_RESERVE) [[ "$2" =~ ^[0-9]+$ ]] ;;
    DISK_FLOOR_GB) [[ "$2" =~ ^[0-9]+$ ]] ;;
    VERIFY_TIMEOUT) [[ "$2" =~ ^[1-9][0-9]*$ ]] ;;
    DEV_MODE) [[ "$2" == 0 || "$2" == 1 ]] ;;
    SCREEN|CAPTURES) [[ "$2" == ask || "$2" == ok ]] ;;
    FAR_TILES) [[ "$2" == on || "$2" == off ]] ;;
    ROLE) [[ "$2" == integrator || "$2" == worker ]] ;;
    *) true ;;
  esac
}
scratch_slug() {
  local raw="${1:-}" fallback="${2:-default}" clean
  clean="$(printf '%s' "$raw" | sed -E 's/[^A-Za-z0-9._-]+/-/g; s/^[.-]+//; s/[.-]+$//')"
  echo "${clean:-$fallback}"
}
scratch_agent() {
  local raw="${INDEMMA_AGENT:-${INDEMMA_HARNESS:-}}"
  if [[ -z "$raw" ]]; then
    if [[ -n "${CLAUDECODE:-}" ]]; then raw="claude"
    elif [[ -n "${CODEX_THREAD_ID:-}${CODEX_SANDBOX:-}" ]]; then raw="codex"
    elif [[ -n "${ANTIGRAVITY_CLI_ALIAS:-}${ANTIGRAVITY_EDITOR_APP_ROOT:-}" ]]; then raw="antigravity"
    else raw="manual"; fi
  fi
  scratch_slug "$raw" "manual"
}
scratch_session() {
  local raw="${INDEMMA_SESSION_NAME:-${INDEMMA_SESSION_ID:-}}"
  if [[ -z "$raw" ]]; then
    raw="$(basename "$machine_lib_root")"
  fi
  scratch_slug "$raw" "default"
}
scratch_ticket() {
  local raw="${INDEMMA_TICKET:-}" branch=""
  if [[ -z "$raw" ]]; then
    branch="$(git -C "$machine_lib_root" symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
    if [[ "$branch" =~ (^|[^A-Za-z])(FIX|FEAT|PERF|MAPEDIT|fix|feat|perf|mapedit)[./_-]([0-9]+)([^0-9]|$) ||
          "$branch" =~ (^|[^A-Za-z])(BAKE|bake)[./_-]([1-9][0-9][0-9])([^0-9]|$) ]]; then
      raw="${BASH_REMATCH[2]^^}.${BASH_REMATCH[3]}"
    elif [[ -n "$branch" ]]; then
      raw="$branch"
    fi
  fi
  scratch_slug "$raw" "general"
}
scratch_root() {
  local base
  base="$(conf_get SCRATCH)"
  [[ -n "$base" ]] || base="$(machine_default SCRATCH)"
  echo "${base%/}"
}
scratch_scoped_path() {
  local base="${1%/}"
  echo "$base/$(scratch_agent)/$(scratch_session)/$(scratch_ticket)"
}
machine_resolve() {
  local v=""
  [[ "$1" == GODOT_SLOTS ]] || v="${!1-}"
  if [[ -n "$v" ]] && machine_valid "$1" "$v"; then machine_value="$v" machine_from="environment"; return; fi
  v="$(conf_get "$1")"
  if [[ -n "$v" ]] && machine_valid "$1" "$v"; then
    if [[ "$1" == SCRATCH ]]; then v="$(scratch_scoped_path "$v")"; fi
    machine_value="$v" machine_from="$(conf_file)"
    return
  fi
  v="$(machine_default "$1")"
  if [[ "$1" == SCRATCH ]]; then v="$(scratch_scoped_path "$v")"; fi
  machine_value="$v" machine_from="default"
}
machine_export() {
  local key
  for key in $machine_keys; do machine_resolve "$key"; printf '%s=%s\n' "$key" "$machine_value"; done
}
engine_path() { machine_resolve GODOT_BIN; echo "$machine_value"; }
blender_path() { machine_resolve BLENDER_BIN; echo "$machine_value"; }
test_host() { machine_resolve TEST_HOST; echo "${machine_value:-arch}"; }
require_integrator() {
  machine_resolve ROLE
  [[ "$machine_value" == integrator ]] && return 0
  echo "$1: REFUSED: this machine's ROLE is '$machine_value' ($machine_from), not integrator: only the designated integrator lands" >&2
  echo "$1: (AGENTS.md \"Integrate\"); hand the branch over as \"PLEASE LAND BRANCH @ SHA\" instead. The coordinator's test machine sets" >&2
  echo "$1: ROLE=integrator in its machine.conf (tools/machine.sh --show)." >&2
  exit 5
}

run_record() {
  timeout -k 1 2 python3 -I -S "$machine_lib_root/tools/status_run_records.py" "$@" "--pid=$$" < /dev/null > /dev/null 2>&1 || true
}
lease_beat() {
  (
    for fd in "/proc/$BASHPID/fd/"*; do
      fd="${fd##*/}"
      (( fd <= 2 || fd == 255 )) || exec {fd}>&-
    done
    exec python3 -B "$machine_lib_root/tools/machine_lease.py" beat "$1" "$$"
  ) < /dev/null > /dev/null 2>&1 &
}
proc_start() {
  local s
  { s="$(< "/proc/$1/stat")"; } 2>/dev/null || return 0
  s="${s##*) }"
  set -- $s
  [[ "${1:-}" == Z || "${1:-}" == X ]] && return 0
  echo "${20}"
}
thermal_zones() {
  local dir="${1:-${GODOT_SLOT_THERMAL_DIR:-/sys/class/thermal}}" z t type
  for z in "$dir"/thermal_zone*; do
    { read -r t < "$z/temp"; } 2>/dev/null || continue
    [[ "$t" =~ ^-?[0-9]+$ ]] || continue
    type=""
    { read -r type < "$z/type"; } 2>/dev/null
    type="${type// /_}"
    echo "${type:-?} $t"
  done
}
hottest_zone() { thermal_zones "$@" | sort -k2,2 -n -r | head -n 1; }
power_profile() { command -v powerprofilesctl > /dev/null 2>&1 && powerprofilesctl get 2>/dev/null; return 0; }
# A Godot is a process whose comm starts with Godot or godot, but not tools/godot_slot.sh itself (a waiter is no engine).
godot_count() {
  ps -eo comm= 2>/dev/null | awk '/^[Gg]odot/ && !/^godot_slot/ { n++ } END { print n + 0 }'
}
# godot_young SECONDS: succeeds when a Godot younger than that is running (tools/godot_slot.sh's stagger).
godot_young() {
  ps -eo etimes=,comm= 2>/dev/null | awk -v s="$1" '$2 ~ /^[Gg]odot/ && $2 !~ /^godot_slot/ && $1 < s { young = 1 } END { exit !young }'
}
# proc_parent PID: the parent's pid (field 4 of /proc/PID/stat), read past a comm that holds spaces or parentheses.
proc_parent() {
  local s
  { s="$(< "/proc/$1/stat")"; } 2>/dev/null || return 0
  s="${s##*) }"
  set -- $s
  echo "$2"
}
# THE PLAYER'S GAME IS THE PROTECTED PROCESS (FIX.827; 2026-12-03 the user's game swapped to death on the test machine beside a
# bake and test Godots): tests, gates and bakes yield memory, CPU and disk to it, never the other way round.
work_slice_name=indemma-work.slice
work_wrap=()
work_slice_prepare() {
  work_wrap=()
  machine_resolve WORK_SLICE; [[ "$machine_value" == 1 ]] || return 0
  local total cpu io high inside=0 reserve_gb
  grep -q "/$work_slice_name/" "${GODOT_SLOT_CGROUP:-/proc/self/cgroup}" 2>/dev/null && inside=1
  total="$(awk '/^MemTotal:/ { print $2 }' "${GODOT_SLOT_MEMINFO:-/proc/meminfo}" 2>/dev/null)"
  player_reserve
  machine_resolve WORK_CPU_WEIGHT; cpu="$machine_value"
  machine_resolve WORK_IO_WEIGHT; io="$machine_value"
  high="$(awk -v t="${total:-0}" -v r="$reserve_gb" 'BEGIN { h = int(t - r * 1048576); print (h > 1048576 ? h : 1048576) }')"
  if command -v systemd-run > /dev/null 2>&1 && command -v systemctl > /dev/null 2>&1 && [[ "${total:-0}" =~ ^[0-9]+$ ]] && (( total > 0 )) \
      && systemctl --user set-property --runtime "$work_slice_name" "MemoryHigh=${high}K" "CPUWeight=$cpu" "IOWeight=$io" > /dev/null 2>&1; then
    (( inside )) || work_wrap=(systemd-run --user --scope --quiet --collect "--slice=$work_slice_name" --)
    return 0
  fi
  (( inside )) && return 0
  local said="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/indemma-work-slice.said"
  if [[ ! -e "$said" ]]; then
    : > "$said" 2>/dev/null
    echo "machine: no user systemd here (systemd-run --user, systemctl --user set-property): work runs outside $work_slice_name, as before FIX.827" >&2
  fi
}
player_playing() {
  local p comm args said="${GODOT_SLOT_PLAYER:-}"
  [[ "$said" == /* ]] && { read -r said < "$said"; } 2>/dev/null
  case "$said" in 1) return 0 ;; 0) return 1 ;; esac
  for p in /proc/[0-9]*; do
    [[ -O "$p" ]] || continue
    { comm="$(< "$p/comm")"; } 2>/dev/null || continue
    case "$comm" in godot_slot*) continue ;; Godot*|godot*|indemma_*) ;; *) continue ;; esac
    args="$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)" || continue
    [[ -n "$args" ]] || continue
    [[ " $args " == *" --headless "* || " $args " == *" --script "* ]] && continue
    grep -q '^GODOT_SLOT_HELD=' <(tr '\0' '\n' < "$p/environ" 2>/dev/null) && continue
    return 0
  done
  return 1
}
player_reserve() {
  reserve_gb=0
  player_playing || return 0
  machine_resolve PLAYER_RESERVE_GB; reserve_gb="$machine_value"
}
work_priority() {
  local base n
  machine_resolve NICE; base="$machine_value"
  work_prio=(nice -n "$base")
  player_playing || return 0
  machine_resolve PLAYER_NICE; n="$machine_value"
  (( n < base )) && n=$base
  work_prio=(nice -n "$n")
  command -v ionice > /dev/null 2>&1 && work_prio+=(ionice -c 3)
  return 0
}
pressure_ok() {
  machine_resolve PRESSURE_MAX
  local file="${GODOT_SLOT_PRESSURE:-/proc/pressure/memory}"
  [[ -r "$file" ]] || return 0
  awk -v max="$machine_value" '$1 == "some" { for (i = 2; i <= NF; i++) if ($i ~ /^avg10=/) { v = substr($i, 7) + 0 } }
    END { exit !(max == 0 || v <= max) }' "$file"
}
ready_or_stop() {
  local who="${2:-quick_gate}"
  [[ -z "${WORKTREE_READY_SKIP:-}" && -x tools/worktree_setup.sh ]] || return 0
  tools/worktree_setup.sh --check > "$1" 2>&1 && return 0
  echo "$who: $(cat "$1"); running tools/worktree_setup.sh once"
  tools/worktree_setup.sh > "$1.setup" 2>&1
  tools/worktree_setup.sh --check > "$1" 2>&1 && return 0
  echo "$who: NOT READY (not a test failure): $(cat "$1")" >&2
  exit 5
}
