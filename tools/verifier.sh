#!/usr/bin/env bash
# The background verifier (2026-10-07, the user: sessions run the quick gate only and move on): ONE long-running loop
# for the whole machine that watches origin/main and, for each new head, runs what the sessions no longer run.
#
#   tools/verifier.sh                    the loop: start it once, from any checkout (`setsid nohup tools/verifier.sh &`)
#   tools/verifier.sh --once             verify the head as it is now, once, and stop (exit 0 green, 1 red, 75 no slot)
#   tools/verifier.sh --status           what it last verified and whether it runs; reads only
#   tools/verifier.sh --stop             ask the running loop to stop after the head it is on (or kill its pid: safe)
#   options: --ref=REF (origin/main; a local branch is not fetched)  --head=REV (with --once: that commit)
#            --base=REV (what the head is compared with; else the last head verified, else the head's first parent)
#            --tests=a_smoke,b_smoke (only these, instead of the fast tier and the picks: for trying it)
#            --map-budget=SECONDS (900)  --poll=SECONDS (60)  --bisects=N (3 a head)
#            --record-budget=SECONDS (600; 0 for none; VERIFIER_RECORD_BUDGET)
#            --jobs=N  --map=budget|whole  --serial=with|idle|always|never   (THE MACHINE'S SETTINGS, below)
#
# For each head it runs, in a worktree of its own (.claude/worktrees/verifier, made on the first start with
# tools/worktree_setup.sh; never the shared checkout), with tests/run_all.sh and so with the result cache
# (tools/test_cache.py):
#   1. the fast tier (with python_unittests);
#   2. the map tier. `map=budget` (the default: the ThinkPad): the tests tools/pick_tests.py picks for the files the
#      landings changed since the last head verified, nearest first, within --map-budget seconds (the dev-speed
#      report, measure 4), and every map test still in verifier/red/; the rest it names as left to the nightly run.
#      `map=whole` (the Arch desktop, since 2026-10-08): EVERY map test that is not serial, started in this order:
#      those red last time, those the landings changed, the picker's nearest, then the rest, the longest first;
#   3. the serial tests (tests/tiers.txt's word `serial`: they check wall-clock time and run alone). `serial=with` (the
#      default with map=budget): as part of their tier's run, as before, so the fast tier's always and a map one when
#      picked. `serial=idle` (the default with map=whole): all of them, after the rest, when no newer head waits, and
#      whatever waits once the two heads before went without (`serial_every`, 3). `always` and `never` say themselves.
#
# THE MACHINE'S SETTINGS are in `<git common dir>/verifier/config` (VERIFIER_CONFIG names another file), lines
# `key = value`, `#` for a comment, read again at every head; an option above replaces the environment's
# VERIFIER_<KEY>, which replaces the file's line, which replaces the default:
#   jobs = 1            how many tests wait for a slot at once (tests/run_all.sh --jobs); every one of them yields
#   map = budget        or whole (2 above)
#   map_budget = 900    seconds, for map=budget
#   serial = with       or idle, always, never (3 above); idle where map=whole
#   serial_every = 3    with serial=idle: at least at every third head
#   reserve = 0         slots it leaves free for the sessions' gates: its Godots start only while fewer than the
#                       machine's limit less this are busy, whoever holds them; 1 where map=whole
#   stagger =           seconds between two starts of its Godots (STAGGER for its runs); empty: as inherited
#   groups =            the fast tier's shared Godots (SHARED_GROUPS); empty: 4 with jobs=1, else run_all.sh's own
#   record_budget = 600, bisects = 3, poll = 60    as the options
#   nightly_hour =      the hour (0-23) from which the nightly tier runs once a day (NIGHTLY, below); empty: never
#   nightly_load = 5    the 1-minute load at most which the machine counts as idle for it (INDEMMA_IDLE_LOAD for its tests)
# Without the file a machine runs as the ThinkPad always has: one job, the budget, serial tests with their tier.
#
# THE VERDICT SAYS WHAT RAN AND WHAT DID NOT (2026-10-08: it said GREEN for c4c5f661 with four tests red that it had
# never started). `result:` in the status is
#   GREEN: fast 157 of 157, map 113 of 113, serial 9 of 9           every fast and every non-serial map test ran (or
#                                                                   was CACHED) and nothing is red
#   GREEN: fast ..., map 113 of 113, serial 9 not run this head (a newer head waited; 1 head without)
#   PARTIAL: fast 157 of 157, map 14 of 113, serial 3 of 9 (the map budget of 900 s)     nothing red among what ran,
#                                                                   and tests were left out: never a bare GREEN
#   RED: ...                                                        with the same counts; the tests follow
# and `not run this head:` names the file listing every test left out. --once exits 0 for GREEN and PARTIAL, 1 for
# RED, 75 where a test got no slot. last-green is the last head with nothing red among what ran; last-whole the last
# GREEN with every serial test run too.
#
#   3. IT KEEPS THE RECORDED LISTS CURRENT (tools/test_cache.py's fine key). A test's list is trusted only while
#      every input it names is as it was when recorded, so a test that really ran here (not CACHED) and passed, and
#      has no trusted list for this tree, is run once more with tests/run_all.sh --record-deps (the engine under
#      strace, a Godot of its own), the shortest first, within --record-budget seconds a head. A failure under the
#      tracer is not a red test; it is only said. Nobody else records: the sessions and the gate never trace.
#
# IT YIELDS. Every Godot it starts goes through tools/godot_slot.sh with GODOT_SLOT_YIELD=1, at NICE (machine.conf), `jobs` at a
# time: each takes a slot only when nobody else waits for one, so the sessions' quick gates go first. A Godot already
# running is not stopped: with jobs equal to the machine's slots a gate waits for the first of its tests to end, with
# one fewer a slot is always free for it. With jobs=1 the fast tier is cut into 4 lists so that one is short.
#
# WHEN A TEST IS RED it runs the test once more at the head (green then: `flaky`, no report), then at the last head
# verified (red there too: it was red before these landings, said so, not searched further), then bisects the
# first-parent landings between the two, running only that test, and writes verifier/reports/<time>-<test>.md naming
# the test, the landing and the logs. It never reverts, lands, pushes or edits anything in the repository. At most
# --bisects new red tests are run again and searched for one head; the others are listed.
# With more than one job or map=whole the second run does not wait for the pass to end: the results are watched while
# the tests run, a red test is run again at once beside them, and THE REPORT IS WRITTEN THE MOMENT IT IS RED TWICE
# ("the landing is being searched"); the search, which needs the worktree at other commits, follows the pass's
# non-serial part and writes the landing into the same report.
#
# EVERY RED TEST HAS A FILE verifier/red/<test> until it has been green again, and is run at every head while it has
# one (in map=budget too, picked or not). Its first line is
#   <sha>                         the landing the search named: not searched again
#   before <sha>                  red at that head already, the last verified before it went red here: it broke
#                                 before the landings looked at, not searched again
#   unknown <head> <base> ...     red twice at <head>, no landing named (no slot, no earlier head, more than --bisects
#                                 red at once, the search cut short): searched again at the next head, from <base>
# (until 2026-10-08 only the first kind was written, so a test "already red at the last head verified" was neither
# run nor remembered at the next head).
#
# A NEWER HEAD that arrives during a pass is taken when the pass's non-serial part and its searches are done: the
# serial tests are left out for that head (and said so), and the loop goes on to the newest head only, without a
# pause; what the heads between broke is named by the search, over all the landings since the last head verified.
#
# State, all under `<git common dir>/verifier/` (VERIFIER_DIR names another place):
#   status            the last head: what ran, what was cached, what failed, the reports; anyone may read it
#   heads/<sha>.txt   the same, kept for each head verified
#   verifier.log      one line per step
#   runs/<sha>/       run_all.sh's results and logs for that head (kept 7 days)
#   reports/          a file per test that went red
#   config            the machine's settings (above); written by hand, never by this script
#   red/<test>        a test still red: the landing named for it, or why none is (above)
#   last-seen         the last head verified to the end; last-green the last with nothing red among what ran;
#                     last-whole the last GREEN with the serial tests run; serial-debt the heads since without them
#   lock, pid         one instance: a second start says who runs and exits 2
#
# NIGHTLY (FEAT.37, 2026-10-15; the user: timing tests must not run under high load, all of them in a nightly run). With
# `nightly_hour` set, once a day, from that hour on, when the last head is verified to the end, no newer head waits and
# the machine is idle (the load at most `nightly_load`, no Godot running), the loop runs `tests/run_all.sh
# --tier=nightly --no-cache` at that head in its worktree, its Godots yielding as every other: the timing tests
# (tests/tiers.txt's `idle`, each waiting again for an idle machine) and the long full variants. Its results are in
# nightly/<date>/, its line in nightly/last (`<date> <sha> <exit code> <summary>`, shown by --status). A red nightly
# test is said, not searched for its landing. By hand: `tests/run_all.sh --tier=nightly --no-cache --jobs=1`.
#
# Safe to stop and start again: a head counts only when it was verified to the end, a head cut short is done again,
# and what passed before is CACHED. The loop runs a copy of this script (verifier/running.N.sh), since its worktree
# and the shared checkout both rewrite the file; when main brings a newer tools/verifier.sh, it starts that one
# between two heads.
set -uo pipefail
# NICE, SCRATCH (TMPDIR): tools/machine.sh, of the repository (the running copy in verifier/ has no machine.sh beside it).
source "${VERIFIER_REPO:-$(cd "$(dirname "$0")/.." && pwd)}/tools/machine.sh"

