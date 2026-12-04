#!/usr/bin/env bash
# Lands the current worktree's branch on main: the landing protocol (docs/manual/landing.md) done by one script, compatible
# with sessions that still land by hand, since both use the same lock, `.git/landing-lock` with its `owner` file.
#
#   tools/land.sh --session="RC: name" [--gate | --no-tests] [--bake | --bake-from=OUT] [--changelog-file=FILE | --changelog=TEXT] [--cleanup]
#                 [--mmapper=BRANCH] [--wait=MIN] [--queue-wait=MIN] [--after-package=MIN] [--dry-run | --show-tests] [--allow-stale-tools]
#   tools/land.sh --sha=SHA --name=NAME --session=... [the options above]     (from the shared checkout; FIX.789)
#     waits first in the queue with NO worktree, checks the disk floor (DISK_FLOOR_GB), then makes <main>-NAME-landing on
#     land1/NAME at SHA, lands from it and removes it. A caller never makes a landing worktree to wait in.
#
# THE TWO MODES (AGT.2): `--gate` runs tools/quick_gate.sh on the merge result (seconds when the merge brought nothing
# new: the result cache) and lands only when it passes; `--no-tests` lands what was gated before and READS THE GATE RECORD
# for the branch tip (`<git common dir>/gate-results/<sha>.json`, which quick_gate.sh wrote): no record, a failed one
# (status other than 0) or one made on a dirty tree refuses the landing (exit 5) and names what is wanted; a diff that is
# only text (*.md, docs/, symlinks) needs none. Both modes wait in the landing queue and need a ready worktree.
# THE BAKE: after the merge, bake/stale.py decides. A fresh data/world lands with the gate alone (minutes); a stale one needs
# `--bake`, which runs the release bake, the props layer and one commit of their outputs before the gate (else exit 5).
# THE TOPIC MODE (the user, 2026-11-18: "bake like once"): `--bake-from=OUT` lands on the preview bake the branch was checked with
# (tools/preview_bake.sh --steps=land, then --verify, into OUT) instead of baking again. Where a bake is needed, tools/bake_from.py check
# must accept OUT: a land bake at the branch tip on a clean tracked tree, its --verify passed, and OUT's manifest fresh against the merge
# result (main moved no bake input); else exit 5 before the gate, nothing pushed (land with --bake then). Accepted, OUT's outputs are
# copied into data/world (bake_from.py adopt), readings_sides.json is built again on them, and the --bake route goes on from its verify:
# bake/release.sh --from=10 (world_bake.py --verify, the store push), the props layer when stale, one commit, the gate. `--bake-from-tip=SHA`
# names the tip when HEAD is not it (tools/land_package.sh: the package's merge of one branch).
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
# 2026-10-03: five landings tested at once froze the machine); merges origin/main into the branch (conflicts in TODO.md and
# the old generated task views are dropped and TODO.md rebuilt; tests/architecture_allowlist.json and architecture_smoke.gd
# are merged by tools/merge_allowlist.py, docs/adr/INDEX.md by tools/adr_index.py, docs/contracts/facts.json and its page by tools/facts.py merge; anything else stops with exit 3); brings what the merge changed into this checkout
# (tools/sync_checkout.sh: store pull, native libraries, import); runs the gate or tests; takes the push lock (the last merge
# check and the push only); if main moved meanwhile, merges again, with another round unless only text (*.md, docs/) or only
# files this branch does not touch moved (and then, when not only text, bake/stale.py still says the merge result is fresh); writes the CHANGELOG.md entry (below) as one commit on top, so a failed landing
# leaves none; moves the tickets the landed commits' `Fixes:` trailers name to the pipeline stage `shots` with `landed: <sha>
# <day>` (tools/land_stages.py, one more commit, taken back with the entry; FIX.791: the trailer is the only source of "landed"); pushes fast-forward only; brings the shared checkout's main along with tools/sync_checkout.sh; with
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
# Exit codes: 75 worktree not ready (tools/worktree_setup.sh --check; the setup ran once); 0 landed (or dry run done); 1 tests
# failed; 2 lock not taken (or refused beside a live package, R2); 3 merge conflict (resolve it in the worktree, run again); 4 push refused or main kept moving;
# 5 usage, state, ROLE not integrator (machine.conf), a refused gate record, CHANGELOG.md edited by the branch or a fresh data/world
# no release verify stamped (store_check.py world-pending 4); 1 also when tools/facts.py check refuses the merge result; 6 under the disk
# floor (DISK_FLOOR_GB: no landing worktree, no bake); 7 landed and pushed, but the shared checkout could not be brought along (its fast-forward or sync refused: the last lines say why and how to
# finish; FIX.740). Each landing appends a line to
# .git/landing.log, which also says how far the verifier is behind main. LAND_REMOTE (default origin) lets the script be
# tried against a scratch bare repository.
set -uo pipefail
cd "$(dirname "$0")/.."
source tools/machine.sh   # the machine's settings: NICE, SCRATCH (TMPDIR), GATE_JOBS (tools/machine.sh)

