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
#   ready_or_stop FILE       in a worktree: the import cache, the packs and the native libraries must be there, else run
#                            tools/worktree_setup.sh once, else exit 75 ("NOT READY", not a test failure)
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

machine_keys="GODOT_SLOTS GODOT_SLOT_GB DISK_FLOOR_GB GATE_JOBS STAGGER PYTHON_JOBS NICE SCRATCH BAKE_WORKERS BAKE_JOBS DEV_MODE GODOT_BIN BLENDER_BIN SCREEN CAPTURES ROLE TEST_HOST"
machine_default() {
  case "$1" in
    GODOT_SLOTS) echo 2 ;;
    STAGGER|NICE|DEV_MODE) echo 0 ;;
    SCREEN|CAPTURES) echo ask ;;
    ROLE) echo worker ;;
    PYTHON_JOBS) echo 6 ;;
    GODOT_SLOT_GB) echo 4.5 ;;
    DISK_FLOOR_GB) echo 40 ;;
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
    GODOT_SLOTS|PYTHON_JOBS) [[ "$2" =~ ^[1-9][0-9]*$ ]] ;;
    GATE_JOBS|BAKE_WORKERS|BAKE_JOBS) [[ -z "$2" || "$2" =~ ^[1-9][0-9]*$ ]] ;;
    STAGGER|NICE) [[ "$2" =~ ^[0-9]+$ ]] ;;
    GODOT_SLOT_GB) [[ "$2" =~ ^[0-9]+(\.[0-9]+)?$ ]] ;;
    DISK_FLOOR_GB) [[ "$2" =~ ^[0-9]+$ ]] ;;
    DEV_MODE) [[ "$2" == 0 || "$2" == 1 ]] ;;
    SCREEN|CAPTURES) [[ "$2" == ask || "$2" == ok ]] ;;
    ROLE) [[ "$2" == integrator || "$2" == worker ]] ;;
    *) true ;;
  esac
}
machine_resolve() {
  local v=""
  [[ "$1" == GODOT_SLOTS ]] || v="${!1-}"
  if [[ -n "$v" ]] && machine_valid "$1" "$v"; then machine_value="$v" machine_from="environment"; return; fi
  v="$(conf_get "$1")"
  if [[ -n "$v" ]] && machine_valid "$1" "$v"; then machine_value="$v" machine_from="$(conf_file)"; return; fi
  machine_value="$(machine_default "$1")" machine_from="default"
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

proc_start() {
  local s
  { s="$(< "/proc/$1/stat")"; } 2>/dev/null || return 0
  s="${s##*) }"
  set -- $s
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
ready_or_stop() {
  [[ -z "${WORKTREE_READY_SKIP:-}" && -x tools/worktree_setup.sh ]] || return 0
  tools/worktree_setup.sh --check > "$1" 2>&1 && return 0
  echo "quick_gate: $(cat "$1"); running tools/worktree_setup.sh once"
  tools/worktree_setup.sh > "$1.setup" 2>&1
  tools/worktree_setup.sh --check > "$1" 2>&1 && return 0
  echo "quick_gate: NOT READY (not a test failure): $(cat "$1")" >&2
  exit 75
}