mode=loop ref="${VERIFIER_REF:-origin/main}" head_given="" base_given="" only_tests=""
cli_budget="" cli_poll="" cli_bisects="" cli_record="" cli_jobs="" cli_map="" cli_serial=""
for argument in "$@"; do
  case "$argument" in
    --once) mode=once ;;
    --status) mode=status ;;
    --stop) mode=stop ;;
    --ref=*) ref="${argument#--ref=}" ;;
    --head=*) head_given="${argument#--head=}" ;;
    --base=*) base_given="${argument#--base=}" ;;
    --tests=*) only_tests="${argument#--tests=}" ;;
    --map-budget=*) cli_budget="${argument#--map-budget=}" ;;
    --poll=*) cli_poll="${argument#--poll=}" ;;
    --bisects=*) cli_bisects="${argument#--bisects=}" ;;
    --record-budget=*) cli_record="${argument#--record-budget=}" ;;
    --jobs=*) cli_jobs="${argument#--jobs=}" ;;
    --map=*) cli_map="${argument#--map=}" ;;
    --serial=*) cli_serial="${argument#--serial=}" ;;
    *) echo "verifier.sh: unknown argument $argument" >&2; exit 5 ;;
  esac
done

if [[ -z "${VERIFIER_REPO:-}" ]]; then
  VERIFIER_REPO="$(cd "$(dirname "$0")/.." && pwd)"
  VERIFIER_SOURCE="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
fi
repo="$VERIFIER_REPO"
common="$(cd "$repo" && cd "$(git rev-parse --git-common-dir)" && pwd)" || { echo "verifier.sh: $repo is not a git checkout" >&2; exit 5; }
state="${VERIFIER_DIR:-$common/verifier}"
wt="${VERIFIER_WORKTREE:-$(dirname "$common")/.claude/worktrees/verifier}"
mkdir -p "$state/heads" "$state/runs" "$state/reports" "$state/red"
log="$state/verifier.log"
config_file="${VERIFIER_CONFIG:-$state/config}"
stagger_inherited="${VERIFIER_STAGGER_INHERITED-${STAGGER-}}"
slots_inherited="${VERIFIER_SLOTS_INHERITED-${GODOT_SLOTS-}}"
export VERIFIER_STAGGER_INHERITED="$stagger_inherited" VERIFIER_SLOTS_INHERITED="$slots_inherited"