session="" tests="" full=0 notests=0 allfast=0 gate=0 show=0 wait_min=20 queue_wait_min=120 dry=0
changelog_text="" changelog_file="" cleanup=0 mmapper_flag="" bake=0 bake_from="" bake_tip="" allow_stale=0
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
    --bake) bake=1 ;;
    --bake-from=*) bake_from="${argument#--bake-from=}" bake=1 ;;
    --bake-from-tip=*) bake_tip="${argument#--bake-from-tip=}" ;;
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
    --sha|--name|--session|--tests|--bake-from|--bake-from-tip|--wait|--queue-wait|--after-package|--changelog|--changelog-file|--mmapper)
      echo "land.sh: $argument takes its value as $argument=VALUE (one word; quote the whole: \"$argument=two words\")" >&2; exit 5 ;;
    *) echo "land.sh: unknown argument $argument" >&2; exit 5 ;;
  esac
done
[[ -n "$session" ]] || { echo "land.sh: --session=\"<your session's name>\" is required" >&2; exit 5; }
[[ -z "$changelog_file" || -f "$changelog_file" ]] || { echo "land.sh: --changelog-file=$changelog_file: no such file" >&2; exit 5; }
[[ -z "$changelog_file" ]] || changelog_file="$(realpath "$changelog_file")"
if [[ -n "$bake_from" ]]; then
  [[ -f "$bake_from/preview.stamp" ]] || { echo "land.sh: --bake-from=$bake_from: no preview.stamp there (tools/preview_bake.sh --steps=land --out=DIR)" >&2; exit 5; }
  bake_from="$(realpath "$bake_from")"
fi
[[ -z "$bake_tip" || -n "$bake_from" ]] || { echo "land.sh: --bake-from-tip goes with --bake-from" >&2; exit 5; }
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

# R2 (the header): a live package that is not this landing's own keeps every landing with tests or a bake out of the queue.
# $1 `before` (not yet in the queue: --after-package waits here, outside it) or `held` (the queue was just taken: a package that
# started meanwhile still wins). The one check of the rule; the package's own land.sh carries GODOT_SLOT_PACKAGE and passes.
keep_out_beside_a_package() {
  [[ "${LAND_QUEUE_HELD:-}" != 1 ]] || return 0
  (( notests && ! bake )) && return 0
  local busy
  busy="$(tools/godot_slot.sh --package-status 2>/dev/null)" || return 0
  if [[ "$1" == before && -n "$after_package_min" ]]; then
    echo "land.sh: $busy; waiting OUTSIDE the landing queue for its end, $after_package_min min at most (--after-package)"
    tools/godot_slot.sh "--package-wait=$(( after_package_min * 60 ))" > /dev/null 2>&1 \
      || { echo "land.sh: the package still runs after $after_package_min min; nothing done (run again)" >&2; exit 2; }
    busy="$(tools/godot_slot.sh --package-status 2>/dev/null)" || return 0
  fi
  echo "land.sh: REFUSED: $busy. While a package is live only text lands beside it (--no-tests, no bake): ride the next" >&2
  echo "land.sh: batch, or land after it (--after-package=MIN waits outside the landing queue; landing-tool and bake-pipeline" >&2
  echo "land.sh: branches land alone between packages, R3). R2, docs/manual/landing.md" >&2
  exit 2
}
keep_out_beside_a_package before

