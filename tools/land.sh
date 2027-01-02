#!/usr/bin/env bash
# Lands the current worktree's branch on main: the landing protocol (docs/manual/landing.md) done by one script, compatible
# with sessions that still land by hand, since both use the same lock, `.git/landing-lock` with its `owner` file.
#
#   tools/land.sh --session="RC: name" [--gate | --no-tests] [--defer-bake] [--bake [--bake-resume=DIR [--bake-from=TAG [--bake-manual]]] [--bake-record=FILE] [--bake-first=SHA]] [--owed-preflight=FILE [--checks-probe=warn] [--rehearsal=warn]]
#                 [--changelog-file=FILE | --changelog=TEXT] [--cleanup]
#                 [--mmapper=BRANCH] [--wait=MIN] [--queue-wait=MIN] [--after-package=MIN] [--dry-run | --show-tests] [--allow-stale-tools]
#   tools/land.sh --sha=SHA --name=NAME --session=... [the options above]     (from the shared checkout; FIX.789)
#     waits first in the queue with NO worktree, checks the disk floor (DISK_FLOOR_GB), then makes <main>-NAME-landing on
#     land1/NAME at SHA, lands from it and removes it. A caller never makes a landing worktree to wait in.
#
# THE BAKE: after the merge, bake/needs.py decides. A fresh data/world lands with the gate alone (minutes); one that needs a bake
# needs `--bake`, which runs the release bake and one commit of its outputs before the gate (else exit 5). `--bake-resume=DIR` continues the failed release bake kept
# in DIR (bake/release.sh --resume, `--bake-from=TAG` its --from) instead of a fresh one; `--bake-record=FILE` is release.sh's
# --kept-record: a failed bake writes its kept folder there (land_package.sh's record). `--defer-bake` lands a branch that needs a bake
# without one (the user, 2026-12-13, for bake-code branches during UI work): it records what needs baking in data/world/bake_pending.json
# (bake/needs.py --defer); a later landing whose differences are all recorded there lands without a bake, and the next landing with
# --bake makes them and removes the file.
# THE TESTS THAT FAILED, ALONE (the user, 2026-12-24: "All tests. Then we see which tests failed, we fix them once by one ... Then we
# rerun SINGLE TESTS and land it"): `--gate --retest`, when no bake is needed and a whole gate of this same world finished in this
# branch's history, reruns only what failed there and has not passed since (tools/gate_retest.py), the compile test and the lint
# checks, plus `--tests=a,b`; then it lands.
# `--postpone=TEST:TICKET,...` lands with that test red, by the user's word. Without such a gate, or after a bake, every test runs.
# WHILE A PACKAGE IS LIVE ONLY TEXT TAKES THE LANDING QUEUE (R2 of Fable's exits3 review, 2026-12-04; the starvation of 11-15,
# 11-16, 11-29 and 12-04: a single gated landing held the queue while its tests crawled behind every worktree's gate, and the
# package's own land.sh waited 49 min behind three of them). A landing that is not the package's own (tools/godot_slot.sh
# --package-status) and runs tests or a bake (anything but `--no-tests` without --bake) is refused, exit 2, before it waits
# in the queue and again once it holds it; `--after-package=MIN` instead waits OUTSIDE the queue for the package's end. Client
# and other tool branches ride the batch; landing-tool and bake-pipeline branches land alone between packages (R3).
# Older modes still work (and are the ones to delete once the coordinator stops using "picked"; see docs/manual/landing.md):
# no mode picks the tests the changes need (tools/pick_tests.py), `--tests=a,b` adds named tests, `--full`, `--all-fast`.
#
# What one call does, in order: waits for `.git/landing-queue.lock` (one landing at a time merges, tests and pushes, since
# 2026-10-03: five landings tested at once froze the machine); refuses a branch whose `Fixes:` trailer names a ticket no record
# holds; merges origin/main into the branch (tests/architecture_allowlist.json and architecture_smoke.gd are merged by
# tools/merge_allowlist.py, docs/contracts/facts.json and its page by tools/facts.py merge; anything else stops with exit 3); brings what the merge changed into this checkout
# (tools/sync_checkout.sh: store pull, native libraries, import); runs the gate or tests; takes the push lock (the last merge
# check and the push only); if main moved meanwhile, merges again, with another round unless only text (*.md, docs/) or only
# files this branch does not touch moved (and then, when not only text, bake/needs.py still says the merge result is fresh); writes the CHANGELOG.md entry (below) as one commit on top, so a failed landing
# leaves none; pushes fast-forward only; then moves the tickets the landed commits' `Fixes:` trailers name to the pipeline stage
# `shots` with `landed: <sha> <day>` on the records branch (tools/land_stages.py, ADR 0400: the records never ride on main;
# FIX.791: the trailer is the only source of "landed"); brings the shared checkout's main along with tools/sync_checkout.sh; with
# `--cleanup` removes this worktree and branch when the branch reached main.
#
# CHANGELOG.md is written here, never by the branch (a branch that edits it is refused, exit 5): the entry is the file named
# by `--changelog-file` (a complete `## date — title (ids)` entry), the text of `--changelog`, or the `Changelog:` trailers of
# the branch's commits (first line the title, indented lines the body); a file or text given WINS, the trailers are read only
# when neither is (else both would be written, AGT.12); none given, no entry (docs/manual/landing.md).
#
# THE MMAPPER HALF (AGT.12): a task record the branch adds or changes may carry `MMapper: <url> <branch> <sha>` (the one place a
# second repository's commit is named). Before anything is merged, land.sh fetches the MMapper remote whose URL that is
# (MMAPPER_REPO, default ../MMapper beside the main checkout; MMAPPER_REMOTE names the remote when no URL matches) and REFUSES
# (exit 5) unless the SHA is an ancestor of the named target branch (MMAPPER_BRANCH, default mume3d).
# `--mmapper=BRANCH` says the SHA is on that branch of the fork, not yet on the target: the target must be an ancestor of it
# (the push is fast-forward only), and once the gate has passed and
# the lock is ours the branch is pushed onto the target BEFORE Indemma's push (a failed gate publishes nothing). After every
# landing the MMapper checkout fast-forwards its target branch from the fork and says when the head moved (rebuild needed: the
# user's mapper is MMapper/build-frontend, `ninja -C <MMapper>/build-frontend mmapper`).
# THE GUI LINE (FIX.722): the target is the user's mapper, so nothing that drops its GUI (MMAPPER_GUI_PATHS, default
# src/mainwindow src/display) reaches it: --mmapper refuses a branch without them when the target has them (2026-11-30:
# --mmapper=exp/core-backend fast-forwarded Indemma and deleted the GUI); a record naming a branch off the GUI line (the
# embedded core's exp/core-backend) is checked on THAT branch and pushes nothing; the post-landing fast-forward of the
# checkout never moves it onto a commit without the GUI.
#
#   --mmapper      the fork's branch holding the MMapper commit(s) this landing needs: pushed onto the target branch first
#   --session      who lands, written into the lock's owner file (required)
#   --show-tests   print the tests this branch would get (tools/pick_tests.py --explain against main) and stop
#   --wait         minutes to wait for the push lock someone else holds (default 20)
#   --queue-wait   minutes to wait for the landing queue (default 120)
#   --after-package  minutes to wait, outside the landing queue, for a live package to end (else a landing with tests is refused)
#   --dry-run      merge and test, then stop before the lock: nothing pushed, no CHANGELOG commit
#
# A lock held by land.sh names its pid; when that process is gone (same host, the pid dead or reused), the lock is moved
# aside to landing-lock.stale-<time> and logged. A lock without a pid (made by hand) is never removed: past 15 minutes it is
# reported, and its owner is asked.
#
# Exit codes: 75 NO SLOT (a Godot of the import, the gate or the bake got no slot or no memory: neither pass nor failure, the slot's reason
# is said, nothing is pushed, run it again); 0 landed (or dry run done); 1 tests failed; 2 lock not taken (or refused beside a live package, R2); 3 merge conflict (resolve it in the worktree, run again); 4 push refused or main kept moving;
# 5 usage, state, the worktree is not ready (tools/worktree_setup.sh --check; the setup ran once), ROLE not integrator (machine.conf), a refused gate record, CHANGELOG.md edited by the branch or a fresh data/world
# no release verify stamped (store_check.py world-pending 4); 1 also when tools/facts.py check or tools/store_check.py provenance (FIX.605) refuses the merge result; 6 under the disk
# floor (DISK_FLOOR_GB: no landing worktree, no bake); 7 landed and pushed, but the shared checkout could not be brought along (its fast-forward or sync refused: the last lines say why and how to
# finish; FIX.740). Each landing appends a line to
# .git/landing.log, which also says how far the verifier is behind main. LAND_REMOTE (default origin) lets the script be
# tried against a scratch bare repository.
set -uo pipefail
cd "$(dirname "$0")/.."
land_began=$EPOCHSECONDS
source tools/machine.sh   # the machine's settings: NICE, SCRATCH (TMPDIR), GATE_JOBS (tools/machine.sh)