# The config file's value for a key, or nothing: the last line `key = value`, a `#` starting a comment.
config_value() {
  [[ -f "$config_file" ]] || return 0
  awk -v k="$1" '{ sub(/#.*$/, "") } index($0, "=") { key = substr($0, 1, index($0, "=") - 1); value = substr($0, index($0, "=") + 1)
      gsub(/^[ \t]+|[ \t]+$/, "", key); gsub(/^[ \t]+|[ \t]+$/, "", value); if (key == k) found = value }
    END { print found }' "$config_file"
}
# One setting: the option's, else the environment's, else the file's, else the default; $5 a pattern it must match.
setting() {
  local value="$1" source
  for source in "$1" "$2" "$(config_value "$3")"; do
    [[ -n "$source" ]] || continue
    if [[ "$source" =~ ^($5)$ ]]; then echo "$source"; return; fi
    echo "verifier.sh: $3=$source is not understood (wanted: $5); passed over" >&2
  done
  echo "$4"
}
# The machine's settings (the header), read again at every head.
load_settings() {
  local number='[0-9]+'
  jobs="$(setting "$cli_jobs" "${VERIFIER_JOBS:-}" jobs 1 '[1-9][0-9]*')"
  map_mode="$(setting "$cli_map" "${VERIFIER_MAP:-}" map budget 'budget|whole')"
  budget="$(setting "$cli_budget" "${VERIFIER_MAP_BUDGET:-}" map_budget 900 "$number")"
  serial_mode="$(setting "$cli_serial" "${VERIFIER_SERIAL:-}" serial "$([[ "$map_mode" == whole ]] && echo idle || echo with)" 'with|idle|always|never')"
  serial_every="$(setting "" "${VERIFIER_SERIAL_EVERY:-}" serial_every 3 '[1-9][0-9]*')"
  poll="$(setting "$cli_poll" "${VERIFIER_POLL:-}" poll 60 '[0-9]+([.][0-9]+)?')"
  max_bisects="$(setting "$cli_bisects" "${VERIFIER_BISECTS:-}" bisects 3 "$number")"
  record_budget="$(setting "$cli_record" "${VERIFIER_RECORD_BUDGET:-}" record_budget 600 "$number")"
  groups="$(setting "" "${VERIFIER_GROUPS:-}" groups "$( (( jobs == 1 )) && echo 4)" '[1-9][0-9]*')"
  stagger="$(setting "" "${VERIFIER_STAGGER:-}" stagger "" "$number")"
  reserve="$(setting "" "${VERIFIER_RESERVE:-}" reserve "$([[ "$map_mode" == whole ]] && echo 1 || echo 0)" "$number")"
  nightly_hour="$(setting "" "${VERIFIER_NIGHTLY_HOUR:-}" nightly_hour "" '[0-9]|1[0-9]|2[0-3]')"
  nightly_load="$(setting "" "${VERIFIER_NIGHTLY_LOAD:-}" nightly_load 5 '[0-9]+([.][0-9]+)?')"
  if [[ -n "$stagger" ]]; then export STAGGER="$stagger"
  elif [[ -n "$stagger_inherited" ]]; then export STAGGER="$stagger_inherited"
  else unset STAGGER; fi
  # The second run of a red test beside the pass, and its report at once (the header).
  early=0
  if (( jobs > 1 )) || [[ "$map_mode" == whole ]]; then early=1; fi
  settings="jobs $jobs, map $map_mode$([[ "$map_mode" == budget ]] && echo " ($budget s)"), serial $serial_mode$([[ "$serial_mode" == idle ]] && echo " (every $serial_every)")${stagger:+, stagger $stagger}${nightly_hour:+, nightly from $nightly_hour:00}$( (( reserve > 0 )) && echo ", $reserve slot(s) left free")$([[ -f "$config_file" ]] && echo "; $config_file" || echo "; no config file")"
}
load_settings
# What a file in red/ says of its test (the header), for the status.
red_says() {
  local entry kind first second
  read -r kind first second _ < "$state/red/$1" 2>/dev/null || return 0
  case "$kind" in
    before) echo "red before the landings looked at (already at $(git -C "$repo" rev-parse --short "$first" 2>/dev/null || echo "$first"))" ;;
    unknown) echo "no landing named yet (red at $(git -C "$repo" rev-parse --short "$first" 2>/dev/null || echo "$first"))" ;;
    *) echo "the landing $(git -C "$repo" log -1 --format='%h %s' "$kind" 2>/dev/null | cut -c1-80 || echo "$kind")" ;;
  esac
}

running_pid() {
  # The pid of the instance that holds the lock, or nothing.
  local fd pid=""
  exec {fd}>> "$state/lock"
  if flock -n "$fd"; then flock -u "$fd"; else pid="$(cat "$state/pid" 2>/dev/null || echo unknown)"; fi
  exec {fd}>&-
  echo "$pid"
}

if [[ "$mode" == status ]]; then
  pid="$(running_pid)"
  if [[ -n "$pid" ]]; then echo "verifier: running (pid $pid)"; else echo "verifier: not running"; fi
  if [[ -f "$state/status" ]]; then cat "$state/status"; else echo "verifier: nothing verified yet"; fi
  echo "settings now: $settings"
  if [[ -n "$(ls "$state/red" 2>/dev/null)" ]]; then
    echo "red now:"
    for test in $(ls "$state/red"); do echo "  $test: $(red_says "$test")"; done
  else
    echo "red now: nothing"
  fi
  echo "nightly: $(cat "$state/nightly/last" 2>/dev/null || echo "never run")$([[ -n "$nightly_hour" ]] && echo " (from $nightly_hour:00 daily)" || echo " (nightly_hour not set: off)")"
  echo "log: $log"
  tail -n 5 "$log" 2>/dev/null | sed 's/^/  /'
  exit 0
fi
if [[ "$mode" == stop ]]; then
  pid="$(running_pid)"
  [[ -n "$pid" ]] || { echo "verifier: not running"; exit 0; }
  touch "$state/stop"
  echo "verifier: pid $pid will stop after the head it is on (kill $pid stops it at once; that is safe too)"
  exit 0
fi

# One instance. The lock is held on fd 8 through the exec into the copy; the tests get it closed.
if [[ -z "${VERIFIER_COPY:-}" ]]; then
  exec 8>> "$state/lock"
  if ! flock -n 8; then
    echo "verifier.sh: already running (pid $(cat "$state/pid" 2>/dev/null || echo unknown)); see tools/verifier.sh --status" >&2
    exit 2
  fi
  rm -f "$state"/running.*.sh
  cp "$VERIFIER_SOURCE" "$state/running.1.sh"
  export VERIFIER_REPO VERIFIER_COPY=1
  exec bash "$state/running.1.sh" "$@"
fi
generation="$VERIFIER_COPY"
echo $$ > "$state/pid"
rm -f "$state/stop"

note() { printf '%(%Y-%m-%d %H:%M:%S)T %s\n' -1 "$*" >> "$log"; echo "verifier: $*" >&2; }
# The sessions started and not yet waited for: a pass's run and, beside it, a red test's second run.
sessions=()
started=""
# A command started in folder $1 with its output in $2, in a session of its own and without the lock; its pid in
# $started. Always from this shell itself, never a subshell, so that ended() knows every one.
start_held() {
  local folder="$1" output="$2"
  shift 2
  setsid bash -c 'cd "$0" && exec "$@"' "$folder" "$@" > "$output" 2>&1 8>&- &
  started=$!
  sessions+=("$started")
}
# Waits for one of them, so that a signal reaches this script at once (it then ends every session); its exit code.
finish_held() {
  local pid="$1" code other left=()
  wait "$pid"
  code=$?
  for other in "${sessions[@]}"; do [[ "$other" == "$pid" ]] || left+=("$other"); done
  sessions=("${left[@]}")
  return "$code"
}
held() { start_held "$@"; finish_held "$started"; }
napper=""
nap() { sleep "$1" 8>&- & napper=$!; wait "$napper"; napper=""; }
ended() {
  # The whole session, not the process group: `timeout` (run.sh, godot_slot.sh) puts the engine in a group of its own.
  local session
  for session in "${sessions[@]}"; do pkill -TERM -s "$session" 2>/dev/null; done
  [[ -z "$napper" ]] || kill "$napper" 2>/dev/null
  rm -f "$state/pid"
  [[ ! -f "$state/status" ]] || sed -i 's/^state: .*/state: stopped/' "$state/status"
  note "stopped"
}
trap 'ended; exit 143' TERM
trap 'ended; exit 130' INT
trap 'ended; exit 129' HUP