common="$(cd "$(git rev-parse --git-common-dir)" && pwd)"
main_checkout="$(dirname "$common")"
# --sha=SHA --name=NAME (FIX.789): the landing worktree is made here, AFTER this landing is first in the queue and the disk
# floor holds, never by the caller while it waits (2026-12-01 00:41: each queued landing held a 4-7 GB synced worktree and the
# disk filled). The worktree <main checkout>-NAME-landing on branch land1/NAME at SHA; then land.sh goes on inside it with the
# queue still held (fd 9 is inherited; LAND_QUEUE_HELD stops it being taken again), and removes the worktree once landed.
if [[ -n "$land_sha$land_name" ]]; then
  [[ -n "$land_sha" && "$land_name" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "land.sh: --sha=SHA goes with --name=NAME (letters, digits, . _ -)" >&2; exit 5; }
  exec 9>>"$common/landing-queue.lock"
  if ! flock -n 9; then
    echo "land.sh: waiting in the landing queue (no worktree made yet) behind: $(cat "$common/landing-queue.owner" 2>/dev/null || echo unknown) (since $EPOCHSECONDS)"
    flock -w $(( queue_wait_min * 60 )) 9 || { echo "land.sh: the landing queue was not free within ${queue_wait_min} min" >&2; exit 2; }
  fi
  keep_out_beside_a_package held
  source "$(dirname "${BASH_SOURCE[0]}")/lib/disk_floor.sh"
  disk_floor_ok "$main_checkout" "the landing worktree for $land_name" || exit 6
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
  # Text: *.md, docs/, and symlinks (a skill's .agents/skills/<name> link to its .claude/skills body; a link holds a path, no code).
  if (( notests )) && [[ -n "$branch_base" ]] \
      && git diff --raw --no-renames "$branch_base" HEAD | awk -F'\t' '{split($1, m, " "); if (m[2] != "120000" && !(m[2] == "000000" && m[1] == ":120000")) print $2}' \
         | grep -q -v -E '(\.md$|^docs/)'; then
    tip="$(git rev-parse HEAD)"
    if ! record="$(python3 tools/gate_results.py show --head="$tip")"; then
      echo "land.sh: --no-tests needs a gate record for $tip: run tools/quick_gate.sh in this worktree first" >&2
      echo "         (it leaves $common/gate-results/$tip.json), or land with --gate" >&2
      exit 5
    fi
    gate_status="$(python3 -c 'import json,sys; r = json.load(sys.stdin); print(r.get("status", "?"), "dirty" if r.get("dirty") else "clean", r.get("line", ""))' <<< "$record")"
    if [[ "${gate_status%% *}" != 0 || "$(cut -d' ' -f2 <<< "$gate_status")" != clean ]]; then
      echo "land.sh: the gate record of $tip is not a pass on this commit: $gate_status" >&2
      echo "         fix it and run tools/quick_gate.sh again (or land with --gate)" >&2
      exit 5
    fi
    echo "land.sh: gate record of ${tip:0:9}: passed ($(cut -d' ' -f3- <<< "$gate_status"))"
    gated_main="$(python3 -c 'import json,sys; print(json.load(sys.stdin).get("main", ""))' <<< "$record")"
    [[ -z "$gated_main" || "$gated_main" == "$(git rev-parse FETCH_HEAD)" ]] \
      || echo "land.sh: advisory: main moved since that gate ran ($(git rev-parse --short FETCH_HEAD) now, gated against ${gated_main:0:9}); --gate would test the merge result"
  fi
fi

lock="$common/landing-lock"
log="$common/landing.log"
mine=0
note() { echo "land.sh: $*"; }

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
# $1 base: the MMapper lines of the task records this branch adds or changes, checked before the queue and any merge.
mm_check_records() {
  local file line url br sha remote wanted
  mapfile -t lines < <(git diff --name-only --diff-filter=AM "$1" HEAD -- 'docs/tasks/backlog/*.md' \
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
if [[ -n "$branch_base" ]]; then mm_check_records "$branch_base"; fi
release() {
  if (( mine )); then rm -rf "$lock"; mine=0; note "lock released"; fi
}
cleanup_exit() { (( pushed )) || undo_changelog; release; }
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
# The landed tickets go to the pipeline stage `shots` (tools/land_stages.py: the records a landed commit's `Fixes:` trailer
# names get `landed: <sha> <day>`; a subject or body naming an id lands nothing, FIX.791), in one commit beside the CHANGELOG entry and taken back with it. Never stops a
# landing: a failure is noted and the records are left as they were.
stage_landed() {
  local moved
  [[ -f tools/land_stages.py ]] || return 0
  if ! moved="$(python3 tools/land_stages.py --base="$1")"; then
    git checkout -q -- docs/tasks 2>/dev/null; note "tools/land_stages.py failed; no ticket moved to shots" >&2; return 0
  fi
  [[ -n "$moved" ]] || return 0
  python3 tools/task_index.py rebuild > /dev/null 2>&1
  git add -- $(cut -d' ' -f2 <<< "$moved") TODO.md docs/tasks/pipeline.md 2>/dev/null
  if git -c user.email="${LAND_EMAIL:-lachupe@gmail.com}" commit -q -m "Pipeline: landed tickets to shots ($(cut -d' ' -f1 <<< "$moved" | paste -sd' '))"; then
    note "to shots (screenshot verification next): $(cut -d' ' -f1 <<< "$moved" | paste -sd' ')"
  else
    git reset -q --hard HEAD; note "the shots commit could not be made; no ticket moved" >&2
  fi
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
  if ! flock -n 9; then
    # R7: tools/package_status.py reads this line (and "first in the landing queue") from a package's land.log: keep its form.
    note "waiting in the landing queue behind: $(cat "$common/landing-queue.owner" 2>/dev/null || echo unknown) (since $EPOCHSECONDS)"
    flock -w $(( queue_wait_min * 60 )) 9 || { note "the landing queue was not free within ${queue_wait_min} min" >&2; exit 2; }
  fi
  keep_out_beside_a_package held
fi
echo "$session $(date '+%Y-%m-%d %H:%M') $branch (land.sh pid $$)" > "$common/landing-queue.owner"
note "first in the landing queue"
# Everything this landing starts gets Godot slots and its probe even while a package is live (tools/godot_slot.sh,
# bake/release.sh): a package waits behind the queue's holder, so holding the holder back deadlocked the two (2026-11-16).
export LANDING_QUEUE_HELD=1

# A process's start time (/proc/<pid>/stat field 22), which tells a live pid from a reused one.
started_at() { awk '{print $22}' "/proc/$1/stat" 2>/dev/null; }

take_lock() {
  local deadline=$(( $(date +%s) + wait_min * 60 )) owner pid host start age
  until mkdir "$lock" 2>/dev/null; do
    owner="$(cat "$lock/owner" 2>/dev/null)"
    pid="$(sed -n 's/.*(land.sh pid \([0-9]*\) start \([0-9]*\) host \([^)]*\)).*/\1/p' <<<"$owner")"
    start="$(sed -n 's/.*(land.sh pid \([0-9]*\) start \([0-9]*\) host \([^)]*\)).*/\2/p' <<<"$owner")"
    host="$(sed -n 's/.*(land.sh pid \([0-9]*\) start \([0-9]*\) host \([^)]*\)).*/\3/p' <<<"$owner")"
    if [[ -n "$pid" && "$host" == "$(cat /proc/sys/kernel/hostname)" && "$(started_at "$pid")" != "$start" ]]; then
      local aside="$lock.stale-$(date +%Y%m%d-%H%M%S)"
      mv "$lock" "$aside" 2>/dev/null && {
        note "a dead land.sh's lock moved aside to $aside: ${owner:-no owner}" >&2
        echo "$(date '+%Y-%m-%d %H:%M:%S') stale lock moved aside by \"$session\": $owner" >> "$log"
      }
      continue
    fi
    age=$(( ($(date +%s) - $(stat -c %Y "$lock" 2>/dev/null || date +%s)) / 60 ))
    (( age < 15 )) || note "the lock is ${age} min old: ${owner:-no owner file}. Ask its owner; not removed." >&2
    if (( $(date +%s) >= deadline )); then
      note "lock still held after ${wait_min} min: ${owner:-no owner file}" >&2; return 1
    fi
    sleep 15
  done
  mine=1
  echo "$session $(date '+%Y-%m-%d %H:%M') $branch (land.sh pid $$ start $(started_at $$) host $(cat /proc/sys/kernel/hostname))" > "$lock/owner"
}

# A merge conflicting in generated task views (TODO.md; the old committed index.json and category READMEs, which a branch
# that touched them meets as modify/delete since AGT.1) is finished by dropping them: TODO.md is rebuilt right after
# (rebuild_todo), the others are no longer committed. tests/architecture_allowlist.json and architecture_smoke.gd are merged
# by tools/merge_allowlist.py (counts three-way, the lower of two changes; both blocks of the smoke test kept); ticket records
# (docs/tasks/**/*.md) by tools/merge_ticket_blocks.py (both sides' blocks, main's front matter). CHANGELOG.md
# never conflicts (the branch does not edit it). Any other conflict stays for the session.
finish_conflicted_merge() {
  local git_dir path unmerged; git_dir="$(git rev-parse --git-dir)"
  [[ -e "$git_dir/MERGE_HEAD" ]] || return 1
  while IFS= read -r path; do
    case "$path" in
      TODO.md|docs/tasks/pipeline.md|docs/tasks/backlog/index.json|docs/tasks/backlog/*/README.md)
        if git cat-file -e ":3:$path" 2>/dev/null && [[ "$path" == TODO.md || "$path" == docs/tasks/pipeline.md ]]; then
          git checkout -q --theirs -- "$path" && git add -- "$path"
        else
          git rm -q -f --cached -- "$path"
        fi ;;
    esac
  done < <(git diff --name-only --diff-filter=U)
  # Ticket records (FIX.789 follow-up): two branches appending their blocks to one Handoff, or both touching a front-matter
  # field. The body keeps both sides' blocks (the branch's, then main's); the front matter takes main's (tools/merge_ticket_blocks.py).
  local tickets=()
  mapfile -t tickets < <(git diff --name-only --diff-filter=U | grep -E '^docs/tasks/.+\.md$' | grep -v -x -E 'docs/tasks/pipeline\.md|docs/tasks/backlog/[^/]+/README\.md')
  if (( ${#tickets[@]} )); then
    python3 tools/merge_ticket_blocks.py "${tickets[@]}" && git add -- "${tickets[@]}" \
      && note "ticket records merged, both sides' blocks kept (tools/merge_ticket_blocks.py): ${tickets[*]}"
  fi
  if git diff --name-only --diff-filter=U | grep -q -x -E 'tests/architecture_(allowlist\.json|smoke\.gd)'; then
    python3 tools/merge_allowlist.py \
      && git add -- tests/architecture_allowlist.json tests/architecture_smoke.gd && note "architecture allowlist merged by tools/merge_allowlist.py"
  fi
  if git diff --name-only --diff-filter=U | grep -q -x 'docs/adr/INDEX.md'; then
    python3 tools/adr_index.py merge && git add -- docs/adr/INDEX.md && note "ADR index merged by tools/adr_index.py"
  fi
  # The fact registry merges by row and its architecture page is regenerated from it (tools/facts.py merge, as
  # land_package.sh does; FIX.854: every parallel landing that added a row stopped here with exit 3). The same row
  # changed differently on both sides stays a conflict.
  if git diff --name-only --diff-filter=U | grep -q -x -E 'docs/contracts/facts\.json|docs/architecture/where-things-are-decided\.md'; then
    python3 tools/facts.py merge > /dev/null \
      && git add -- docs/contracts/facts.json docs/architecture/where-things-are-decided.md \
      && note "fact registry merged by row, its page regenerated (tools/facts.py merge)"
  fi
  unmerged="$(git diff --name-only --diff-filter=U)"
  [[ -z "$unmerged" ]] || return 1
  git commit -q --no-edit && note "conflicts in generated task views / the architecture allowlist resolved; TODO.md is rebuilt next"
}

# After a merge: TODO.md is rebuilt from the records (never merged by hand), then the records are checked: a stale
# view, a provisional ID (task_index.py assign), a former ID that is a live one, a body Status line, an owner on a
# finished record (the last three only for records this branch changed).
rebuild_todo() {
  python3 tools/task_index.py rebuild > /dev/null || { note "task_index.py rebuild failed" >&2; return 1; }
  if ! git diff --quiet -- TODO.md docs/tasks/pipeline.md; then
    git add TODO.md docs/tasks/pipeline.md && git commit -q -m "TODO.md rebuilt after the merge" && note "TODO.md rebuilt after the merge"
  fi
  python3 tools/task_index.py check --landing >&2 || { note "task_index.py check refused the records above; nothing pushed" >&2; return 1; }
  # The fact registry on the merge result (FIX.900): two branches can each pass its unchecked-row ceiling and fail it together.
  # Only when the merge result differs from main in a registry file or in code a fact can name (the check costs ~25 s, and a
  # text landing cannot move a row's ceiling): $base is main as fetched this round.
  if [[ -f docs/contracts/facts.json && -f tools/facts.py ]] \
      && git diff --name-only "${base:-HEAD}" HEAD | grep -q -E '^docs/contracts/facts\.json$|^(bake|tools|src)/.*\.(py|gd)$'; then
    python3 tools/facts.py check >&2 || { note "tools/facts.py check refused the merge result (above); nothing pushed" >&2; return 1; }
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
run_tests() {
  if (( full )); then tests/run_all.sh --tier=all --no-cache 9>&-
  elif (( gate )); then tools/quick_gate.sh "--base=$1" ${tests//,/ } 9>&-
  elif (( ! notests )); then
    if (( allfast )); then
      tests/run_all.sh --tier=fast 9>&- || return 1
    else
      pick "$1" || return 1
      # run_all.sh with no names runs every test: picked is never empty (pick_tests.py's fixed core).
      tests/run_all.sh ${picked//,/ } 9>&- || return 1
    fi
    [[ -z "$tests" ]] || tests/run_all.sh ${tests//,/ } 9>&-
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
  rebuild_todo || exit 1
  # What the merge brought in (store packs, native sources, assets) is not here yet, and a test that loads one fails
  # (space_model_smoke on the lighthouse .glb, 2026-10-05; the verifier's store.json-only commits, 2026-10-24): one call
  # pulls, restores and imports what the diff needs (tools/sync_checkout.sh owns the rule).
  tools/sync_checkout.sh "--from=$before_merge" || { note "tools/sync_checkout.sh did not finish (above): the tests below may fail for that reason" >&2; }
  mapfile -t touched < <(git diff --name-only "$base"...HEAD)
  if (( ${#touched[@]} )) && [[ -x tools/claim.sh ]] && ! tools/claim.sh --check "${touched[@]}"; then
    note "the files above are claimed by another session: make sure it knows (SendMessage) before this lands" >&2
  fi
  # The bake, decided here (the user, 2026-11-07: "land.sh recognizes when baking is required and when not"). bake/stale.py
  # on the merge result is the one answer: fresh (0) lands with the gate alone; stale (1) needs a bake; only the Godot code
  # the bake runs changed (3): the probe says whether an output changed (a minute with a kept release, else a trial bake; a passed probe is remembered, FIX.574). A landing that needs a bake runs
  # the release bake here with --bake (bake/release.sh --run --no-found, its own verify at the end, then the props layer and
  # one commit of what the manifest lists); without --bake it stops and says so (exit 5), nothing pushed.
  # Round 1 plans; a later round plans again only when main brought a bake input while the tests ran (replan, step 3 below).
  if (( round == 1 || replan )) && [[ -f bake/stale.py ]]; then
    # the map the release bakes from (the store's): held too, so an MMapper map change asks for a bake (review 2026-11-10 item 2)
    stale_map=(); held_map="$(python3 tools/store_paths.py map 2>/dev/null)" && [[ -f "$held_map" ]] && stale_map=(--map "$held_map")
    # with --bake-from no probe (its fallback is a trial bake): OUT's own freshness, checked below, decides; else stale.py --decide runs the
    # probe where only the Godot code changed (and remembers a passed one, FIX.574): the one place that does (quick_gate.sh asks it too)
    if [[ -n "$bake_from" ]]; then stale="$(python3 bake/stale.py "${stale_map[@]}" 2>&1)"; fresh=$?
    else stale="$(python3 bake/stale.py --decide "${stale_map[@]}" 2>&1)"; fresh=$?; fi
    # 4: the probe FAILED, a Godot step of the bake fails with this code: the bake would stop at the same step, so the landing stops here
    if (( fresh == 4 )); then note "${stale%%$'\n'*}; nothing baked, nothing pushed" >&2; exit 1; fi
    (( fresh == 3 )) && fresh=1   # unknown (no kept release, a package runs, or --bake-from): a bake answers it
    # A fresh world must also be one a release verify stamped (FIX.686, FIX.900): world-pending 4 is one unpublished world no
    # passed verify stamped, which never lands as fresh. The lander holds the invariant whoever calls it.
    if (( fresh == 0 )) && [[ -f tools/store_check.py ]]; then
      pending_line="$(python3 tools/store_check.py world-pending 2>&1)"; pending=$?
      # 4: no passed verify stamped this world; 0: verified but data/store.json does not record it yet (FIX.671): either way main
      # would get the new world's tracked files beside the old pack's record, so neither lands as fresh (the Fable read of FIX.900).
      if (( pending == 4 || pending == 0 )); then
        note "REFUSED: data/world is fresh against the merge result but ${pending_line%%$'\n'*}" >&2
        note "a world that is not verified and published never lands as fresh: tools/publish_pending.sh NAME verifies it (release step 10, --no-keep) and publishes it, or land_package.sh --resume NAME; nothing pushed" >&2
        exit 5
      fi
    fi
    if (( fresh == 0 )); then
      note "no bake needed: data/world is fresh against the merge result${bake_from:+ ($bake_from not used)}"
    elif (( ! bake )); then
      note "this landing needs a bake: ${stale%%$'\n'*}; run it again with --bake (nothing pushed)" >&2; exit 5
    else
      # --bake-from: OUT stands for the release only when tools/bake_from.py accepts it here, on the merge result (before the gate:
      # a refusal costs nothing). The tip is the branch's own head before the merge, or the one land_package.sh names.
      if [[ -n "$bake_from" ]]; then
        python3 tools/bake_from.py check "$bake_from" "--tip=${bake_tip:-$before_merge}" ${stale_map[1]:+"--map=${stale_map[1]}"} \
          || { note "--bake-from=$bake_from refused (above); land with --bake instead (nothing pushed)" >&2; exit 5; }
      fi
      # The gate first, once (the user, 2026-11-08: a test that can fail before the bake runs before it, and not again after):
      # a red branch costs the gate's minutes, not a bake. The bake's own verify checks the world it makes.
      GATE_PHASE=before run_tests "$base" || { note "tests failed ($result) before the bake; nothing baked, nothing pushed" >&2; exit 1; }
      gated_before_bake=1
      # Only landings push a world now, so a pushed world that is not main's is a failed package's: replaced (--take-mine).
      # Only the world pack: the other packs are pushed by their branches; pushing them all re-sent main's older ground
      # pack over a newer one a branch had pushed (m1115at, 2026-11-16).
      push_args="--take-mine --only=world"
      if [[ -n "$bake_from" ]]; then
        # what the release writes, taken from OUT; then the release from its verify on (step 10, and the store push, step 11)
        note "a bake is needed (${stale%%$'\n'*}): taken from the preview bake in $bake_from, not baked again"
        python3 tools/bake_from.py adopt "$bake_from" || { note "the outputs of $bake_from could not be taken (above); nothing pushed" >&2; exit 1; }
        python3 tools/bake_from.py readings-sides || { note "readings_sides.json could not be built on the taken land; nothing pushed" >&2; exit 1; }
        RELEASE_PUSH_ARGS="$push_args" bake/release.sh --run --no-found --no-keep --from=10 9>&- || { note "the release's verify or store push failed on the taken outputs (above); nothing pushed" >&2; exit 1; }
        made_by="Release outputs of the preview bake (--bake-from) for the landing of $branch (world, props, store push)"
      else
        note "a bake is needed (${stale%%$'\n'*}): bake/release.sh --run --no-found"
        source "$(dirname "${BASH_SOURCE[0]}")/lib/disk_floor.sh"
        disk_floor_ok "$PWD" "the release bake for $branch" || exit 6
        RELEASE_PUSH_ARGS="$push_args" bake/release.sh --run --no-found 9>&- || { note "the release bake failed (its verify, above); nothing pushed" >&2; exit 1; }
        made_by="Release bake for the landing of $branch (world, props, store push)"
      fi
      # the props layer reads no baked file (tests/test_props_layer_fresh.py holds its inputs' digest): baked again only when stale
      if python3 -m unittest tests.test_props_layer_fresh > "${TMPDIR:-/tmp}/land-props-fresh.$$.log" 2>&1; then
        note "the props layer is fresh: not baked again"
      else
        tools/props_bake.sh 9>&- || { note "the props bake failed; nothing pushed" >&2; exit 1; }
      fi
      mapfile -t baked < <(python3 bake/manifest.py commits | tr ' ' '\n')   # it prints the paths on one line
      # one path at a time: a single missing one made one `git add` of all of them add nothing (scripts-1107, 2026-11-08)
      for f in "${baked[@]}" data/store.json data/overlays/props.json.gz; do [[ -e "$f" ]] && git add -- "$f"; done
      git -c user.email=lachupe@gmail.com commit -q -m "$made_by" || note "the bake changed nothing to commit"
      python3 bake/stale.py > /dev/null 2>&1 || { note "data/world is still stale after the bake (bake/stale.py); nothing pushed" >&2; exit 1; }
    fi
  fi

  # 2. The tests, outside the lock (tests/run_all.sh: at NICE, GATE_JOBS at a time, each under a timeout). The first round
  # runs everything asked for; a later round, after main moved meanwhile, runs the fast tier against the new merge
  # (the branch's own tests have passed; what changed is main, whose own landings ran their tests). On a busy day the
  # full rerun every round never got to land (2026-10-01).
  if (( round == 1 )); then
    # after a bake only the tests that read the baked world (GATE_PHASE=after); the others ran before it, once
    if (( ${gated_before_bake:-0} )); then GATE_PHASE=after run_tests "$base" || { note "the tests that read the baked world failed ($result); nothing pushed" >&2; exit 1; }
    else run_tests "$base" || { note "tests failed ($result); nothing pushed" >&2; exit 1; }; fi
  elif (( gate )); then
    tools/quick_gate.sh "--base=$base" ${tests//,/ } 9>&- || { note "the quick gate failed after merging the moved main; nothing pushed" >&2; exit 1; }
  elif (( ! notests )); then
    if (( allfast )); then
      tests/run_all.sh --tier=fast 9>&- || { note "fast tier failed after merging the moved main; nothing pushed" >&2; exit 1; }
    else
      pick "$base" && tests/run_all.sh ${picked//,/ } 9>&- \
        || { note "picked tests failed after merging the moved main; nothing pushed" >&2; exit 1; }
    fi
  fi
  if (( dry )); then note "dry run: merged $remote/main and passed $result; stopping before the lock"; exit 0; fi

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
    overlap="$(comm -12 <(printf '%s\n' "${main_moved[@]}" | sort -u) <(printf '%s\n' "${touched[@]}" | sort -u))"
    if ! printf '%s\n' "${main_moved[@]}" | grep -q -v -E '(\.md$|^docs/)' || [[ -z "$overlap" ]]; then
      pre_moved_merge="$(git rev-parse HEAD)"
      if git merge --no-edit -q "$moved" || finish_conflicted_merge; then
        # A refusal of the records or of the fact registry on the merge result (main brought rows while the tests ran) is a
        # refusal, not a conflict: nothing is pushed and the branch goes back to what was tested.
        rebuild_todo || { git reset -q --hard "$pre_moved_merge"; release; exit 1; }
        # Not text: what main brought may be a bake input this branch does not touch (the Codex review, 2026-11-28). The planner
        # answers on the actual merge result; stale there means the tested world is not this tree's: plan again next round.
        if printf '%s\n' "${main_moved[@]}" | grep -q -v -E '(\.md$|^docs/)' && [[ -f bake/stale.py ]] \
            && ! python3 bake/stale.py "${stale_map[@]}" > /dev/null 2>&1; then
          note "main moved by a bake input while the tests ran (bake/stale.py on the merge result): planning again"
          git reset -q --hard "$pre_moved_merge"; release; replan=1; continue
        fi
        if printf '%s\n' "${main_moved[@]}" | grep -q -v -E '(\.md$|^docs/)'; then result="$result, not retested after main moved by other files"; fi
        note "main moved by text or by files this branch does not touch; merged under the lock without another test round"
      else
        note "main moved by text only, but the merge conflicts; merging again" >&2
        git merge --abort 2>/dev/null; release; continue
      fi
    else
      note "main moved while the tests ran; merging again"
      release
      continue
    fi
  fi

  # 4. The CHANGELOG entry, now that the gate has passed and the lock is ours: one commit on the merge result, undone
  # when the push does not happen (a failed landing leaves no CHANGELOG commit to conflict with the retry).
  pre_changelog="$(git rev-parse HEAD)"
  if ! add_changelog "$moved"; then
    note "the CHANGELOG entry could not be written; nothing pushed" >&2; undo_changelog; exit 1
  fi
  stage_landed "$moved"

  # 5. The push (MMapper's half first, AGT.12).
  if ! mm_push; then undo_changelog; exit 4; fi
  if ! git push -q "$remote" HEAD:main; then
    undo_changelog
    note "push refused; run land.sh again" >&2; exit 4
  fi
  pushed=1
  landed="$(git rev-parse --short HEAD)"
  if [[ "$remote" == origin && "$(git -C "$main_checkout" symbolic-ref --short -q HEAD)" == main && ! -e "$common/MERGE_HEAD" ]]; then
    old_main="$(git -C "$main_checkout" rev-parse HEAD)"
    git -C "$main_checkout" fetch -q origin
    if ff_said="$(git -C "$main_checkout" merge -q --ff-only origin/main 2>&1)"; then
      # The game in the shared checkout loads only what Godot has imported (a landed Meshy ranger drew as capsules,
      # 2026-10-05): pull, restore and import what the landing changed, the import in the background.
      ( cd "$main_checkout" && tools/sync_checkout.sh "--from=$old_main" --background ) \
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
  # FEAT.398 (ADR 0161): after a release bake, the asset list of this release (every installed piece, what places it, the rooms
  # that draw it) from the bake's outputs here, and its change since the last release. A report: it never fails the landing (ADR 0152).
  if [[ -n "${made_by:-}" ]]; then
    python3 tools/asset_list.py build "--release=$landed" 2>&1 | sed 's/^/land.sh: /' \
      || note "the asset list was not written (above); the landing stands" >&2
  fi
  if (( cleanup )); then
    git fetch -q "$remote" main 2>/dev/null
    if git merge-base --is-ancestor HEAD FETCH_HEAD 2>/dev/null; then
      worktree="$PWD"; cd "$main_checkout" \
        && git worktree remove "$worktree" && git branch -D "$branch" > /dev/null \
        && note "worktree $worktree and branch $branch removed (the branch is on main)" \
        || note "the worktree or branch could not be removed; left as it is" >&2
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