session="" tests="" full=0 notests=0 allfast=0 gate=0 show=0 wait_min=20 queue_wait_min=120 dry=0
changelog_text="" changelog_file="" cleanup=0 mmapper_flag="" bake=0 defer_bake=0 allow_stale=0 bake_resume="" bake_from="" bake_manual="" bake_record="" bake_first="" owed="" checks_warn="" rehearsal_warn="" retest=0 postpone=""
land_sha="" land_name="" passed=() checkout_behind="" after_package_min=""
remote="${LAND_REMOTE:-origin}"
for argument in "$@"; do
  case "$argument" in
    --sha=*) land_sha="${argument#--sha=}"; continue ;;
    --name=*) land_name="${argument#--name=}"; continue ;;
  esac
  passed+=("$argument")
  case "$argument" in
    --session=*) session="${argument#--session=}" ;;
    --tests=*) tests="${argument#--tests=}" ;;
    --full) full=1 ;;
    --no-tests) notests=1 ;;
    --all-fast) allfast=1 ;;
    --gate) gate=1 ;;
    --retest) retest=1 ;;
    --postpone=*) postpone="${argument#--postpone=}" ;;
    --bake) bake=1 ;;
    --defer-bake) defer_bake=1 ;;
    --bake-resume=*) bake_resume="$(realpath -m "${argument#--bake-resume=}")" ;;
    --bake-from=*) bake_from="${argument#--bake-from=}" ;;
    --bake-manual) bake_manual="--manual" ;;
    --bake-record=*) bake_record="$(realpath -m "${argument#--bake-record=}")" ;;
    --bake-first=*) bake_first="${argument#--bake-first=}" ;;
    --owed-preflight=*) owed="$(realpath -m "${argument#--owed-preflight=}")" ;;
    --checks-probe=warn) checks_warn=--checks-probe=warn ;;
    --rehearsal=warn) rehearsal_warn=--rehearsal=warn ;;
    --show-tests) show=1 ;;
    --wait=*) wait_min="${argument#--wait=}" ;;
    --queue-wait=*) queue_wait_min="${argument#--queue-wait=}" ;;
    --after-package=*) after_package_min="${argument#--after-package=}" ;;
    --dry-run) dry=1 ;;
    --allow-stale-tools) allow_stale=1 ;;
    --changelog=*) changelog_text="${argument#--changelog=}" ;;
    --changelog-file=*) changelog_file="${argument#--changelog-file=}" ;;
    --mmapper=*) mmapper_flag="${argument#--mmapper=}" ;;
    --cleanup|--remove-worktree) cleanup=1 ;;
    # A value option written with a space (`--sha d8380d815`; FIX.856, land-847c) is named as such, not as "unknown".
    --sha|--name|--session|--tests|--wait|--queue-wait|--after-package|--changelog|--changelog-file|--mmapper|--bake-resume|--bake-from|--bake-record|--bake-first|--owed-preflight|--postpone)
      echo "land.sh: $argument takes its value as $argument=VALUE (one word; quote the whole: \"$argument=two words\")" >&2; exit 5 ;;
    *) echo "land.sh: unknown argument $argument" >&2; exit 5 ;;
  esac