short() { git -C "$repo" rev-parse --short "$1" 2>/dev/null || echo "${1:0:8}"; }
subject() { git -C "$repo" log -1 --format='%h %s' "$1" 2>/dev/null | cut -c1-110; }

ensure_worktree() {
  [[ -e "$wt/.git" ]] && return 0
  note "making the verifier's worktree at $wt"
  git -C "$repo" worktree add -q --detach "$wt" "$1" || return 1
  ( cd "$wt" && [[ -x tools/worktree_setup.sh ]] && tools/worktree_setup.sh ) >> "$log" 2>&1 \
    || note "tools/worktree_setup.sh failed or is missing; see above (the first run will import)"
  # The imports it copies are the shared checkout's, which may be days behind: imported here once, at the start.
  store_and_import
}

# The store's packs, the native libraries and the import (tools/sync_checkout.sh owns what a commit needs; since S1 the
# models and pictures come through the store, so a head whose store.json moved brings assets no file in git shows:
# 2026-10-24, three tests red only in the verifier's worktree, its Meshy props and texture tiers never pulled nor imported).
store_and_import() {
  held "$wt" "$state/import.log" tools/sync_checkout.sh \
    || note "tools/sync_checkout.sh reported an error; see $state/import.log"
}

# The worktree at a commit; what a merge brought in assets is imported first, as tools/land.sh does.
at_commit() {
  local commit="$1" before
  before="$(git -C "$wt" rev-parse HEAD)"
  [[ "$before" == "$(git -C "$wt" rev-parse "$commit")" ]] && return 0
  git -C "$wt" checkout -q -- ':(glob)**/*.import' 2>/dev/null
  comm -12 <(git -C "$wt" ls-files --others --exclude-standard -- '*.uid' | sort) \
           <(git -C "$wt" ls-tree -r --name-only "$commit" | grep '\.uid$' | sort) | (cd "$wt" && xargs -r rm -f --)
  if ! git -C "$wt" checkout -q --detach "$commit" 2>> "$log"; then
    note "could not check out $(short "$commit") in $wt (changes in the way?)"
    return 1
  fi
  note "syncing the worktree to $(short "$commit"): store pull, native libraries and import where the diff needs them"
  held "$wt" "$state/import.log" tools/sync_checkout.sh "--from=$before" \
    || note "tools/sync_checkout.sh reported an error; see $state/import.log"
}

# tests/run_all.sh in the worktree as it is checked out, yielding; $1 the folder for its results, the rest its
# arguments. start_tests leaves it running ($started); run_tests waits for it and gives its exit code.
run_env=()
start_tests() {
  local out="$1"
  shift
  mkdir -p "$(dirname "$out")"
  start_held "$wt" "$out.log" env GODOT_SLOT_YIELD=1 ${groups:+SHARED_GROUPS="$groups"} "${run_env[@]}" tests/run_all.sh "--jobs=$jobs" "--out=$out" "$@"
}
run_tests() { start_tests "$@"; finish_held "$started"; }

# Runs one test at a commit: 0 green, 1 red, 2 no answer (no slot, or the checkout failed). With a fourth argument
# the result cache is neither read nor written (the second run of a red test at the head: a flaky test's green
# second run stored there would be CACHED, and so green, at every later head).
one_at() {
  local commit="$1" test="$2" out="$3" line
  at_commit "$commit" || return 2
  run_env=()
  [[ -z "${4:-}" ]] || run_env=(TEST_CACHE=-1)
  run_tests "$out" "$test"
  run_env=()
  line="$(awk -v n="$test" '$1 == n' "$out/results.txt" 2>/dev/null | tail -n 1)"
  [[ -n "$line" ]] || return 2
  case "$line" in
    *" NOSLOT"*|*" SKIPPED"*) return 2 ;;
    "$test 0 "*) return 0 ;;
    *) return 1 ;;
  esac
}

# The tests of the worktree as it is checked out, as tests/run_all.sh chooses them: $1 the tier, $2 `skip` (not the
# serial ones), `only` (those alone) or `any`. A test not listed in tiers.txt is a map test; variants are not here.
tier_names() {
  (cd "$wt" && for path in tests/*_smoke.gd; do [[ -f "$path" ]] && basename "$path" .gd; done) | awk -v tier="$1" -v serial="$2" '
    FILENAME != "-" { if ($1 !~ /^#/ && NF) { t[$1] = (NF > 1 ? $2 : "map"); for (i = 3; i <= NF; i++) { if ($i == "--") break; if ($i == "serial") s[$1] = 1 } } next }
    { of = ($1 in t ? t[$1] : "map"); if (of != tier) next; if (serial == "skip" && s[$1]) next; if (serial == "only" && !s[$1]) next; print $1 }' "$wt/tests/tiers.txt" -
}

# The status while a head is being verified: what it is at ($1).
running_status() {
  { echo "state: running"; echo "pid: $$"; echo "head: $(subject "$head")"; echo "began: $began"; echo "settings: $settings"
    echo "phase: $1 (since $(date '+%H:%M:%S'))"
    [[ ! -s "$run/all.txt" ]] || echo "so far: $(grep -c . "$run/all.txt") results, red: $(awk '$2 != 0 && $4 != "NOSLOT" { print $1 }' "$run/all.txt" | sort -u | paste -sd' ' | grep . || echo none)"
  } > "$state/status.new"
  mv "$state/status.new" "$state/status"
}

# The report of a red test: $1 the test, $2 the finding, $3 the landing or nothing, $4 the runs made. One file a test
# and head: written when the test is red twice, written again when the search ends.
declare -A report_of=() twice=() handled=()
write_report() {
  local test="$1" finding="$2" culprit="$3" steps="$4" report
  report="${report_of[$test]:-$state/reports/$(date +%Y%m%d-%H%M%S)-$test.md}"
  report_of[$test]="$report"
  { echo "# $test is red on $ref"
    echo
    echo "- Test: \`$test\`"
    echo "- Head: $(subject "$head")"
    echo "- Finding: $finding"
    if [[ -n "$culprit" ]]; then
      echo "- Landing: \`$culprit\`"
      echo "  $(git -C "$repo" log -1 --format='%an, %ad: %s' --date=format:'%Y-%m-%d %H:%M' "$culprit")"
      echo "- Files of that landing: $(git -C "$repo" diff --name-only "$culprit^" "$culprit" | head -n 30 | paste -sd' ')"
    fi
    echo "- The test's log at the head: $run/$(awk -v n="$test" '$1 == n { print FILENAME; exit }' "$run"/*/results.txt 2>/dev/null | xargs -r dirname | xargs -r basename)/$test.log"
    echo "- The second run's and the search's logs: $run/bisect-$test/"
    echo "- Written $(date '+%Y-%m-%d %H:%M') by tools/verifier.sh, which reverted and landed nothing."
    echo
    echo "## The runs"
    echo
    printf '%s' "$steps"
  } > "$report.new"
  mv "$report.new" "$report"
}

