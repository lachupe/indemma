#!/usr/bin/env bash
# Starts, lists and tidies recorded jobs (tools/lib/job.sh), and finds the wait loops left behind.
#
#   tools/job.sh run NAME -- COMMAND...     run COMMAND here, recorded as NAME; its exit code is returned
#   tools/job.sh start NAME -- COMMAND...   start COMMAND detached (tools/lib/detach.sh: it outlives this shell and the ssh that
#                                           started it; its output goes to <storage>/jobs/NAME.log) and return at once.
#                                           Then: tools/wait_for.sh NAME
#   tools/job.sh list                       every record: NAME, RUNNING pid / DONE code / DIED pid, minutes since it began
#   tools/job.sh clean [--older=H]          drop the records of jobs that ended or died more than H hours ago (default 24)
#   tools/job.sh waiters [--older=H] [--stop]
#                                           the wait loops on this machine older than H hours (default 3): tools/wait_for.sh,
#                                           tools/wait_gone.sh and inline `until/while ... sleep` loops of a `bash -c`. They are
#                                           what a session left when the job it waited for died without its DONE line (nine
#                                           stood on the test machine for days, 2026-11-15). --stop ends each by pid (SIGTERM);
#                                           never pkill -f, which once killed the caller's own ssh.
# run and start put COMMAND in the machine's one work slice and lower it while the user plays (FIX.827: tools/lib/machine.sh
# work_slice_prepare, work_priority; a bake or gate yields memory, CPU and disk to the player's game).
# Exit 0, 2 for usage; run returns the command's code.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
source "$here/tools/lib/job.sh"
source "$here/tools/lib/machine.sh"
command="${1:-}"; (( $# )) && shift
usage() { sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
older="" stop=0 name=""
case "$command" in
  run|start)
    name="${1:-}"; (( $# )) && shift
    [[ "${1:-}" == -- ]] && shift
    job_name_ok "$name" && (( $# )) || usage
    dir="$(job_dir)"; mkdir -p "$dir"
    # The record keeps each argument whole and shows how (printf %q): `--session "Release train"` reads back as one
    # argument, never as two words (FIX.856).
    what="$(printf '%q ' "$@")"; what="${what% }"
    work_slice_prepare
    work_priority
    set -- "${work_wrap[@]}" "${work_prio[@]}" "$@"
    if [[ "$command" == run ]]; then
      job_record "$name" - "$what"
      "$@"
      exit $?
    fi
    source "$here/tools/lib/detach.sh"
    # The record is the detached shell's own (its pid, its traps); the command is its child, waited for, so that a signal to
    # the job is taken at once: the child is stopped too and the status says 143, not a late 0.
    for f in "$dir/$name.job" "$dir/$name.status"; do [[ ! -e "$f" ]] || mv -f "$f" "$f.old"; done
    # shellcheck disable=SC2016
    JOBS_DIR="$dir" detach bash -c 'source "$1/tools/lib/job.sh"; name="$2"; log="$3"; what="$4"; shift 4; job_begin "$name" "$log" "$what" || exit 2
      "$@" & child=$!
      trap "kill -TERM $child 2>/dev/null; job_end 143; exit 143" TERM INT HUP
      wait "$child"; code=$?
      # The log always ends with a last line (FIX.856: a land.sh refused in 0 s left an empty log): the code and the command.
      echo "job.sh: $name ended with exit $code after $SECONDS s: $what"
      job_end "$code"; exit "$code"' \
      job "$here" "$name" "$dir/$name.log" "$what" "$@" > "$dir/$name.log" 2>&1
    for _ in 1 2 3 4 5 6 7 8 9 10; do [[ "$(job_state "$name")" == NONE ]] || break; sleep 0.1; done
    echo "job.sh: started $name (log $dir/$name.log); wait with tools/wait_for.sh $name"
    exit 0 ;;
  list|clean|waiters)
    for argument in "$@"; do
      case "$argument" in
        --older=*) older="${argument#--older=}" ;;
        --stop) stop=1 ;;
        *) usage ;;
      esac
    done ;;
  *) usage ;;
esac
dir="$(job_dir)"
now="$(date +%s)"
if [[ "$command" == list || "$command" == clean ]]; then
  older="${older:-24}"
  old="$dir/old"
  for record in "$dir"/*.job; do
    [[ -f "$record" ]] || continue
    name="$(basename "$record" .job)"
    read -r _ _ began _ what < "$record"
    state="$(job_state "$name")"
    age=$(( (now - ${began:-$now}) / 60 ))
    if [[ "$command" == list ]]; then
      printf '%-34s %-14s %5s min  %s\n' "$name" "$state" "$age" "${what:0:90}"
    elif [[ "$state" != RUNNING* ]] && (( age >= older * 60 )); then
      # Moved aside, not deleted: <storage>/jobs/old is the user's to empty.
      mkdir -p "$old" && for f in "$record" "$dir/$name.status" "$dir/$name.status.old" "$dir/$name.log"; do [[ ! -e "$f" ]] || mv -f "$f" "$old/"; done
      echo "job.sh: the record of $name ($state, $age min old) moved to $old"
    fi
  done
  exit 0
fi
# waiters: by pid and age; this shell's own ancestors are left out.
older="${older:-3}"
mine=" $$ "; p=$$
while [[ "$p" -gt 1 ]]; do p="$(proc_parent "$p")"; [[ -n "$p" ]] || break; mine+="$p "; done
found=0
for proc in /proc/[0-9]*; do
  pid="${proc#/proc/}"
  [[ "$mine" == *" $pid "* ]] && continue
  [[ -O "$proc" ]] || continue
  args="$(tr '\0' ' ' < "$proc/cmdline" 2>/dev/null)" || continue
  case "$args" in
    *wait_for.sh*|*wait_gone.sh*) ;;
    *"bash -c"*until\ *sleep\ *|*"bash -c"*while\ *sleep\ *) ;;
    *) continue ;;
  esac
  age="$(ps -o etimes= -p "$pid" 2>/dev/null | tr -d ' ')"
  [[ "$age" =~ ^[0-9]+$ ]] && (( age >= older * 3600 )) || continue
  found=$(( found + 1 ))
  short="$args"; [[ "$args" =~ ((until|while)\ .*) ]] && short="${BASH_REMATCH[1]}"
  printf 'job.sh: waiter pid %s, %s h old: %s\n' "$pid" "$(( age / 3600 ))" "${short:0:140}"
  if (( stop )) && kill -TERM "$pid" 2>/dev/null; then echo "job.sh:   stopped $pid"; fi
done
(( found )) || echo "job.sh: no wait loop older than $older h"
exit 0