done
[[ -n "$session" ]] || { echo "land.sh: --session=\"<your session's name>\" is required" >&2; exit 5; }
[[ -z "$bake_resume$bake_from$bake_record" ]] || (( bake )) || { echo "land.sh: --bake-resume, --bake-from and --bake-record go with --bake" >&2; exit 5; }
[[ -z "$bake_first" ]] || { [[ -n "$bake_resume" ]] && (( gate )); } || { echo "land.sh: --bake-first=SHA goes with --gate and --bake-resume=DIR" >&2; exit 5; }
[[ -z "$checks_warn" || -n "$owed" ]] || { echo "land.sh: --checks-probe=warn goes with --owed-preflight=FILE" >&2; exit 5; }
[[ -z "$rehearsal_warn" || -n "$owed" ]] || { echo "land.sh: --rehearsal=warn goes with --owed-preflight=FILE" >&2; exit 5; }
[[ -z "$bake_manual" || -n "$bake_from" ]] || { echo "land.sh: --bake-manual goes with --bake-resume=DIR --bake-from=TAG" >&2; exit 5; }
[[ -z "$bake_from" || -n "$bake_resume" ]] || { echo "land.sh: --bake-from=TAG goes with --bake-resume=DIR" >&2; exit 5; }
(( ! retest || gate )) || { echo "land.sh: --retest goes with --gate" >&2; exit 5; }
[[ -z "$postpone" ]] || (( retest )) || { echo "land.sh: --postpone=TEST:TICKET goes with --retest" >&2; exit 5; }
[[ -z "$changelog_file" || -f "$changelog_file" ]] || { echo "land.sh: --changelog-file=$changelog_file: no such file" >&2; exit 5; }
[[ -z "$changelog_file" ]] || changelog_file="$(realpath "$changelog_file")"
if (( full + notests + allfast + gate > 1 || (${#tests} > 0 && full + notests > 0) )); then
  echo "land.sh: give at most one of --full, --all-fast, --gate, --no-tests (--tests=... goes with none, --gate or --all-fast)" >&2; exit 5
fi
if (( show )); then
  git fetch -q "${LAND_REMOTE:-origin}" main 2>/dev/null
  echo "land.sh: the tests this branch would get (its changes against ${LAND_REMOTE:-origin}/main):"
  exec python3 tools/pick_tests.py --base="$(git merge-base FETCH_HEAD HEAD)" --head=HEAD --explain
fi
# Only the designated integrator lands (ROLE in machine.conf, AGENTS.md "Integrate"): exit 5 before any git step.
(( dry )) || require_integrator land.sh

[[ -z "$after_package_min" || "$after_package_min" =~ ^[0-9]+$ ]] || { echo "land.sh: --after-package=MIN takes whole minutes" >&2; exit 5; }

common="$(cd "$(git rev-parse --git-common-dir)" && pwd)"
main_checkout="$(dirname "$common")"
source "$(dirname "${BASH_SOURCE[0]}")/lib/land_turns.sh" || { echo "land.sh: cannot load tools/lib/land_turns.sh; nothing was decided" >&2; exit 5; }
source "$(dirname "${BASH_SOURCE[0]}")/lib/conflict_resolvers.sh" || { echo "land.sh: cannot load tools/lib/conflict_resolvers.sh; nothing was decided" >&2; exit 5; }
source "$(dirname "${BASH_SOURCE[0]}")/lib/path_lists.sh" || { echo "land.sh: cannot load tools/lib/path_lists.sh; nothing was decided" >&2; exit 5; }
declare -F list_holds_code >/dev/null || { echo "land.sh: tools/lib/path_lists.sh does not define list_holds_code; nothing was decided" >&2; exit 5; }

after_package_until=""
[[ -z "$after_package_min" ]] || after_package_until=$(( EPOCHSECONDS + after_package_min * 60 ))
queue_take() {
  flock -n 9 && return 0
  echo "land.sh: waiting in the landing queue$1 behind: $(cat "$common/landing-queue.owner" 2>/dev/null || echo unknown) (since $EPOCHSECONDS)"
  flock -w $(( queue_wait_min * 60 )) 9 || { echo "land.sh: the landing queue was not free within ${queue_wait_min} min" >&2; exit 2; }
}
if (( ! (notests && ! bake) && ! dry )) && [[ -z "${GODOT_SLOT_PACKAGE:-}" ]]; then
  land_turn_take land "$PWD" || exit 5
  trap land_turn_release EXIT
  trap 'land_turn_release; exit 130' INT TERM
fi
keep_out_beside_a_package() {
  [[ "${LAND_QUEUE_HELD:-}" != 1 ]] || return 0
  (( notests && ! bake )) && return 0
  local busy blocker kind said=""
  while true; do
    if busy="$(tools/godot_slot.sh --package-status 2>/dev/null)"; then
      kind="live"
    elif [[ -n "${LAND_TURN_TICKET:-}" ]] && blocker="$(land_turn_older pkg "$LAND_TURN_TICKET")"; then
      busy="package queued ahead ($blocker)"
      kind="queued"
    else
      break
    fi
    if [[ -z "$after_package_until" ]]; then
      echo "land.sh: REFUSED: $busy. While a package is live only text lands beside it (--no-tests, no bake): ride the next" >&2
      echo "land.sh: batch, or land after it (--after-package=MIN waits outside the landing queue; landing-tool and bake-pipeline" >&2
      echo "land.sh: branches land alone between packages, R3). R2, docs/manual/landing.md" >&2
      exit 2
    fi
    (( EPOCHSECONDS < after_package_until )) \
      || { echo "land.sh: the package still runs after $after_package_min min; nothing done (run again)" >&2; exit 2; }
    if [[ "$kind" == live || "$said" != "$busy" ]]; then
      echo "land.sh: $busy; waiting OUTSIDE the landing queue for its end, $(( (after_package_until - EPOCHSECONDS + 59) / 60 )) min at most (--after-package)"
      said="$busy"
    fi
    [[ "$1" != held ]] || flock -u 9
    if [[ "$kind" == live ]]; then
      tools/godot_slot.sh "--package-wait=$(( after_package_until - EPOCHSECONDS ))" > /dev/null 2>&1
    else
      sleep "${LAND_TURN_POLL:-2}"
    fi
    [[ "$1" != held ]] || queue_take "$2"
  done
}
look_ahead_stop() {
  [[ -f bake/look_ahead.py ]] || return 0
  python3 -m bake.look_ahead stop || echo "land.sh: the look-ahead of the last bake was not stopped (above)" >&2
}
disk_floor_held() {
  source "$(dirname "${BASH_SOURCE[0]}")/lib/disk_floor.sh"
  disk_floor_ok "$@" 2>/dev/null && return 0
  look_ahead_stop
  disk_floor_ok "$@"
}
keep_out_beside_a_package before
# --sha=SHA --name=NAME (FIX.789): the landing worktree is made here, AFTER this landing is first in the queue and the disk
# floor holds, never by the caller while it waits (2026-12-01 00:41: each queued landing held a 4-7 GB synced worktree and the
# disk filled). The worktree <main checkout>-NAME-landing on branch land1/NAME at SHA; then land.sh goes on inside it with the
# queue still held (fd 9 is inherited; LAND_QUEUE_HELD stops it being taken again), and removes the worktree once landed.
if [[ -n "$land_sha$land_name" ]]; then
  [[ -n "$land_sha" && "$land_name" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "land.sh: --sha=SHA goes with --name=NAME (letters, digits, . _ -)" >&2; exit 5; }
  exec 9>>"$common/landing-queue.lock"
  queue_take " (no worktree made yet)"
  keep_out_beside_a_package held " (no worktree made yet)"
  disk_floor_held "$main_checkout" "the landing worktree for $land_name" || exit 6
  land_wt="$(dirname "$main_checkout")/$(basename "$main_checkout")-$land_name-landing"
  git -C "$main_checkout" fetch -q "$remote" 2>/dev/null
  if [[ ! -d "$land_wt" ]]; then
    git -C "$main_checkout" worktree add -q -B "land1/$land_name" "$land_wt" "$land_sha" || { echo "land.sh: could not make $land_wt at $land_sha" >&2; exit 5; }
  fi
  [[ "$(git -C "$land_wt" rev-parse HEAD)" == "$(git -C "$main_checkout" rev-parse "$land_sha^{commit}")" ]] \
    || { echo "land.sh: $land_wt is not at $land_sha: look at it, it was not made by this call" >&2; exit 5; }
  (cd "$land_wt" && tools/worktree_setup.sh > /dev/null 2>&1)
  cd "$land_wt" && LAND_QUEUE_HELD=1 exec bash tools/land.sh "${passed[@]}" --cleanup
fi
branch="$(git symbolic-ref --short -q HEAD)"
[[ -n "$branch" && "$branch" != main ]] || { echo "land.sh: run it from a worktree on its own branch, not main" >&2; exit 5; }
[[ "$PWD" != "$main_checkout" ]] || { echo "land.sh: run it from a worktree, not the shared checkout" >&2; exit 5; }
[[ ! -e "$(git rev-parse --git-dir)/MERGE_HEAD" ]] || { echo "land.sh: a merge is in progress here; finish it first" >&2; exit 5; }
# The importer rewrites *.import files in every checkout; they are never committed. Put them back so a merge that
# brings committed .import changes does not stop on them. Any other uncommitted tracked change stops the landing.
git checkout -q -- ':(glob)**/*.import' 2>/dev/null
if ! git diff --quiet || ! git diff --cached --quiet; then
  echo "land.sh: uncommitted changes to tracked files; commit them (or leave them out) first:" >&2
  git status --short --untracked-files=no >&2
  exit 5
fi

# S1b: in a worktree, the import cache, the packs and the native libraries must be there; else set up once, or stop
# (ready_or_stop, tools/lib/machine.sh: the gate's and run_all.sh's one check).
ready_or_stop "$TMPDIR/land-ready-$$.txt" land.sh

# The branch on the remote must be in HEAD: a worktree whose local branch is behind (or beside) its pushed copy would
# land the old commits and then delete the branch (2026-11-25: FIX.632 shots landed nothing). Pull or rebase first.
if git fetch -q "$remote" "+refs/heads/$branch:refs/remotes/$remote/$branch" 2>/dev/null \
    && ! git merge-base --is-ancestor "refs/remotes/$remote/$branch" HEAD; then
  echo "land.sh: $remote/$branch ($(git rev-parse --short "refs/remotes/$remote/$branch")) is not in HEAD ($(git rev-parse --short HEAD));" >&2
  echo "         the pushed branch has commits this worktree lacks. Merge or reset to it first, then land" >&2
  exit 5
fi

# The branch must not edit CHANGELOG.md (this script writes the entry on the merge result); --no-tests must have a passing
# gate record for the branch tip, unless the diff is text only.
branch_base=""
git fetch -q "$remote" main 2>/dev/null
# Stale landing tools (FIX.705), when this call bakes and no package checked already (tools/land_package.sh checks its own start and
# sets GODOT_SLOT_PACKAGE): once, before the queue, the merge and the bake. The merge below brings main's bake/ and other tools before
# they run; only what bash runs before it, this script, can be old. --allow-stale-tools runs anyway and says so in landing.log.
if (( bake )) && [[ -z "${GODOT_SLOT_PACKAGE:-}" ]] && git rev-parse -q --verify FETCH_HEAD > /dev/null; then
  source tools/lib/stale_tools.sh
  mapfile -t stale_files < <(stale_tools . FETCH_HEAD tools/land.sh)
  if (( ${#stale_files[@]} )) && (( allow_stale )); then
    echo "$(date '+%F %T') $branch: --allow-stale-tools: tools/land.sh behind $remote/main" >> "$(git rev-parse --git-common-dir)/landing.log"
    echo "land.sh: --allow-stale-tools: running an older tools/land.sh than $remote/main's"
  elif (( ${#stale_files[@]} )); then
    stale_tools_refusal "$PWD" "$remote/main" "${#stale_files[@]}" | sed 's/^/land.sh: /' >&2; exit 5
  fi
fi
if git rev-parse -q --verify FETCH_HEAD > /dev/null; then
  branch_base="$(git merge-base FETCH_HEAD HEAD 2>/dev/null)"
  if [[ -n "$branch_base" ]] && ! git diff --quiet "$branch_base" HEAD -- CHANGELOG.md; then
    echo "land.sh: this branch edits CHANGELOG.md; land.sh writes the entry. Undo it (git checkout $branch_base -- CHANGELOG.md, commit)" >&2
    echo "         and give the entry as --changelog-file=FILE, --changelog=TEXT or a Changelog: trailer in a commit message" >&2
    exit 5
  fi
  if (( notests )) && [[ -n "$branch_base" ]] \
      && grep -q -v -E "$text_paths_re" <(git diff --raw --no-renames "$branch_base" HEAD | awk -F'\t' '{split($1, m, " "); if (m[2] != "120000" && !(m[2] == "000000" && m[1] == ":120000")) print $2}'); then
    tip="$(git rev-parse HEAD)"
    if ! record="$(python3 tools/gate_results.py show --head="$tip")"; then
      echo "land.sh: --no-tests needs a gate record for $tip: run tools/quick_gate.sh in this worktree first" >&2
      echo "         (it leaves $common/gate-results/$tip.json), or land with --gate" >&2
      exit 5
    fi
    gate_status="$(python3 -c 'import json,sys; r = json.load(sys.stdin); print(r.get("status", "?"), "dirty" if r.get("dirty") else "clean", r.get("line", ""))' <<< "$record")"
    if ! accepted="$(python3 tools/gate_results.py accept --head="$tip")"; then
      echo "land.sh: the gate record of $tip is not a pass on this commit: $gate_status" >&2
      [[ -z "$accepted" ]] || sed 's/^/land.sh: /' <<< "$accepted" >&2
      echo "         fix it and run tools/quick_gate.sh again (or land with --gate)" >&2
      exit 5
    fi
    [[ -z "$accepted" ]] || sed 's/^/land.sh: /' <<< "$accepted"
    echo "land.sh: gate record of ${tip:0:9}: passed ($(cut -d' ' -f3- <<< "$gate_status"))"
    gated_main="$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("main", ""))' <<< "$record")"
    [[ -z "$gated_main" || "$gated_main" == "$(git rev-parse FETCH_HEAD)" ]] \
      || echo "land.sh: advisory: main moved since that gate ran ($(git rev-parse --short FETCH_HEAD) now, gated against ${gated_main:0:9}); --gate would test the merge result"
  fi
fi

lock="$common/landing-lock"
log="$common/landing.log"
mine=0 prepared=""
note() { echo "land.sh: $*"; }
no_slot() {
  local refused; refused="$(tools/godot_slot.sh "--refusal=$land_began" 2>/dev/null)"
  refused="${refused#*$'\t'}"
  note "NO SLOT ($1; neither pass nor failure, nothing pushed): ${refused:-the slots left no reason (godot-slots/refused.log)}" >&2
  exit 75
}
stop_on() {
  case "$1" in
    0) return 0 ;;
    75) no_slot "$2" ;;
    5) note "$2 did not run: refused or the worktree is not ready (above); nothing pushed" >&2; exit 5 ;;
    *) note "$3" >&2; exit 1 ;;
  esac
}

# --- The MMapper half (AGT.12) -------------------------------------------------------------------------------------
mm_repo="${MMAPPER_REPO:-$(dirname "$main_checkout")/MMapper}"
mm_target="${MMAPPER_BRANCH:-mume3d}"
mm_remote="" mm_pending=0 mm_sha_line=""
mm_field='^MMapper: ([a-z][a-z0-9+.-]*://[^ ]+) ([^ ]+) ([0-9a-f]{7,40})$'
mm_norm() { sed -E 's#^git@([^:]+):#https://\1/#; s#/+$##; s#\.git$##' <<< "$1"; }
# The remote of the MMapper checkout that is $1 (a URL; aliases differ per machine), else MMAPPER_REMOTE.
mm_remote_of() {
  local name url
  if [[ -n "${MMAPPER_REMOTE:-}" ]]; then echo "$MMAPPER_REMOTE"; return 0; fi
  while read -r name; do
    url="$(git -C "$mm_repo" remote get-url "$name" 2>/dev/null)"
    [[ "$(mm_norm "$url")" == "$(mm_norm "$1")" ]] && { echo "$name"; return 0; }
  done < <(git -C "$mm_repo" remote)
  return 1
}
mm_stop() { echo "land.sh: MMapper: $*" >&2; exit 5; }
# FIX.722: does MMapper ref $1 carry the mapper's GUI (every path of MMAPPER_GUI_PATHS)?
mm_gui_paths="${MMAPPER_GUI_PATHS:-src/mainwindow src/display}"
mm_has_gui() {
  local path
  for path in $mm_gui_paths; do git -C "$mm_repo" cat-file -e "$1:$path" 2>/dev/null || return 1; done
}
# FIX.722: would $2 drop the GUI that $1 (the target) has? Then it is off the GUI line and never lands on the target.
mm_drops_gui() { mm_has_gui "$1" && ! mm_has_gui "$2"; }
# $1 base: the MMapper lines of the task records the branch's `Fixes:` trailers name, checked before the queue and any merge.
mm_check_records() {
  local file line url br sha remote wanted
  mapfile -t lines < <(python3 tools/land_stages.py records "--base=$1" \
    | while IFS= read -r file; do grep -H '^MMapper:' "$file" 2>/dev/null; done)
  [[ ${#lines[@]} -gt 0 || -n "$mmapper_flag" ]] || return 0
  [[ -d "$mm_repo/.git" || -f "$mm_repo/.git" ]] || mm_stop "the checkout $mm_repo is not there (MMAPPER_REPO); ${lines[0]:-$mmapper_flag} needs it"
  for line in "${lines[@]}"; do
    file="${line%%:*}"; line="${line#*:}"
    [[ "$line" =~ $mm_field ]] || mm_stop "$file: \`$line\` is not \`MMapper: <url> <branch> <sha>\` (the URL, never a remote alias)"
    url="${BASH_REMATCH[1]}" br="${BASH_REMATCH[2]}" sha="${BASH_REMATCH[3]}"
    remote="$(mm_remote_of "$url")" || mm_stop "$file: no remote of $mm_repo is $url (add it, or set MMAPPER_REMOTE)"
    mm_remote="$remote"
    git -C "$mm_repo" fetch -q "$remote" || mm_stop "git fetch $remote failed in $mm_repo; nothing landed"
    wanted="$remote/${mmapper_flag:-$mm_target}"
    # FIX.722: a record naming a branch off the GUI line (exp/core-backend) is checked on that branch; nothing is pushed.
    if [[ "$br" != "$mm_target" && "$br" != "$mmapper_flag" ]] && git -C "$mm_repo" rev-parse -q --verify "refs/remotes/$remote/$br" > /dev/null \
        && mm_drops_gui "refs/remotes/$remote/$mm_target" "refs/remotes/$remote/$br"; then
      wanted="$remote/$br"
      note "MMapper: $br is off the GUI line ($mm_gui_paths missing there): checked on $wanted, never pushed to $mm_target"
    fi
    git -C "$mm_repo" rev-parse -q --verify "refs/remotes/$wanted" > /dev/null || mm_stop "$wanted does not exist on $url"
    git -C "$mm_repo" merge-base --is-ancestor "$sha" "refs/remotes/$wanted" 2>/dev/null \
      || mm_stop "$file names $sha, which is not on $wanted (checked $url). Push it there first$([[ -n "$mmapper_flag" ]] || echo "; if it is on $br and not yet on $mm_target, land with --mmapper=$br")"
    note "MMapper $sha is on $wanted"
  done
  if [[ -n "$mmapper_flag" ]]; then
    [[ -n "$mm_remote" ]] || mm_remote="$(mm_remote_of "${MMAPPER_URL:-https://github.com/lachupe/MMapper.git}")" || mm_stop "no MMapper remote found; set MMAPPER_REMOTE"
    git -C "$mm_repo" fetch -q "$mm_remote" || mm_stop "git fetch $mm_remote failed in $mm_repo; nothing landed"
    git -C "$mm_repo" rev-parse -q --verify "refs/remotes/$mm_remote/$mmapper_flag" > /dev/null || mm_stop "$mm_remote/$mmapper_flag does not exist"
    git -C "$mm_repo" merge-base --is-ancestor "refs/remotes/$mm_remote/$mm_target" "refs/remotes/$mm_remote/$mmapper_flag" 2>/dev/null \
      || mm_stop "$mm_remote/$mm_target is not an ancestor of $mm_remote/$mmapper_flag (it only fast-forwards): merge $mm_target into $mmapper_flag in MMapper first"
    ! mm_drops_gui "refs/remotes/$mm_remote/$mm_target" "refs/remotes/$mm_remote/$mmapper_flag" \
      || mm_stop "$mm_remote/$mmapper_flag has no $mm_gui_paths, which $mm_target (the user's mapper) has: it is off the GUI line and is never pushed onto $mm_target (FIX.722). Name it in the record without --mmapper; it is then checked on its own branch"
    mm_pending=1
  fi
}
# Under the lock, after the gate: MMapper first (fast-forward only), then the caller pushes Indemma.
mm_push() {
  (( mm_pending )) || return 0
  git -C "$mm_repo" push -q "$mm_remote" "refs/remotes/$mm_remote/$mmapper_flag:refs/heads/$mm_target" \
    || { note "MMapper push of $mmapper_flag to $mm_remote/$mm_target refused; nothing of Indemma pushed" >&2; return 1; }
  note "MMapper: $mm_remote/$mmapper_flag pushed to $mm_target (before Indemma)"
  mm_pending=0
}
# After a landing: the checkout's target branch follows the fork; a moved head means the user's mapper binary is stale.
mm_after() {
  [[ -d "$mm_repo/.git" || -f "$mm_repo/.git" ]] || return 0
  local remote="${mm_remote:-${MMAPPER_REMOTE:-lachupe}}" old new
  git -C "$mm_repo" fetch -q "$remote" 2>/dev/null || { note "MMapper: git fetch $remote failed in $mm_repo (offline?); not updated" >&2; return 0; }
  [[ "$(git -C "$mm_repo" symbolic-ref --short -q HEAD)" == "$mm_target" ]] || { note "MMapper: $mm_repo is not on $mm_target; fetched only"; return 0; }
  old="$(git -C "$mm_repo" rev-parse --short HEAD)"
  ! mm_drops_gui HEAD "refs/remotes/$remote/$mm_target" \
    || { note "MMapper: $remote/$mm_target has no $mm_gui_paths; $mm_repo stays at $old with the GUI (FIX.722): the user's call" >&2; return 0; }
  git -C "$mm_repo" merge -q --ff-only "refs/remotes/$remote/$mm_target" 2>/dev/null \
    || { note "MMapper: $mm_target could not fast-forward from $remote (local changes or commits in the way); left as it was" >&2; return 0; }
  new="$(git -C "$mm_repo" rev-parse --short HEAD)"
  if [[ "$old" != "$new" ]]; then note "MMapper: $mm_target moved $old -> $new; rebuild needed: ninja -C $mm_repo/build-frontend mmapper"
  else note "MMapper: $mm_target is at $new (no rebuild needed)"; fi
}

# AGT.12: the records' MMapper lines (and --mmapper) are checked now, before the queue, the merge and the gate.
[[ -n "$branch_base" || -z "$mmapper_flag" ]] || mm_stop "--mmapper needs origin/main to compare against"
if [[ -n "$branch_base" ]]; then
  # FEAT.648: a branch made before the records left main carries its record changes to the records branch, and drops them.
  if ! carried="$(python3 tools/records.py carry "--onto=$(git rev-parse FETCH_HEAD)")"; then
    note "the branch's record changes could not be carried to the records branch (tools/records.py carry, above); nothing landed, run land.sh again" >&2
    exit 4
  fi
  case "$carried" in *" 0 record paths"*) ;; *) note "$carried; the branch's records left it in one commit" ;; esac
  unknown_ids="$(python3 tools/land_stages.py unknown "--base=$branch_base")" && unknown_rc=0 || unknown_rc=$?
  if (( unknown_rc == 1 )); then
    note "the branch's Fixes: trailers name tickets no record holds: $(paste -sd' ' <<< "$unknown_ids"); nothing landed" >&2
    exit 5
  elif (( unknown_rc != 0 )); then
    note "RED: the records branch could not be read, the Fixes: trailers are not checked; the code lands, its stages may need the call stage_landed names" >&2
  fi
  if (( unknown_rc != 2 )); then
    untrailed="$(python3 tools/land_stages.py untrailed "--base=$branch_base" "--branch=$branch" "--remote=$remote")" && untrailed_rc=0 || untrailed_rc=$?
    if (( untrailed_rc == 3 )); then
      note "$untrailed; nothing landed" >&2
      exit 5
    elif (( untrailed_rc != 0 )); then
      note "RED: tools/land_stages.py untrailed failed (exit $untrailed_rc), the branch's records are not checked for a Fixes: or Root: trailer" >&2
    fi
  fi
  mm_check_records "$branch_base"
fi
release() {
  if (( mine )); then
    mv -T "$lock" "$prepared" || { note "cannot release $lock" >&2; exit 2; }
    mine=0
    note "lock released"
  fi
  [[ -z "$prepared" ]] || rm -rf -- "$prepared"
  prepared=""
}
drop_landed_branches() {
  local added sha ref leases=() refs=() said=()
  added="$(git rev-list "$1..HEAD")" || return 0
  while read -r sha ref; do
    case "$ref" in refs/heads/main|refs/heads/release|refs/heads/ledger) continue ;; esac
    [[ -n "$sha" ]] && grep -qx "$sha" <<< "$added" || continue
    echo "${ref#refs/heads/} $sha" >> "$common/landed-branches.log"
    leases+=("--force-with-lease=$ref:$sha") refs+=(":$ref") said+=("${ref#refs/heads/}@${sha:0:10}")
  done <<< "$2"
  (( ${#refs[@]} )) || return 0
  if git push -q "${leases[@]}" "$remote" "${refs[@]}"; then note "landed, so removed from $remote: ${said[*]}"
  else note "some landed branches stay on $remote (git, above), of: ${said[*]}" >&2; fi
}
store_upload_pid="" store_upload_log="" store_upload_started=0 store_upload_ran=0
stop_store_upload() {
  [[ -n "$store_upload_pid" ]] || return 0
  if kill -0 "$store_upload_pid" 2>/dev/null; then
    kill -TERM -- "-$store_upload_pid" 2>/dev/null || kill -TERM "$store_upload_pid" 2>/dev/null || true
    wait "$store_upload_pid" 2>/dev/null || true
  fi
  store_upload_pid=""
}
start_store_upload() {
  (( ! dry )) || return 0
  mapfile -t _old_ulogs < <(ls -1t "$common"/store-upload-*.log 2>/dev/null | tail -n +11)
  (( ${#_old_ulogs[@]} == 0 )) || rm -f -- "${_old_ulogs[@]}"
  store_upload_log="$common/store-upload-${branch//\//-}-$$.log"
  setsid bash -c 'tools/store.sh upload-world' > "$store_upload_log" 2>&1 < /dev/null 8>&- 9>&- &
  store_upload_pid=$!
  store_upload_started=$EPOCHSECONDS
  store_upload_ran=1
  note "store upload started in background (pid $store_upload_pid, log $store_upload_log)"
}
wait_store_upload() {
  [[ -n "$store_upload_pid" ]] || return 0
  local rc=0 elapsed=0 limit="${STORE_UPLOAD_TIMEOUT:-1800}"
  while kill -0 "$store_upload_pid" 2>/dev/null; do
    elapsed=$(( EPOCHSECONDS - store_upload_started ))
    if (( elapsed >= limit )); then
      stop_store_upload
      note "store upload TIMED OUT after ${elapsed}s (limit ${limit}s, log $store_upload_log); run land.sh again" >&2
      return 1
    fi
    sleep 0.2
  done
  wait "$store_upload_pid" || rc=$?
  elapsed=$(( EPOCHSECONDS - store_upload_started ))
  store_upload_pid=""
  if (( rc != 0 )); then
    note "store upload FAILED after ${elapsed}s (exit $rc, log $store_upload_log): $(tail -n 3 "$store_upload_log" 2>/dev/null | tr '\n' ' ')" >&2
    return 1
  fi
  note "store upload finished in ${elapsed}s"
  return 0
}
send_world_files() {
  [[ "${INDEMMA_WORLD_FILES:-on}" != off && -f "$main_checkout/tools/store_world_files.py" ]] || return 0
  local file_log="$common/world-files-$$.log" last _old_flogs
  last="$(ls -1t "$common"/world-files-*.log 2>/dev/null | head -n 1)"
  if [[ -n "$last" ]] && [[ "$(tail -n 1 "$last")" != "world-files: done" ]]; then
    note "the last run of the bakes' release files has not finished or had a fault ($last); this one sends what is missing" >&2
  fi
  mapfile -t _old_flogs < <(ls -1t "$common"/world-files-*.log 2>/dev/null | tail -n +10)
  (( ${#_old_flogs[@]} == 0 )) || rm -f -- "${_old_flogs[@]}"
  (cd "$main_checkout" && setsid tools/store.sh world-files --send > "$file_log" 2>&1 < /dev/null 8>&- 9>&- &)
  note "the bake's release file is sent in the background (log $file_log)"
}
world_commit_changed() {
  python3 - "$1" <<'PY' 2>/dev/null
import json, subprocess, sys
def w(rev):
    r = subprocess.run(["git", "show", f"{rev}:data/store.json"], capture_output=True, text=True)
    if r.returncode != 0:
        return ""
    return ((json.loads(r.stdout).get("packs") or {}).get("world") or {}).get("commit") or ""
base_w, head_w = w(sys.argv[1]), w("HEAD")
sys.exit(0 if head_w and head_w != base_w else 1)
PY
}
verify_store_record() {
  [[ -f tools/store_check.py && -f data/store.json ]] || return 0
  local extra=()
  if (( store_upload_ran )) || world_commit_changed "$base"; then
    extra=(--strict-world)
  fi
  python3 tools/store_check.py verify-record "${extra[@]}" 8>&- 9>&-
}
cleanup_exit() { stop_store_upload; (( pushed )) || undo_changelog; release; land_turn_release; }
# The CHANGELOG entry (tools/changelog_add.py): the file and/or the text when given, else the branch's Changelog: trailers (the
# commits that are not on main: $1..HEAD, merges excluded), as one commit; rolls the old entries (tools/changelog_roll.py).
pre_changelog="" pushed=0
add_changelog() {
  local args=() titles
  [[ -z "$changelog_file" ]] || args+=("--file=$changelog_file")
  [[ -z "$changelog_text" ]] || args+=("--text=$changelog_text")
  [[ -n "$changelog_file$changelog_text" ]] || args+=("--trailers-from=$1..HEAD")   # an explicit file/text wins over trailers
  titles="$(python3 tools/changelog_add.py "${args[@]}")" || return 1
  if [[ -z "$titles" ]]; then note "no CHANGELOG entry (no --changelog-file, --changelog or Changelog: trailer)"; return 0; fi
  git add CHANGELOG.md && git -c user.email="${LAND_EMAIL:-lachupe@gmail.com}" commit -q -m "CHANGELOG: $(head -1 <<< "$titles")" \
    && note "CHANGELOG entry written: $(head -1 <<< "$titles")"
}
# After the push, the landed tickets go to the pipeline stage `shots` on the records branch (tools/land_stages.py: the records
# a landed commit's `Fixes:` trailer names get `landed: <sha> <day>`; a subject or body naming an id lands nothing, FIX.791).
# The landing stands whatever happens here: a failure is noted, and the stage can be written again with the same call.
stage_pending=""
stage_landed() {
  local moved head attempt
  head="$(git rev-parse HEAD)"
  for attempt in 1 2 3; do
    if moved="$(python3 tools/land_stages.py --base="$1" --head="$head")"; then
      [[ -n "$moved" ]] && note "ticket stages written on the records branch: $(cut -d' ' -f1 <<< "$moved" | paste -sd' ')"
      stage_pending=""
      return 0
    fi
    stage_pending="python3 tools/land_stages.py --base=$1 --head=$head"
    [[ "${2:-}" == once ]] && return 0
    (( attempt == 3 )) || sleep $(( attempt * 10 ))
  done
  note "RED: tools/land_stages.py failed 3 times; no ticket moved to shots. From any checkout run: $stage_pending" >&2
  python3 -B tools/status.py say --to=coordinator "Landing $(git rev-parse --short HEAD): its ticket stages were not written on the records branch. Run: $stage_pending" > /dev/null 2>&1 \
    || note "RED: the status board could not be told either" >&2
  return 0
}
undo_changelog() {
  [[ -n "$pre_changelog" && "$(git rev-parse HEAD 2>/dev/null)" != "$pre_changelog" ]] || return 0
  git reset -q --hard "$pre_changelog" && note "the CHANGELOG commit was taken back (nothing landed)" >&2
}
trap cleanup_exit EXIT
trap 'cleanup_exit; exit 130' INT TERM

# The queue: held for the whole landing (released when this process ends, however it ends). The tests get fd 9
# closed, so a stray test process can't keep it.
if [[ "${LAND_QUEUE_HELD:-}" != 1 ]]; then
  exec 9>>"$common/landing-queue.lock"
  queue_take ""
  keep_out_beside_a_package held ""
fi
echo "$session $(date '+%Y-%m-%d %H:%M') $branch (land.sh pid $$)" > "$common/landing-queue.owner"
note "first in the landing queue"
(( dry || (notests && ! bake) )) || look_ahead_stop
# Everything this landing starts gets Godot slots and its probe even while a package is live (tools/godot_slot.sh,
# bake/release.sh): a package waits behind the queue's holder, so holding the holder back deadlocked the two (2026-11-16).
export LANDING_QUEUE_HELD=1

take_lock() {
  local deadline=$(( $(date +%s) + wait_min * 60 )) owner pid host start age local_host born
  born="$(proc_start "$$")"
  local_host="$(< /proc/sys/kernel/hostname)"
  [[ -n "$born" && -n "$local_host" ]] || { note "missing lock identity" >&2; return 1; }
  prepared="$(mktemp -d "$lock.preparing.XXXXXXXX")" || return 1
  printf '%s %s %s (land.sh pid %s start %s host %s)\n' "$session" "$(date '+%Y-%m-%d %H:%M')" "$branch" "$$" "$born" "$local_host" > "$prepared/owner" || return 1
  while true; do
    mv -nT "$prepared" "$lock" || return 1
    [[ -d "$prepared" ]] || { mine=1; return 0; }
    owner="$(cat "$lock/owner" 2>/dev/null)"
    pid="$(sed -n 's/.*(land.sh pid \([0-9]*\) start \([0-9]*\) host \([^)]*\)).*/\1/p' <<<"$owner")"
    start="$(sed -n 's/.*(land.sh pid \([0-9]*\) start \([0-9]*\) host \([^)]*\)).*/\2/p' <<<"$owner")"
    host="$(sed -n 's/.*(land.sh pid \([0-9]*\) start \([0-9]*\) host \([^)]*\)).*/\3/p' <<<"$owner")"
    if [[ -n "$pid" && -n "$start" && "$host" == "$local_host" && "$(proc_start "$pid")" != "$start" ]]; then
      local aside="$lock.stale-$(date +%Y%m%d-%H%M%S)-${prepared##*.}"
      mv -T "$lock" "$aside" 2>/dev/null && {
        note "a dead land.sh's lock moved aside to $aside: ${owner:-no owner}" >&2
        echo "$(date '+%Y-%m-%d %H:%M:%S') stale lock moved aside by \"$session\": $owner" >> "$log"
        continue
      }
    fi
    age=$(( ($(date +%s) - $(stat -c %Y "$lock" 2>/dev/null || date +%s)) / 60 ))
    (( age < 15 )) || note "the lock is ${age} min old: ${owner:-no owner file}. Ask its owner; not removed." >&2
    if (( $(date +%s) >= deadline )); then
      note "lock still held after ${wait_min} min: ${owner:-no owner file}" >&2; return 1
    fi
    sleep 15
  done
}

# A merge conflicting in tests/architecture_allowlist.json and architecture_smoke.gd is merged by tools/merge_allowlist.py
# (counts three-way, the lower of two changes; both blocks of the smoke test kept). CHANGELOG.md never conflicts (the branch
# does not edit it). Any other conflict stays for the session.
absorb_records() {
  local first="$1" from="$2"
  grep -q . <(git ls-tree -r --name-only "$first" -- docs/tasks docs/adr docs/plan docs/decisions TODO.md) && return 0
  grep -q . <(git ls-files -- docs/tasks docs/adr docs/plan docs/decisions TODO.md) || return 0
  python3 tools/records.py absorb "--from=$from" | sed 's/^/land.sh: /' || return 1
  [[ -e "$(git rev-parse --git-dir)/MERGE_HEAD" ]] || git commit -q --amend --no-edit
}
finish_conflicted_merge() {
  local git_dir unmerged line; git_dir="$(git rev-parse --git-dir)"
  [[ -e "$git_dir/MERGE_HEAD" ]] || return 1
  absorb_records HEAD MERGE_HEAD || return 1
  while IFS= read -r line; do note "$line"; done < <(resolve_script_conflicts)
  unmerged="$(git diff --name-only --diff-filter=U)"
  [[ -z "$unmerged" ]] || return 1
  git commit -q --no-edit && note "conflicts in the architecture allowlist or the fact registry resolved by script"
}

# After a merge: the merge result's own checks.
check_merge() {
  if grep -q . <(git ls-files -- docs/tasks docs/adr docs/plan docs/decisions TODO.md) \
      && ! grep -q . <(git ls-tree -r --name-only "${base:-HEAD}" -- docs/tasks docs/adr docs/plan docs/decisions TODO.md); then
    note "the merge result holds records ($(git ls-files -- docs/tasks docs/adr docs/plan docs/decisions TODO.md | head -3 | paste -sd' ')); they live on the records branch; nothing pushed" >&2
    return 1
  fi
  # The fact registry on the merge result (FIX.900): two branches can each pass its unchecked-row ceiling and fail it together.
  # Only when the merge result differs from main in a registry file or in code a fact can name (the check costs ~25 s, and a
  # text landing cannot move a row's ceiling): $base is main as fetched this round.
  if [[ -f docs/contracts/facts.json && -f tools/facts.py ]] \
      && grep -q -E '^docs/contracts/facts\.json$|^(bake|tools|src)/.*\.(py|gd)$' <(git diff --name-only "${base:-HEAD}" HEAD); then
    python3 tools/facts.py check >&2 || { note "tools/facts.py check refused the merge result (above); nothing pushed" >&2; return 1; }
  fi
  if [[ -f data/asset-provenance.json ]] \
      && grep -q -E '^data/(asset-provenance|store|house_kit/materials)\.json$|^assets/' <(git diff --name-only "${base:-HEAD}" HEAD); then
    python3 tools/store_check.py provenance >&2 || { note "a recorded hash is not the installed file's, or the house layers are not the recorded pack's (above; FIX.605): push the pack or tools/store.sh provenance --record; nothing pushed" >&2; return 1; }
  fi
}

# The tests the merge's changes against main need (tools/pick_tests.py), or the whole fast tier (--all-fast), then
# the named tests; --full runs every test. The picked names and the suggested map-tier tests go to the landing log.
picked=""
pick() {
  local out
  out="$(python3 tools/pick_tests.py --base="$1" --head=HEAD --format=land)" || return 1
  picked="$(head -1 <<< "$out")"
  suggested="$(grep '^# suggested' <<< "$out" | sed 's/^# suggested (map tier): //')"
  note "picked for the changes against main: ${picked:-none}"
  result="${result/picked tests/picked tests ($(tr ',' '\n' <<< "$picked" | grep -c .))}"
  [[ -z "$suggested" ]] || note "suggested, not run (map tier; name them with --tests= to run them): $suggested"
}
quick_gate() {
  local since code said name
  local -a extra=() names=()
  IFS=, read -ra names <<< "$tests"
  for name in "${names[@]}"; do extra+=("--add-test=$name"); done
  since="$(date +%s)"
  GATE_MAIN_REF="$1" tools/quick_gate.sh "--base=$1" "${extra[@]}" 8>&- 9>&- || return "$?"
  said="$(python3 tools/gate_results.py accept --head=HEAD "--since=$since" "--phase=${GATE_PHASE:-}")"
  code=$?
  while IFS= read -r line; do [[ -z "$line" ]] || note "$line"; done <<< "$said"
  return "$code"
}

retest_gate() {
  local -a names=()
  local said code name
  said="$(python3 tools/gate_retest.py --names "--postpone=$postpone")"; code=$?
  if (( code == 3 )); then
    [[ -z "$postpone" ]] || { note "nothing can be postponed before a whole gate has run" >&2; return 5; }
    note "no finished gate of this world yet: every test runs"
    quick_gate "$1"; return
  fi
  (( code == 0 )) || return 5
  IFS=, read -ra names <<< "$tests"
  mapfile -t names < <(printf '%s\n' scripts_compile_smoke "$said" "${names[@]}" | awk 'NF && !seen[$0]++')
  result="${#names[@]} test(s) again, the others passed in the whole gate"
  note "tests only, no bake: ${names[*]}"
  GATE_MAIN_REF="$1" tools/quick_gate.sh "--base=$1" "${names[@]}" 8>&- 9>&- || return "$?"
  said="$(python3 tools/gate_retest.py "--postpone=$postpone")"; code=$?
  while IFS= read -r name; do note "$name"; done <<< "$said"
  return "$code"
}

run_named_tests() {
  local -a names=()
  IFS=, read -ra names <<< "$1"
  tests/run_all.sh "${names[@]}" 8>&- 9>&-
}

run_changed_scripts() {
  local file name
  local -a names=(scripts_compile_smoke) changed=()
  mapfile -t changed < <(git diff --name-only "$1" -- '*.gd') || return 1
  (( ${#changed[@]} )) || return 0
  source tools/lib/gate_phase.sh
  for file in "${changed[@]}"; do
    name="$(basename "$file" .gd)"
    [[ "$file" == "tests/$name.gd" && -f "$file" && "$name" != scripts_compile_smoke ]] && ! reads_world "$name" && names+=("$name")
  done
  run_named_tests "$(IFS=,; echo "${names[*]}")"
}

run_owed() {
  local map
  map="$(python3 tools/store_paths.py map 2>/dev/null)"
  tools/preflight.sh "--owed=$owed" "--out=$(dirname "$owed")/preflight-owed" ${map:+"--map=$map"} ${checks_warn:+"$checks_warn"} ${rehearsal_warn:+"$rehearsal_warn"} 8>&- 9>&-
}

run_tests() {
  if (( retest && ! ${gated_before_bake:-0} )) && [[ -z "${GATE_PHASE:-}" ]]; then retest_gate "$1"
  elif (( full )); then tests/run_all.sh --tier=all --no-cache 8>&- 9>&-
  elif (( gate )); then quick_gate "$1"
  elif (( ! notests )); then
    if (( allfast )); then
      tests/run_all.sh --tier=fast 8>&- 9>&- || return
    else
      pick "$1" || return 1
      run_named_tests "$picked" || return
    fi
    [[ -z "$tests" ]] || run_named_tests "$tests"
  fi
}
result="picked tests"; (( allfast )) && result="fast tier"; (( notests )) && result="no tests"; (( full )) && result="full suite"
(( gate )) && result="quick gate"
[[ -n "$tests" ]] && result="$result + $tests"

replan=0; stale_map=()
for round in 1 2 3; do
  # 1. Main into the branch, outside the lock.
  git fetch -q "$remote" main || { note "fetch from $remote failed" >&2; exit 4; }
  base="$(git rev-parse FETCH_HEAD)"
  # The importer writes a .uid beside each new script; once main commits the same file, the untracked copy here
  # would stop the merge. They are generated, so the untracked ones main has are removed first.
  comm -12 <(git ls-files --others --exclude-standard -- '*.uid' | sort) \
           <(git ls-tree -r --name-only "$base" | grep '\.uid$' | sort) | xargs -r rm -f --
  before_merge="$(git rev-parse HEAD)"
  if ! git merge --no-edit -q "$base" && ! finish_conflicted_merge; then
    note "merge conflict with $remote/main; resolve it in $PWD and run land.sh again:" >&2
    git diff --name-only --diff-filter=U >&2
    exit 3
  fi
  absorb_records HEAD^1 HEAD^2 || { git reset -q --hard "$before_merge"
    note "the records $remote/main still holds could not go to the records branch (tools/records.py absorb, above); nothing landed" >&2
    exit 1; }
  if (( bake )); then
    python3 tools/preflight.py map-lineage 8>&- 9>&- || { note "map lineage check failed; nothing baked or pushed" >&2; exit 1; }
  fi
  check_merge || exit 1
  regen_said="$(regenerate_shared_lists "$common/regenerate.log")" && regen_rc=0 || regen_rc=$?
  if (( regen_rc != 0 )); then
    note "regenerating the shared lists failed: $regen_said (regenerate.log in the git common dir); nothing pushed" >&2; exit 1
  fi
  [[ -z "$regen_said" ]] || note "$regen_said"
  # What the merge brought in (store packs, native sources, assets) is not here yet, and a test that loads one fails
  # (space_model_smoke on the lighthouse .glb, 2026-10-05; the verifier's store.json-only commits, 2026-10-24): one call
  # pulls, restores and imports what the diff needs (tools/sync_checkout.sh owns the rule).
  tools/sync_checkout.sh "--from=$before_merge"; synced=$?
  if (( synced == 75 )); then
    git reset -q --hard "$before_merge"
    no_slot "the import of what the merge brought; the merge is taken back, so the next run imports it"
  elif (( synced )); then note "tools/sync_checkout.sh did not finish (above): the tests below may fail for that reason" >&2; fi
  mapfile -t touched < <(git diff --name-only "$base"...HEAD)
  if (( ${#touched[@]} )) && [[ -x tools/claim.sh ]] && ! tools/claim.sh --check "${touched[@]}"; then
    note "the files above are claimed by another session: make sure it knows (tools/status.py say) before this lands" >&2
  fi
  # The bake, decided here (the user, 2026-11-07: "land.sh recognizes when baking is required and when not"). bake/needs.py on
  # the merge result is the one answer: fresh (0) lands with the gate alone; anything else needs a bake, which --bake runs here
  # (bake/release.sh --run, its own verify at the end, then one commit of what the manifest lists); without --bake it
  # stops and says so (exit 5), nothing pushed. Round 1 decides; a later round again only when main brought a bake input.
  if (( round == 1 || replan )) && [[ -f bake/needs.py ]]; then
    stale_map=(); held_map="$(python3 tools/store_paths.py map 2>/dev/null)" && [[ -e "$held_map/map.txt" ]] && stale_map=(--map "$held_map")
    stale="$(python3 -m bake.needs "${stale_map[@]}" 2>&1)"; fresh=$?; needs_said=$fresh
    if (( fresh == 0 )) && [[ -f tools/store_check.py ]]; then
      pending_line="$(python3 tools/store_check.py world-pending 2>&1)"; pending=$?
      if (( pending == 3 || pending == 4 )); then
        fresh=1; stale="data/world is ${pending_line%%$'\n'*}"
      elif (( pending == 0 )); then
        note "REFUSED: data/world is fresh against the merge result but ${pending_line%%$'\n'*}" >&2
        note "a verified world the store does not record yet never lands as fresh: tools/publish_pending.sh NAME publishes it; nothing pushed" >&2
        exit 5
      fi
    fi
    if (( fresh == 0 )); then
      note "no bake needed: data/world is fresh against the merge result"
    elif (( needs_said == 1 && ! bake )) && held="$(python3 -m bake.needs "${stale_map[@]}" --beyond-pending 2>&1)"; then
      note "no bake now: ${held%%$'\n'*} (data/world/bake_pending.json; the next landing with --bake makes it)"
    elif (( needs_said == 1 && defer_bake && ! bake )); then
      python3 -m bake.needs "${stale_map[@]}" --defer || { note "recording the deferred bake failed; nothing pushed" >&2; exit 1; }
      git add -- data/world/bake_pending.json
      git -c user.email=lachupe@gmail.com commit -q -m "Bake deferred for the landing of $branch: ${stale%%$'\n'*}" || note "the deferred bake was already recorded"
      note "bake deferred (--defer-bake): ${stale%%$'\n'*}; the next landing with --bake makes it"
    elif (( ! bake )); then
      note "this landing needs a bake: ${stale%%$'\n'*}; run it again with --bake (nothing pushed)" >&2; exit 5
    else
      after_bake=after
      if [[ -n "$bake_first" ]] && git cat-file -e "$bake_first^{commit}" 2>/dev/null; then
        after_bake=""
        note "the kept bake goes on first; the whole gate runs once, after it"
        run_changed_scripts "$bake_first"
        stop_on "$?" "the changed scripts' tests before the bake" "tests failed (the changed scripts) before the bake; nothing baked, nothing pushed"
      else
        GATE_PHASE=before run_tests "$base"
        stop_on "$?" "$result before the bake" "tests failed ($result) before the bake; nothing baked, nothing pushed"
      fi
      gated_before_bake=1
      push_args="--take-mine --only=world --stage-only"
      release_args=(--run ${bake_resume:+"--resume=$bake_resume"} ${bake_from:+"--from=$bake_from"} ${bake_manual:+"$bake_manual"} ${bake_record:+"--kept-record=$bake_record"})
      note "a bake is needed (${stale%%$'\n'*}): bake/release.sh ${release_args[*]}"
      disk_floor_held "$PWD" "the release bake for $branch" || exit 6
      if [[ -n "${GODOT_SLOT_PACKAGE:-}" && -n "${MACHINE_LEASE:-}" ]]; then
        python3 -B tools/machine_lease.py take "$MACHINE_LEASE" 8>&- 9>&- || note "the machine is not held for $MACHINE_LEASE (above); the bake goes on"
      fi
      RELEASE_PUSH_ARGS="$push_args" bake/release.sh "${release_args[@]}" 8>&- 9>&-; baked=$?
      (( baked != 75 )) || no_slot "the release bake; the kept run is named above"
      (( baked == 0 )) || { note "the release bake failed (above; a kept run is named there); nothing pushed" >&2; exit 1; }
      bake_resume="" bake_from="" bake_manual=""
      made_by="Release bake for the landing of $branch (world, store push)"
      mapfile -t baked < <(python3 -m bake.bake_inputs commits | tr ' ' '\n')
      for f in "${baked[@]}" data/store.json; do [[ -e "$f" ]] && git add -- "$f"; done
      git rm -q --ignore-unmatch -- data/world/bake_pending.json
      git -c user.email=lachupe@gmail.com commit -q -m "$made_by" || note "the bake changed nothing to commit"
      python3 -m bake.needs "${stale_map[@]}" > /dev/null 2>&1 || { note "data/world still needs a bake after the bake (bake/needs.py); nothing pushed" >&2; exit 1; }
      start_store_upload
    fi
  fi

  if [[ -z "$store_upload_pid" ]] && (( ! dry )) && [[ -f tools/store_check.py && -f data/store.json ]] \
      && world_commit_changed "$base" \
      && ! python3 tools/store_check.py verify-record --strict-world --quiet 8>&- 9>&-; then
    start_store_upload
  fi

  # 2. The tests, outside the lock (tests/run_all.sh: at NICE, GATE_JOBS at a time, each under a timeout). The first round
  # runs everything asked for; a later round, after main moved meanwhile, runs the fast tier against the new merge
  # (the branch's own tests have passed; what changed is main, whose own landings ran their tests). On a busy day the
  # full rerun every round never got to land (2026-10-01).
  if (( round == 1 )); then
    if (( ${gated_before_bake:-0} )); then
      GATE_PHASE="$after_bake" run_tests "$base"
      stop_on "$?" "$result after the bake" "$([[ -n "$after_bake" ]] && echo "the tests that read the baked world failed" || echo "tests failed") ($result); nothing pushed"
    else
      run_tests "$base"
      stop_on "$?" "$result" "tests failed ($result); nothing pushed"
    fi
  elif (( gate )); then
    quick_gate "$base"
    stop_on "$?" "the quick gate on the moved main" "the quick gate failed after merging the moved main; nothing pushed"
  elif (( ! notests )); then
    if (( allfast )); then
      tests/run_all.sh --tier=fast 8>&- 9>&-
      stop_on "$?" "the fast tier on the moved main" "fast tier failed after merging the moved main; nothing pushed"
    else
      pick "$base" && run_named_tests "$picked"
      stop_on "$?" "the picked tests on the moved main" "picked tests failed after merging the moved main; nothing pushed"
    fi
  fi
  if [[ -s "$owed" ]]; then
    note "the preflight checks the package owes ($(wc -l < "$owed") parts) run before the landing"
    run_owed
    stop_on "$?" "the owed preflight" "the owed preflight checks are red (above); nothing pushed"
  fi
  if [[ -f tools/release_check.py ]]; then
    python3 tools/release_check.py "--base=$base" 8>&- 9>&-
    stop_on "$?" "the release closure check" "the release closure check failed (above); nothing pushed"
  fi
  if (( dry )); then note "dry run: merged $remote/main and passed $result; stopping before the lock"; exit 0; fi
  wait_store_upload || exit 1

  # 3. Under the lock: main must still be what was merged and tested.
  take_lock || exit 2
  note "lock taken (round $round)"
  git fetch -q "$remote" main || { note "fetch from $remote failed" >&2; exit 4; }
  moved="$(git rev-parse FETCH_HEAD)"
  if [[ "$moved" != "$base" ]]; then
    # What moved main meanwhile: if it is only text (*.md, docs/: the coordinator's CHANGELOG entries, task notes),
    # the tested tree's code is unchanged, so merge it under the lock and push without another round. Main moved
    # every few minutes on 2026-10-01 by such commits, and code landings starved (the performance session's idea).
    # Likewise when main's new commits touch none of this branch's files (a hand landing past the queue).
    mapfile -t main_moved < <(git diff --name-only "$base" "$moved")
    moved_code=0
    ! list_holds_code "${main_moved[@]}" || moved_code=1
    overlap="$(comm -12 <(printf '%s\n' "${main_moved[@]}" | sort -u) <(printf '%s\n' "${touched[@]}" | sort -u))"
    if ! list_holds_code "${main_moved[@]}" || [[ -z "$overlap" ]]; then
      pre_moved_merge="$(git rev-parse HEAD)"
      if git merge --no-edit -q "$moved" || finish_conflicted_merge; then
        absorb_records HEAD^1 HEAD^2 || { git reset -q --hard "$pre_moved_merge"
          note "the records the moved main still held could not go to the records branch (tools/records.py absorb, above); nothing pushed" >&2
          release; exit 1; }
        # A refusal of the records or of the fact registry on the merge result (main brought rows while the tests ran) is a
        # refusal, not a conflict: nothing is pushed and the branch goes back to what was tested.
        check_merge || { git reset -q --hard "$pre_moved_merge"; release; exit 1; }
        pre_regen="$(git rev-parse HEAD)"
        regen_said="$(regenerate_shared_lists "$common/regenerate.log")" && regen_rc=0 || regen_rc=$?
        if (( regen_rc != 0 )); then
          git reset -q --hard "$pre_moved_merge"; note "regenerating the shared lists failed on the moved main: $regen_said; nothing pushed" >&2; release; exit 1
        fi
        again=()
        [[ "$(git rev-parse HEAD)" == "$pre_regen" ]] || again+=("the lists were stale after the moved main merged")
        # Not text: what main brought may be a bake input this branch does not touch (the Codex review, 2026-11-28). The planner
        # answers on the actual merge result; stale there means the tested world is not this tree's: plan again next round.
        if list_holds_code "${main_moved[@]}" && [[ -f bake/needs.py ]] \
            && ! python3 -m bake.needs "${stale_map[@]}" > /dev/null 2>&1; then
          again+=("main moved by a bake input while the tests ran (bake/needs.py on the merge result)"); replan=1
        fi
        if (( ${#again[@]} )); then
          note "${again[*]}: going round again"
          git reset -q --hard "$pre_moved_merge"; release; continue
        fi
        if list_holds_code "${main_moved[@]}"; then result="$result, not retested after main moved by other files"; fi
        note "main moved by text or by files this branch does not touch; merged under the lock without another test round"
      else
        note "main moved by text only, but the merge conflicts; merging again" >&2
        git merge --abort 2>/dev/null; release; replan=$(( replan || moved_code )); continue
      fi
    else
      note "main moved while the tests ran; merging again"
      release
      replan=$(( replan || moved_code ))
      continue
    fi
  fi

  # 4. The CHANGELOG entry, now that the gate has passed and the lock is ours: one commit on the merge result, undone
  # when the push does not happen (a failed landing leaves no CHANGELOG commit to conflict with the retry).
  pre_changelog="$(git rev-parse HEAD)"
  if ! add_changelog "$moved"; then
    note "the CHANGELOG entry could not be written; nothing pushed" >&2; undo_changelog; exit 1
  fi

  # 5. The push (MMapper's half first, AGT.12).
  wait_store_upload || { undo_changelog; exit 1; }
  if ! verify_store_record; then
    undo_changelog
    note "REFUSED: origin store lacks the commit(s) data/store.json names (above); nothing pushed" >&2; exit 1
  fi
  if ! mm_push; then undo_changelog; exit 4; fi
  heads_before="$(git ls-remote --heads "$remote")" || note "the branches of $remote could not be listed; the landed ones stay there" >&2
  if ! git push -q "$remote" HEAD:main; then
    undo_changelog
    note "push refused; run land.sh again" >&2; exit 4
  fi
  pushed=1
  landed="$(git rev-parse --short HEAD)"
  stage_landed "$moved" once
  if [[ "$remote" == origin && "$(git -C "$main_checkout" symbolic-ref --short -q HEAD)" == main && ! -e "$common/MERGE_HEAD" ]]; then
    old_main="$(git -C "$main_checkout" rev-parse HEAD)"
    git -C "$main_checkout" fetch -q origin
    tools/sync_checkout.sh "--guard=$main_checkout" >&2; guard_code=$?
    if (( guard_code )); then
      checkout_behind="a game or the editor runs from the shared checkout, or its guard failed (tools/sync_checkout.sh --guard, above): moving the code under a running game breaks it"
    elif ff_said="$(git -C "$main_checkout" merge -q --ff-only origin/main 2>&1)"; then
      # The game in the shared checkout loads only what Godot has imported (a landed Meshy ranger drew as capsules,
      # 2026-10-05): pull, restore and import what the landing changed, the import in the background.
      ( cd "$main_checkout" && tools/sync_checkout.sh "--from=$old_main" --background --workflow ) \
        || checkout_behind="tools/sync_checkout.sh in the shared checkout did not finish (its NOT FINISHED line above)"
    else
      # FIX.740: git's own words name the files in the way; never a quiet note (the user's checkout sat 10 commits behind).
      while IFS= read -r line; do note "RED: $line" >&2; done <<< "$ff_said"
      checkout_behind="the shared checkout's main could not fast-forward (git, above)"
    fi
  fi
  mm_after
  # How far the verifier is behind (TEST.13 owns the verifier; this line is information only).
  verifier_line=""
  if seen="$(cat "$common/verifier/last-seen" 2>/dev/null)" && [[ -n "$seen" ]]; then
    if behind="$(git rev-list --count "$seen..HEAD" 2>/dev/null)"; then
      verifier_line="; verifier last saw ${seen:0:9}, $behind commit(s) behind"
    else verifier_line="; verifier last saw ${seen:0:9} (not an ancestor)"; fi
  else verifier_line="; verifier: no last-seen head"; fi
  echo "$(date '+%Y-%m-%d %H:%M:%S') $landed $branch \"$session\" $result$verifier_line" >> "$log"
  note "landed $landed ($result)${verifier_line}"
  python3 -B tools/status.py event landed "landed=$landed" "branch=$branch" "result=$result" > /dev/null || true
  # FEAT.398 (ADR 0161): after a release bake, the asset list of this release (every installed piece, what places it, the rooms
  # that draw it) from the bake's outputs here, and its change since the last release. A report: it never fails the landing (ADR 0152).
  if [[ -n "${made_by:-}" ]]; then
    python3 tools/asset_list.py build "--release=$landed" 2>&1 | sed 's/^/land.sh: /' \
      || note "the asset list was not written (above); the landing stands" >&2
  fi
  if [[ -n "$stage_pending" ]]; then release; stage_landed "$moved"; fi
  drop_landed_branches "$moved" "$heads_before"
  # The user, 2026-12-28: a landing also clears the worktrees whose work is on main. It never fails the landing.
  # Only against the real origin (LAND_REMOTE may be a scratch one, whose main says nothing about the work here).
  if [[ "$remote" == origin ]]; then
    send_world_files
    timeout 900 python3 -B tools/worktree_sweep.py --apply --seconds=120 2>&1 | sed 's/^/land.sh: sweep: /' \
      || note "the worktree sweep did not finish (above); the landing stands" >&2
  fi
  if (( cleanup )); then
    git fetch -q "$remote" main 2>/dev/null
    if git merge-base --is-ancestor HEAD FETCH_HEAD 2>/dev/null; then
      worktree="$PWD"; cd "$main_checkout" \
        && python3 -B "$worktree/tools/worktree_remove.py" "$worktree" && git branch -D "$branch" > /dev/null \
        && note "worktree $worktree and branch $branch removed (the branch is on main)" \
        || note "cleanup did not finish for worktree $worktree and branch $branch" >&2
    else
      note "the branch is not on main; the worktree is left" >&2
    fi
  fi
  # FIX.740: landed and pushed, but the user's checkout is not where main is: the last lines say so, and exit 7.
  if [[ -n "$checkout_behind" ]]; then
    note "RED: LANDED $landed on origin, but $checkout_behind" >&2
    note "RED: the shared checkout $main_checkout is at $(git -C "$main_checkout" rev-parse --short HEAD), origin/main at $landed;" \
      "move what is in the way, then: (cd $main_checkout && tools/sync_checkout.sh --to=origin/main)" >&2
    exit 7
  fi
  exit 0
done
note "main moved in each of three rounds; try again later" >&2
exit 4
