# shellcheck shell=bash
job_lib_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
declare -F proc_start > /dev/null || source "$job_lib_root/tools/lib/machine.sh"
job_dir() {
  if [[ -n "${JOBS_DIR:-}" ]]; then echo "$JOBS_DIR"; return; fi
  echo "$(cd "$job_lib_root" && python3 tools/store_paths.py storage 2>/dev/null | head -n 1)/jobs"
}
job_name_ok() { [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; }
job_current="" job_queue_entry=""
job_begin() {
  local name="$1" log="${2:--}" dir start began identity session worktree
  shift; (( $# )) && shift
  job_name_ok "$name" || { echo "job: bad job name '$name' (letters, digits, . _ -)" >&2; return 2; }
  dir="$(job_dir)"; mkdir -p "$dir" || return 1
  start="$(proc_start "$$")"; began="$(date +%s)"
  identity="$$ $start $began"
  session="$(python3 -B -c 'import sys; sys.path.insert(0, sys.argv[1]); from status_store import session; print(session()["session"])' "$job_lib_root/tools")" || return 1
  if [[ -n "$session" ]]; then
    worktree="$(git rev-parse --show-toplevel 2>/dev/null)" || worktree=""
    printf '%s\n' "$identity" "$session" "${worktree##*/}" > "$dir/$name.who.$$" || return 1
  else
    : > "$dir/$name.who.$$" || return 1
  fi
  printf '%s %s %s\n' "$identity" "${log:--}" "$*" > "$dir/$name.job.$$" || return 1
  [[ ! -e "$dir/$name.status" ]] || mv -f "$dir/$name.status" "$dir/$name.status.old"
  echo "$(uname -n) $(readlink /proc/self/ns/pid 2>/dev/null || echo -)" > "$dir/$name.host.$$" && mv -f "$dir/$name.host.$$" "$dir/$name.host"
  run_record started --kind=job "--name=$name" "--command=$*"
  mv -f "$dir/$name.who.$$" "$dir/$name.who" && mv -f "$dir/$name.job.$$" "$dir/$name.job" || return 1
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
    [[ "$said" == "$job_queue_why" ]] || { echo "job.sh: $name waits: $job_queue_why"; said="$job_queue_why"; run_record asked "--for=the job queue: $job_queue_why"; }
    sleep "${JOB_QUEUE_POLL:-5}"
  done
  sed -i 's/ waiting$/ running/' "$dir/$name"
  run_record started
  echo "job.sh: $name starts (first in the queue, no package, memory pressure low)"
}