# The second run of a red test at the head, beside the pass that goes on (the header): red again, its report is
# written and its red/ file made at once. ${twice[test]}: red, green, none (no answer), or left (not run again: more
# than --bisects red tests at this head, which is one cause and not that many).
seconds_run=0
second_run() {
  local test="$1" code
  if (( seconds_run >= max_bisects )); then twice[$test]=left; return 0; fi
  seconds_run=$(( seconds_run + 1 ))
  one_at "$head" "$test" "$run/bisect-$test/head-again" nocache; code=$?
  case "$code" in
    0) twice[$test]=green; note "$test: red once, green on a second run at the head" ;;
    1) twice[$test]=red
       echo "unknown $head $base red twice, the landing is being searched" > "$state/red/$test"
       write_report "$test" "red twice at the head, the second time beside the tests still running; the landing is being searched (this file is written again when it is named)" "" \
         "- $(subject "$head") (the head): red, twice"$'\n'
       note "$test: RED TWICE at $(short "$head"); report ${report_of[$test]}" ;;
    *) twice[$test]=none ;;
  esac
}
# Every red line of a results file not looked at yet: its second run, unless the test has a red/ file already.
confirm_new() {
  local test
  [[ -f "$1" ]] || return 0
  for test in $(awk '$2 != 0 && $4 != "NOSLOT" { print $1 }' "$1"); do
    [[ -z "${twice[$test]:-}" ]] || continue
    if [[ -f "$state/red/$test" ]]; then twice[$test]=known; continue; fi
    second_run "$test"
  done
}
# One part of a pass: tests/run_all.sh with these arguments, its results in $1; with $early its results are watched
# and a red test is run again while the others go on. Its exit code.
run_part() {
  local out="$1" pid code tick
  if (( ! early )); then run_tests "$@"; return; fi
  start_tests "$@"
  pid="$started"
  while kill -0 "$pid" 2>/dev/null; do
    confirm_new "$out/results.txt"
    for tick in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 "$pid" 2>/dev/null || break
      nap 0.2
    done
  done
  finish_held "$pid"; code=$?
  confirm_new "$out/results.txt"
  return "$code"
}

