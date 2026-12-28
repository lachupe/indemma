#!/usr/bin/env bash
# Waits for recorded jobs to end (tools/lib/job.sh: a pid file and a status file), the one way to wait for a package, a preview
# bake, a props bake or anything started with tools/job.sh. It never looks at command lines, so it cannot match itself (two
# `pgrep -f` waiters hung for hours on 2026-11-14) and needs no pkill; a job that died without a status ends the wait at once
# as FAILED instead of leaving a waiter for days (nine were left on the test machine); and it always has a timeout.
#
#   tools/wait_for.sh [--timeout=S] [--appear=S] [--poll=S] [--wake=S] NAME...
#
#   NAME          a job record: package-m1115j, preview-indemma-doors, props-indemma-doors, or what job.sh was given
#   --timeout=S   give up after S seconds (default 7200): exit 124. The job is not touched.
#   --appear=S    wait up to S seconds for a record that is not there yet (default 60; a package still in the landing queue
#                 needs more, e.g. --appear=7200). No record by then: exit 4.
#   --poll=S      seconds between two looks (default 10)
#   --wake=S      for a package-NAME: end the wait (exit 3) when the running package has waited S seconds (default 300; 0 never)
#                 in the landing queue or for slots (tools/package_status.py --waits; R7 of Fable's exits3 review, 2026-12-04:
#                 49 min of queue wait went unseen). Once per wait: NAME.woke beside the record keeps the waits already said
#                 (slots: once per starvation, not once per waiter).
#
# One line per job when it ends (`wait_for: NAME DONE` / `FAILED: exit N` / `FAILED: died without a status`), then the last
# lines of its log. Exit 0 when every job ended with 0, else 1 (a job failed or died), 75 (none failed, a job got no slot: `NO SLOT: exit 75`), 4 (no record), 124 (timeout), 2 (usage),
# 3 (a package waits too long: `wait_for: package-NAME WAITING: ...`; it still runs, wait again).
# From the laptop: a background Bash whose command is `ssh TEST_HOST 'cd ~/mume/indemma && tools/wait_for.sh package-NAME'`;
# stopping that ssh stops only the waiter, never the job.
set -uo pipefail
source "$(dirname "$0")/lib/job.sh"
timeout=7200 appear=60 poll=10 wake=300 names=()
for argument in "$@"; do
  case "$argument" in
    --timeout=*) timeout="${argument#--timeout=}" ;;
    --appear=*) appear="${argument#--appear=}" ;;
    --poll=*) poll="${argument#--poll=}" ;;
    --wake=*) wake="${argument#--wake=}"; [[ "$wake" =~ ^[0-9]+$ ]] || { echo "wait_for.sh: --wake=S takes seconds" >&2; exit 2; } ;;
    -*) echo "wait_for.sh: unknown argument $argument" >&2; exit 2 ;;
    *) job_name_ok "$argument" || { echo "wait_for.sh: '$argument' is not a job name (tools/job.sh list)" >&2; exit 2; }; names+=("$argument") ;;
  esac
done
(( ${#names[@]} )) || { sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
dir="$(job_dir)"
started_us="${EPOCHREALTIME/[.,]/}"
to_us() { awk -v s="$1" 'BEGIN { printf "%.0f\n", s * 1000000 }'; }
timeout_us="$(to_us "$timeout")"
appear_us="$(to_us "$appear")"
worst=0
ended() {   # ended NAME CODE TEXT: the line, the log's end, the exit code so far
  echo "wait_for: $1 $3 (after $SECONDS s)"
  local log=""; { read -r _ _ _ log _ < "$dir/$1.job"; } 2>/dev/null
  if [[ -n "$log" && "$log" != - && -f "$log" ]]; then tail -n 4 "$log" | sed 's/^/wait_for:   /'; fi
  (( $2 == 75 ? worst == 0 : $2 > worst || (worst == 75 && $2 > 0) )) && worst=$2
  return 0
}
# A running package's wait past $wake s that this record has not woken for yet: said once, exit 3.
wake_on_waits() {
  local name="$1" kind since minutes text
  while read -r kind since minutes text; do
    [[ "$since" =~ ^[0-9]+$ ]] && (( EPOCHSECONDS - since >= wake )) || continue
    # NAME.woke: `KIND SINCE WOKE_AT` per wake. A queue wait is said once; a slots wait again only for a ticket that joined
    # after the last slots wake (the next waiter of the same starvation is not news; Fable's r127 review, F2).
    if [[ "$kind" == slots ]]; then
      awk -v s="$since" '$1 == "slots" && $3 >= s { found = 1 } END { exit !found }' "$dir/$name.woke" 2>/dev/null && continue
    else
      awk -v k="$kind" -v s="$since" '$1 == k && $2 == s { found = 1 } END { exit !found }' "$dir/$name.woke" 2>/dev/null && continue
    fi
    echo "$kind $since $EPOCHSECONDS" >> "$dir/$name.woke"
    echo "wait_for: $name WAITING: $text (it still runs; run wait_for.sh again to go on waiting) (after $SECONDS s)"
    exit 3
  done < <(python3 "$(dirname "$0")/package_status.py" "${name#package-}" --waits 2>/dev/null)
}
left=("${names[@]}")
while (( ${#left[@]} )); do
  still=()
  for name in "${left[@]}"; do
    state="$(job_state "$name")"
    case "$state" in
      "DONE 0") ended "$name" 0 "DONE" ;;
      "DONE 75") ended "$name" 75 "NO SLOT: exit 75 (no slot or no room came: neither pass nor failure)" ;;
      DONE*) ended "$name" 1 "FAILED: exit ${state#DONE }" ;;
      DIED*) ended "$name" 1 "FAILED: died without a status (pid ${state#DIED } is gone: killed, or the machine restarted)" ;;
      NONE) if (( ${EPOCHREALTIME/[.,]/} - started_us >= appear_us )); then ended "$name" 4 "NO RECORD in $dir after $appear s (not started? tools/job.sh list)"; else still+=("$name"); fi ;;
      *) still+=("$name")
         [[ "$name" == package-* && "$state" == RUNNING* ]] && (( wake > 0 )) && wake_on_waits "$name" ;;
    esac
  done
  left=("${still[@]+"${still[@]}"}")
  (( ${#left[@]} )) || break
  if (( ${EPOCHREALTIME/[.,]/} - started_us >= timeout_us )); then
    echo "wait_for: TIMEOUT after $timeout s, still running: ${left[*]} (the jobs are not touched)"
    exit 124
  fi
  sleep "$poll"
done
exit "$worst"
