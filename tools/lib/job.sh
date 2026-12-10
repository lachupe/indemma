# shellcheck shell=bash
# Job records: how a long job says "I run" and "I ended", so that nobody waits for it with pgrep (2026-11-15: waiters whose
# `pgrep -f` matched their own command line hung for hours; others polled for a DONE line that a killed job never wrote).
# A record is two small files in <storage>/jobs (JOBS_DIR names another folder, for tests):
#   NAME.job     one line `PID START BEGAN LOG WHAT...`: the job's pid, its kernel start time (tools/lib/machine.sh proc_start,
#                which tells it from a later process given the same pid), the epoch second it began, its log (- for none)
#   NAME.status  one line `DONE CODE ENDED`, written when the job ends, however it ends short of SIGKILL
#   NAME.host    one line `HOST PIDNS`: where the pid means something (uname -n, readlink /proc/self/ns/pid)
#   NAME.who     one line `SESSION FOLDER`: the session that sent the job (CLAUDE_CODE_SESSION_ID, - for none) and the folder it
#                started in (its branch names the tickets); the status board reads it (tools/status.py jobs_here)
# No status and no live pid means the job died: tools/wait_for.sh says FAILED at once, where a DONE-line poll waited for ever.
#   job_record NAME [LOG] [WHAT...]   record this shell as job NAME and write its status when it exits (an EXIT trap: a script
#                                     with a trap of its own calls job_begin, and job_end "$?" first thing in its trap)
#   job_begin NAME [LOG] [WHAT...]    the record alone;  job_end CODE  the status alone
#   job_state NAME                    prints `RUNNING pid`, `DONE code`, `DIED pid` or `NONE`
# The scripts that record themselves: land_package.sh (package-NAME), preview_bake.sh (preview-WORKTREE), props_bake.sh
# (props-WORKTREE); anything else through tools/job.sh run|start NAME -- COMMAND.
job_lib_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
declare -F proc_start > /dev/null || source "$job_lib_root/tools/lib/machine.sh"
job_dir() {
  if [[ -n "${JOBS_DIR:-}" ]]; then echo "$JOBS_DIR"; return; fi
  echo "$(cd "$job_lib_root" && python3 tools/store_paths.py storage 2>/dev/null | head -n 1)/jobs"
}
job_name_ok() { [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; }
job_current="" job_queue_entry=""
job_begin() {
  local name="$1" log="${2:--}" dir
  shift; (( $# )) && shift
  job_name_ok "$name" || { echo "job: bad job name '$name' (letters, digits, . _ -)" >&2; return 2; }
  dir="$(job_dir)"; mkdir -p "$dir" || return 1
  : > "$dir/$name.job.$$" || return 1
  [[ ! -e "$dir/$name.status" ]] || mv -f "$dir/$name.status" "$dir/$name.status.old"
  # Where the pid lives: host and pid namespace (a pid read from another host or namespace proves nothing; package_status.py).
  echo "$(uname -n) $(readlink /proc/self/ns/pid 2>/dev/null || echo -)" > "$dir/$name.host.$$" && mv -f "$dir/$name.host.$$" "$dir/$name.host"
  echo "${CLAUDE_CODE_SESSION_ID:--} $PWD" > "$dir/$name.who.$$" && mv -f "$dir/$name.who.$$" "$dir/$name.who"
  echo "$$ $(proc_start $$) $(date +%s) ${log:--} $*" > "$dir/$name.job.$$" && mv -f "$dir/$name.job.$$" "$dir/$name.job"
  job_current="$dir/$name"
}
job_end() {
  [[ -z "$job_queue_entry" ]] || { rm -f "$job_queue_entry"; job_queue_entry=""; }
  [[ -n "$job_current" ]] || return 0
  echo "DONE ${1:-0} $(date +%s)" > "$job_current.status.$$" && mv -f "$job_current.status.$$" "$job_current.status"
  job_current=""
}
job_record() {
  job_begin "$@" || return
  trap 'job_end "$?"' EXIT
  # A signal ends the job as failed (bash would hand the EXIT trap a 0 after SIGTERM).
  trap 'job_end 143; exit 143' TERM; trap 'job_end 130; exit 130' INT; trap 'job_end 129; exit 129' HUP
}
job_state() {
  local base pid at rest code
  base="$(job_dir)/$1"
  if { read -r _ code _ < "$base.status"; } 2>/dev/null; then echo "DONE ${code:-1}"; return; fi
  { read -r pid at rest < "$base.job"; } 2>/dev/null || { echo NONE; return; }
  if [[ -n "$pid" && -n "$at" && "$(proc_start "$pid")" == "$at" ]]; then echo "RUNNING $pid"; else echo "DIED $pid"; fi
}
job_queue_live() {
  local dir entry ticket pid at rest
  dir="$(job_dir)/queue"
  for entry in "$dir"/*; do
    [[ -f "$entry" ]] || continue
    { read -r ticket pid at rest < "$entry"; } 2>/dev/null || continue
    if [[ -n "$pid" && -n "$at" && "$(proc_start "$pid")" == "$at" ]]; then echo "$ticket $(basename "$entry") $rest"; else rm -f "$entry"; fi
  done | sort -n
}
job_queue_free() {
  local place
  place="$(job_queue_live | awk -v n="$1" '$2 == n { print NR; exit }')"
  [[ "$place" == 1 ]] || { job_queue_why="place ${place:-?} of $(job_queue_live | wc -l) in the queue"; return 1; }
  if "$job_lib_root/tools/godot_slot.sh" --package-status > /dev/null 2>&1; then job_queue_why="a package runs"; return 1; fi
  pressure_ok || { job_queue_why="memory pressure is high"; return 1; }
  job_queue_why=""
}
job_queue_wait() {
  local name="$1" dir said=""
  dir="$(job_dir)/queue"; mkdir -p "$dir" || return 1
  echo "$(date +%s%N) $$ $(proc_start $$) waiting" > "$dir/$name.$$" && mv -f "$dir/$name.$$" "$dir/$name" || return 1
  job_queue_entry="$dir/$name"
  until job_queue_free "$name"; do
    [[ "$said" == "$job_queue_why" ]] || { echo "job.sh: $name waits: $job_queue_why"; said="$job_queue_why"; }
    sleep "${JOB_QUEUE_POLL:-5}"
  done
  sed -i 's/ waiting$/ running/' "$dir/$name"
  echo "job.sh: $name starts (first in the queue, no package, memory pressure low)"
}