# Finds the landing that turned $1 red between $2 (the last head verified) and $3 (the head); writes the report and
# the test's red/ file (the header). Sets $verdict to one line for the status.
find_landing() {
  local test="$1" base="$2" head="$3" run="$4" dir steps="" code lo hi mid culprit="" landings=() entry=""
  dir="$run/bisect-$test"
  verdict=""
  case "${twice[$test]:-}" in
    green) verdict="flaky: red once, green on a second run at the head"; return 0 ;;
    red)
      # Red twice beside the pass: once more with nothing of the pass running, since the search below runs it alone.
      one_at "$head" "$test" "$dir/head-alone" nocache; code=$?
      if (( code == 0 )); then
        verdict="red twice beside the other tests, green run alone at the head: it fails under load, no landing searched"
        steps="- $(subject "$head") (the head): red twice beside the pass, green alone"$'\n'
        echo "unknown $head $base red under load, green alone" > "$state/red/$test"
        write_report "$test" "$verdict" "" "$steps"
        note "$test: $verdict; report ${report_of[$test]}"
        verdict="$verdict; report ${report_of[$test]}"
        return 0
      fi ;;
    *)
      one_at "$head" "$test" "$dir/head-again" nocache; code=$?
      if (( code == 0 )); then verdict="flaky: red once, green on a second run at the head"; return 0; fi
      if (( code == 2 )); then
        verdict="red at the head; the second run got no answer (no slot); not searched"
        echo "unknown $head $base no second run" > "$state/red/$test"
        return 0
      fi ;;
  esac
  steps+="- $(subject "$head") (the head): red, twice"$'\n'
  mapfile -t landings < <(git -C "$repo" rev-list --first-parent --reverse "$base..$head")
  if [[ "$base" == "$head" ]] || (( ${#landings[@]} == 0 )); then
    verdict="red at the head; no earlier verified head to compare with, so not searched"
    entry="unknown $head $base no earlier head"
  else
    one_at "$base" "$test" "$dir/base"; code=$?
    if (( code == 1 )); then
      steps+="- $(subject "$base") (the last head verified): red"$'\n'
      verdict="red at the head and already red at the last head verified ($(short "$base")): it broke earlier, not searched further"
      entry="before $base"
    elif (( code == 2 )); then
      verdict="red at the head; the run at the last head verified got no answer; not searched"
      entry="unknown $head $base no answer at the base"
    else
      steps+="- $(subject "$base") (the last head verified): green"$'\n'
      lo=0 hi=$(( ${#landings[@]} - 1 ))
      while (( lo < hi )); do
        mid=$(( (lo + hi) / 2 ))
        one_at "${landings[$mid]}" "$test" "$dir/$(short "${landings[$mid]}")"; code=$?
        if (( code == 2 )); then
          verdict="red at the head; the search stopped without an answer at $(short "${landings[$mid]}")"
          entry="unknown $head $base the search got no answer"
          break
        fi
        if (( code == 1 )); then steps+="- $(subject "${landings[$mid]}"): red"$'\n'; hi=$mid
        else steps+="- $(subject "${landings[$mid]}"): green"$'\n'; lo=$(( mid + 1 )); fi
      done
      if [[ -z "$verdict" ]]; then
        culprit="${landings[$lo]}"
        entry="$culprit"
        verdict="broken by the landing $(subject "$culprit")"
      fi
    fi
  fi
  echo "$entry" > "$state/red/$test"
  at_commit "$head"
  write_report "$test" "$verdict" "$culprit" "$steps"
  note "$test: $verdict; report ${report_of[$test]}"
  verdict="$verdict; report ${report_of[$test]}"
}

# What to say of the red tests of all.txt not looked at yet, and the search for those without a landing; adds to
# $findings and $confirmed.
look_at_reds() {
  local test kind first second from
  for test in $(awk '$2 != 0 && $4 != "NOSLOT" { print $1 }' "$run/all.txt" | sort -u); do
    [[ -z "${handled[$test]:-}" ]] || continue
    handled[$test]=1
    kind="" first="" second=""
    [[ ! -f "$state/red/$test" ]] || read -r kind first second _ < "$state/red/$test"
    from="$base"
    case "$kind" in
      "") ;;
      before)
        findings+="  $test: still red; it was red before the landings looked at (already at $(short "$first"))"$'\n'
        confirmed+="$test "
        continue ;;
      unknown)
        # No landing named at an earlier head: searched again, from the base it had then.
        if [[ "$first" != "$head" && -n "$second" ]] && git -C "$repo" merge-base --is-ancestor "$second" "$head" 2>/dev/null; then from="$second"; fi ;;
      *)
        findings+="  $test: still red since the landing $(subject "$kind")"$'\n'
        confirmed+="$test "
        continue ;;
    esac
    if [[ "${twice[$test]:-}" == left ]] || (( bisected >= max_bisects )); then
      findings+="  $test: red; not run again nor searched (more than $max_bisects new red tests at this head)"$'\n'
      [[ -f "$state/red/$test" ]] || echo "unknown $head $from more than $max_bisects red at once" > "$state/red/$test"
      confirmed+="$test "
      continue
    fi
    bisected=$(( bisected + 1 ))
    running_status "searching the landing that broke $test"
    find_landing "$test" "$from" "$head" "$run"
    findings+="  $test: $verdict"$'\n'
    [[ "$verdict" == flaky* ]] || confirmed+="$test "
  done
  at_commit "$head"
}

# Records again the lists of the tests of $1 (a results file) that ran and passed and have no trusted list on this
# tree, the shortest first within the budget; says in $recorded what it did.
record_lists() {
  local results="$1" run="$2" map names=() want=() spent=0 name seconds
  recorded=""
  (( record_budget > 0 )) || return 0
  [[ -f "$wt/tools/test_cache.py" ]] || return 0
  if ! command -v strace > /dev/null 2>&1; then
    recorded="strace is not installed here: no list recorded, every test keeps the whole-tree key"
    return 0
  fi
  map="$(cd "$wt" && bash -c 'source ./map.conf && echo "$MUME_MAP"' 2>/dev/null)"
  mapfile -t names < <(awk '$2 == 0 && $4 != "SKIPPED" && $4 != "CACHED" && $1 != "python_unittests" { print $1 }' "$results" | sort -u)
  (( ${#names[@]} )) || return 0
  mapfile -t names < <(cd "$wt" && python3 tools/test_cache.py kinds "--map=$map" "${names[@]}" 2>> "$log" | awk '$2 == "coarse" { print $1 }')
  (( ${#names[@]} )) || return 0
  while read -r seconds name; do
    (( spent + seconds <= record_budget )) || continue
    spent=$(( spent + seconds ))
    want+=("$name")
  done < <(for name in "${names[@]}"; do
      echo "$(awk -v n="$name" '$1 == n { s = $2 } END { print (s == "" ? 60 : s) }' "$common/test-durations" 2>/dev/null || echo 60) $name"
    done | sort -n)
  (( ${#want[@]} )) || { recorded="${#names[@]} tests have no trusted list; none fits the budget of $record_budget s"; return 0; }
  note "recording the lists of ${#want[@]} of ${#names[@]} tests without a trusted one"
  running_status "recording the lists of ${#want[@]} tests"
  run_tests "$run/record" --record-deps "${want[@]}"
  recorded="${#want[@]} of ${#names[@]} tests without a trusted list traced; now fine-keyed: $(cd "$wt" && python3 tools/test_cache.py kinds "--map=$map" "${want[@]}" 2>> "$log" | awk '$2 == "fine"' | wc -l); failed under the tracer: $(awk '$2 != 0 && $4 != "NOSLOT" { print $1 }' "$run/record/results.txt" 2>/dev/null | paste -sd' ' | grep . || echo none)"
  note "recorded: $recorded"
}

# How many of the tests named on stdin have a result in all.txt: `done total`; a NOSLOT line is no result.
counted() {
  awk 'FILENAME != "-" { if ($4 != "NOSLOT" && $4 != "SKIPPED") seen[$1] = 1; next } NF { total++; if ($1 in seen) have++ } END { printf "%d %d\n", have, total }' "$run/all.txt" -
}

# Verifies one head against a base. 0 nothing red (GREEN or PARTIAL), 1 red, 75 not finished (no slot or no checkout).
verify() {
  local head="$1" base="$2" run sha line picks="" left="" code=0 result bisected=0 test began
  local findings="" confirmed="" fast_all map_all serial_all first="" changed reds serial_note="" serial_ran=0 newer=0 debt why=""
  load_settings
  sha="$(short "$head")"
  run="$state/runs/$sha"
  rm -rf "$run"
  mkdir -p "$run"
  report_of=() twice=() handled=() seconds_run=0
  began="$(date '+%Y-%m-%d %H:%M:%S')"
  note "head $(subject "$head"): begin, against $(short "$base") ($(git -C "$repo" rev-list --first-parent --count "$base..$head" 2>/dev/null || echo '?') landings); $settings"
  : > "$run/all.txt"
  running_status "checking out"
  at_commit "$head" || return 75
  # A slot left to the sessions: its Godots start only while fewer than the machine's limit less `reserve` are busy
  # (GODOT_SLOTS, which tools/godot_slot.sh lets a caller lower the limit with), whoever holds the busy ones.
  local limit
  if [[ -n "$slots_inherited" ]]; then export GODOT_SLOTS="$slots_inherited"; else unset GODOT_SLOTS; fi
  if (( reserve > 0 )); then
    limit="$(cd "$wt" && tools/godot_slot.sh --limit 2>/dev/null)"
    if [[ "$limit" =~ ^[0-9]+$ ]] && (( limit - reserve >= 1 )); then export GODOT_SLOTS=$(( limit - reserve )); fi
  fi
  # A red/ file of a test that is no longer in the tree is nobody's.
  for test in $(ls "$state/red"); do
    [[ "$test" == python_unittests || -f "$wt/tests/$test.gd" ]] || { rm -f "$state/red/$test"; note "$test is gone from the tree: forgotten"; }
  done
  # The three kinds, by the worktree's tiers.txt: with serial=with a serial test is one of its tier.
  if [[ "$serial_mode" == with ]]; then
    fast_all="$(tier_names fast any; echo python_unittests)"
    map_all="$(tier_names map any)"
    serial_all=""
  else
    fast_all="$(tier_names fast skip; echo python_unittests)"
    map_all="$(tier_names map skip)"
    serial_all="$(tier_names fast only; tier_names map only)"
  fi
  reds="$(ls "$state/red" | grep -x -F -f <(echo "$map_all") | paste -sd' ')"
  if [[ -n "$only_tests" ]]; then
    running_status "the named tests"
    run_part "$run/named" ${only_tests//,/ }
    cat "$run/named/results.txt" >> "$run/all.txt" 2>/dev/null
  else
    running_status "the fast tier"
    if [[ "$serial_mode" == with ]]; then run_part "$run/fast" --tier=fast; else run_part "$run/fast" $fast_all; fi
    cat "$run/fast/results.txt" >> "$run/all.txt" 2>/dev/null
    if [[ "$base" != "$head" ]]; then
      line="$(cd "$wt" && python3 tools/pick_tests.py "--base=$base" "--head=$head" --format=land "--map-budget=$budget" 2>> "$log")"
      picks="$(sed -n 's/^# suggested (map tier): //p' <<< "$line")"
      left="$(sed -n 's/^# left to the nightly run: //p' <<< "$line")"
    fi
    if [[ "$map_mode" == whole ]]; then
      # The order they start in: red last time, the tests the landings changed, the picker's nearest (twice the jobs:
      # more would undo the longest first that ends the run soonest), then tests/run_all.sh's longest first.
      changed="$(git -C "$repo" diff --name-only "$base" "$head" -- 'tests/*_smoke.gd' 2>/dev/null | xargs -r -n 1 basename | sed 's/\.gd$//' | paste -sd' ')"
      first="$(printf '%s\n' $reds $changed $(tr ',' '\n' <<< "$picks$([[ -n "$left" ]] && echo ",$left")" | grep -v -x -F -f <(printf '%s\n' $changed) | head -n $(( jobs * 2 ))) | grep -x -F -f <(echo "$map_all") | awk '!seen[$0]++' | paste -sd,)"
      picks="" left=""
      if [[ -n "$map_all" ]]; then
        running_status "the whole map tier, $(grep -c . <<< "$map_all") tests"
        note "the whole map tier: $(grep -c . <<< "$map_all") tests, first: ${first:-none in particular}"
        if [[ -n "$first" ]] && grep -q -- '--first=' "$wt/tests/run_all.sh"; then run_part "$run/map" "--first=$first" $map_all
        else run_part "$run/map" $map_all; fi
        cat "$run/map/results.txt" >> "$run/all.txt" 2>/dev/null
        # main's whole map tier kept for the gates' comparison (tools/gate_results.py, BAKE.17): by commit and by tree
        if [[ "$ref" == origin/main && -s "$run/map/results.txt" ]]; then
          (cd "$wt" && python3 tools/gate_results.py main-put "$run/map/results.txt" "--sha=$head") >> "$log" 2>&1 \
            && note "main's map tier stored for $sha (gate_results.py main-put)"
        fi
      fi
    else
      # The picks within the budget, and before them every map test still red, picked or not.
      picks="$(printf '%s\n' $reds ${picks//,/ } | grep -x -F -f <(echo "$map_all") | awk '!seen[$0]++' | paste -sd,)"
      if [[ -n "$picks" ]]; then
        running_status "the map picks"
        note "map picks within $budget s (and those red before): $picks"
        run_part "$run/map" ${picks//,/ }
        cat "$run/map/results.txt" >> "$run/all.txt" 2>/dev/null
      fi
    fi
  fi
  if [[ ! -s "$run/all.txt" ]]; then
    note "head $sha: no results at all (see $run/*.log); not counted"
    sed -i 's/^state: .*/state: idle/' "$state/status"
    return 75
  fi
  # The non-serial part is done: its red tests, then the serial tests where nothing newer waits.
  look_at_reds
  debt="$(cat "$state/serial-debt" 2>/dev/null)"
  [[ "$debt" =~ ^[0-9]+$ ]] || debt=0
  if [[ -z "$only_tests" && -n "$serial_all" ]]; then
    if [[ "$mode" == loop && -z "$head_given" && "$(tip)" != "$head" ]]; then newer=1; fi
    case "$serial_mode" in
      never) why="serial = never" ;;
      idle) if (( newer && debt + 1 < serial_every )); then why="a newer head waited; $(( debt + 1 )) head(s) without"; fi ;;
    esac
    if [[ -z "$why" ]]; then
      running_status "the serial tests, $(grep -c . <<< "$serial_all"), one at a time"
      note "the serial tests: $(paste -sd' ' <<< "$serial_all")"
      # Alone: no second run beside them.
      early=0
      run_part "$run/serial" $serial_all
      cat "$run/serial/results.txt" >> "$run/all.txt" 2>/dev/null
      serial_ran=1
      look_at_reds
    fi
  fi
  record_lists "$run/all.txt" "$run"
  local failed noslot cached ran fd ft md mt sd st word whole=1
  failed="$(awk '$2 != 0 && $4 != "NOSLOT" { print $1 }' "$run/all.txt" | sort -u)"
  noslot="$(awk '$4 == "NOSLOT" { print $1 }' "$run/all.txt" | sort -u)"
  cached="$(awk '$4 == "CACHED"' "$run/all.txt" | wc -l)"
  ran="$(awk '$4 != "CACHED" && $4 != "NOSLOT"' "$run/all.txt" | wc -l)"
  # A test that was red and is green again is no longer red.
  for test in $(awk '$2 == 0 && $4 != "SKIPPED" { print $1 }' "$run/all.txt"); do
    [[ -f "$state/red/$test" ]] && { rm -f "$state/red/$test"; note "$test is green again"; }
  done
  read -r fd ft <<< "$(counted <<< "$fast_all")"
  read -r md mt <<< "$(counted <<< "$map_all")"
  read -r sd st <<< "$(counted <<< "$serial_all")"
  { echo "$fast_all"; echo "$map_all"; echo "$serial_all"; } | grep . | grep -v -x -F -f <(awk '$4 != "NOSLOT" && $4 != "SKIPPED" { print $1 }' "$run/all.txt") > "$run/not-run.txt"
  (( fd == ft && md == mt )) || whole=0
  [[ -z "$only_tests" ]] || whole=0
  if [[ "$serial_mode" == with ]]; then serial_note="serial tests with their tiers"
  elif (( st == 0 )); then serial_note="serial none"
  elif (( serial_ran )); then serial_note="serial $sd of $st"
  else serial_note="serial $st not run this head ($why)"; fi
  if [[ -n "$confirmed" ]]; then word=RED; code=1
  elif (( whole )); then word=GREEN
  else word=PARTIAL; fi
  result="$word: fast $fd of $ft, map $md of $mt, $serial_note"
  if [[ -n "$only_tests" ]]; then result+=" (only the named tests)"
  elif (( md < mt )) && [[ "$map_mode" == budget ]]; then result+=" (the map budget of $budget s)"; fi
  [[ -z "$noslot" ]] || { result="$result, NOT FINISHED (no slot for: $(paste -sd' ' <<< "$noslot"))"; code=75; }
  { echo "state: idle"
    echo "pid: $$"
    echo "head: $(subject "$head")"
    echo "verified: $(date '+%Y-%m-%d %H:%M:%S') (began $began)"
    echo "against: $(subject "$base")"
    echo "result: $result"
    echo "settings: $settings"
    echo "ran: $ran tests; cached (not run): $cached; failed: $(grep -c . <<< "$failed"); no slot: $(grep -c . <<< "$noslot")"
    [[ ! -s "$run/not-run.txt" ]] || echo "not run this head: $(grep -c . "$run/not-run.txt") tests, listed in $run/not-run.txt"
    [[ -z "$only_tests" ]] || echo "only the named tests: $only_tests"
    [[ -z "$picks" ]] || echo "map picks: $picks"
    [[ -z "$left" ]] || echo "left to the nightly run: $left"
    [[ -z "$recorded" ]] || echo "lists: $recorded"
    if [[ -n "$failed" ]]; then echo "failed:"; printf '%s' "$findings"; fi
    echo "results: $run/all.txt"
  } > "$state/status.new"
  # Renamed into place, so that a reader never sees half of it.
  mv "$state/status.new" "$state/status"
  cp "$state/status" "$state/heads/$sha.txt"
  note "head $sha: $result (ran $ran, cached $cached)"
  if (( code != 75 )); then
    (( code != 0 )) || echo "$head" > "$state/last-green"
    if [[ "$word" == GREEN ]] && { [[ "$serial_mode" == with ]] || (( st == 0 || (serial_ran && sd == st) )); }; then echo "$head" > "$state/last-whole"; fi
    if [[ -z "$only_tests" && -n "$serial_all" ]]; then
      if (( serial_ran )); then echo 0 > "$state/serial-debt"; else echo $(( debt + 1 )) > "$state/serial-debt"; fi
    fi
    # Last: a reader that sees this head in last-seen sees its last-green, last-whole and serial-debt too (FIX.326: the
    # verifier test read last-whole between the two writes on a busy machine).
    echo "$head" > "$state/last-seen"
  fi
  find "$state/runs" -mindepth 1 -maxdepth 1 -type d -mtime +7 -exec rm -rf {} + 2>/dev/null
  return "$code"
}

tip() {
  if [[ "$ref" == origin/* ]]; then
    git -C "$repo" fetch -q origin "${ref#origin/}" 2>> "$log" || note "fetch failed; using $ref as it is"
  fi
  git -C "$repo" rev-parse --verify -q "$ref^{commit}"
}

# The head's base: given, else the last head verified where it is an ancestor, else the head's first parent.
base_of() {
  local head="$1" seen
  if [[ -n "$base_given" ]]; then git -C "$repo" rev-parse --verify -q "$base_given^{commit}"; return; fi
  seen="$(cat "$state/last-seen" 2>/dev/null)"
  if [[ -n "$seen" && "$seen" != "$head" ]] && git -C "$repo" merge-base --is-ancestor "$seen" "$head" 2>/dev/null; then echo "$seen"; return; fi
  git -C "$repo" rev-parse --verify -q "$head^" || echo "$head"
}

# The nightly tier (the header's NIGHTLY), when its time has come and the machine is idle: once a day, at the last head
# verified to the end, never while a newer head waits.
nightly() {
  local today seen load godots out code summary run began
  [[ -n "$nightly_hour" && "$mode" == loop && -z "$only_tests" && -z "$head_given" ]] || return 0
  today="$(date +%F)"
  [[ "$(cut -d' ' -f1 "$state/nightly/last" 2>/dev/null)" != "$today" ]] || return 0
  (( 10#$(date +%H) >= nightly_hour )) || return 0
  seen="$(cat "$state/last-seen" 2>/dev/null)"
  [[ -n "$seen" && "$(tip)" == "$seen" ]] || return 0
  load="$(cut -d' ' -f1 /proc/loadavg 2>/dev/null || echo 0)"
  godots="$(godot_count)"
  if ! awk -v l="$load" -v m="$nightly_load" 'BEGIN { exit !(l <= m) }' || (( godots > 0 )); then
    [[ "${nightly_said:-}" == "$today" ]] || note "the nightly tier waits for an idle machine (load $load, $godots Godot process(es))"
    nightly_said="$today"
    return 0
  fi
  at_commit "$seen" || return 0
  out="$state/nightly/$today"
  mkdir -p "$state/nightly"
  rm -rf "$out"
  note "the nightly tier at $(short "$seen") (load $load)"
  code=0 run="$out" began="$(date '+%Y-%m-%d %H:%M:%S')"
  running_status "the nightly tier"
  run_env=(INDEMMA_IDLE_LOAD="$nightly_load")
  run_tests "$out" --tier=nightly --no-cache
  code=$?
  run_env=()
  summary="$(grep -E '^[0-9]+ of [0-9]+ passed' "$out.log" | tail -n 1 | cut -d';' -f1)"
  summary="${summary:-no summary} ; red: $(awk '$2 != 0 && $4 != "NOSLOT" { print $1 }' "$out/results.txt" 2>/dev/null | paste -sd' ' | grep . || echo none)"
  summary="$summary ; skipped timing checks: $(grep -l 'SKIPPED: machine busy' "$out"/*.log 2>/dev/null | xargs -r -n1 basename | sed 's/\.log$//' | paste -sd' ' | grep . || echo none)"
  echo "$today $seen $code $summary" > "$state/nightly/last"
  note "the nightly tier: exit $code, $summary"
  sed -i 's/^state: .*/state: idle/' "$state/status" 2>/dev/null
  return 0
}

note "started (pid $$, $mode, $ref, worktree $wt)"
while true; do
  head="$(tip)" || { note "$ref is not a commit"; [[ "$mode" == once ]] && exit 5; nap "$poll"; continue; }
  [[ -z "$head_given" ]] || head="$(git -C "$repo" rev-parse --verify -q "$head_given^{commit}")" || { note "--head=$head_given is not a commit"; exit 5; }
  code=0
  if [[ "$mode" == once || "$head" != "$(cat "$state/last-seen" 2>/dev/null)" ]]; then
    ensure_worktree "$head" || { note "no worktree at $wt"; exit 5; }
    verify "$head" "$(base_of "$head")"
    code=$?
  fi
  if [[ "$mode" == once ]]; then rm -f "$state/pid"; exit "$code"; fi
  if [[ -e "$state/stop" ]]; then rm -f "$state/stop" "$state/pid"; note "stopped on request"; exit 0; fi
  (( code == 75 )) || nightly
  # A newer tools/verifier.sh on the head: run that one from here on.
  if [[ -z "$head_given" && -f "$wt/tools/verifier.sh" ]] && ! cmp -s "$wt/tools/verifier.sh" "$state/running.$generation.sh"; then
    next=$(( generation + 1 ))
    if cp "$wt/tools/verifier.sh" "$state/running.$next.sh" && bash -n "$state/running.$next.sh"; then
      note "main brought a newer tools/verifier.sh: starting it"
      export VERIFIER_COPY="$next"
      exec bash "$state/running.$next.sh" "$@"
    fi
  fi
  # A head that came meanwhile is taken at once, the newest only.
  [[ -z "$head_given" && "$(tip)" != "$(cat "$state/last-seen" 2>/dev/null)" && "$code" != 75 ]] || nap "$poll"
done
