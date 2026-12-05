#!/usr/bin/env bash
# Lands a package of handed-over branches in one run (the user, 2026-11-07: "pack everything that needs a bake and a gate into
# one package, run and land it"; "all landings should happen over scripts"). The coordinator's tool; arch runs it.
#
#   tools/land_package.sh NAME [--alone] [--allow-stale-tools] [--changelog-file=FILE] [--spec-order=FILE] [--sides-probe=warn:REASON] BRANCH [BRANCH ...]
#   tools/land_package.sh --resume NAME [--dry-run] [--sides-probe=warn:REASON] [BRANCH ...]     a failed package continues (FEAT.326): land/NAME, its worktree and
#                         its bake stay; the listed branches' new commits (the fixes) are merged on top, land.sh merges main if it
#                         moved, bake/stale.py decides which bake steps that makes stale (none for a test or docs fix), the gate runs
#                         again, then it lands. No land/NAME: exit 5. --dry-run prints the steps and changes nothing.
#   tools/land_package.sh NAME --bake-from=OUT [--changelog-file=FILE] BRANCH     the topic mode: one branch, alone, landed on the
#                         preview bake it was checked with (tools/land.sh --bake-from; refused there, exit 5, when OUT cannot stand)
#
# In order, all of it under `tools/godot_slot.sh --package=NAME` (packages first: other sessions' jobs wait, trials are refused):
#   1. the landing worktree (LAND_WORKTREE, default ../indemma-landing beside the shared checkout; made once with
#      tools/worktree_setup.sh, then reused, so that data/world's outputs stay and the bake's stage 2 starts where it can)
#      goes to a fresh branch land/NAME on origin/main;
#   2. each origin/BRANCH is merged. Conflicts in props.json.gz (main's kept), the hand layers (tools/hand_merge.py), ticket
#      records and task views (tools/merge_task_views.py) and those git rerere replays are resolved by script; any other
#      conflict DROPS that branch (named in the log);
#   3. tools/sync_checkout.sh brings the store and the import along; tools/hand_ids.py check (no id twice);
#   4. the hand specs whose content the package changed (tools/place_by_hand/*.json) are applied with --force (which takes
#      only older work, FIX.560), those of --spec-order's list first (one file name per line, the owners' order), and the
#      hand layer committed;
#   5. the found layer is refreshed (its one writer is the coordinator): run, accept with flagged entries within
#      data/count_bands.json's band (FEAT.358: a warn line), bake-input, status;
#   5a. the preflight (tools/preflight.sh, FEAT.357, about two and a half minutes): the Python tests that read committed data and no baked
#      file, every map-bound file made from the map, `place_by_hand.py check` of the specs step 4 applied, the bake's input guards and the
#      side rules with the package's code on the kept release's world (Fable's exits3 review R4). A red here needs no bake to show,
#      so the package fails before one (s1126a, 2026-11-26: two such reds came only after a 33-min bake, a resume each);
#   5c. the band dry run: data/count_bands.json rows the package changed, judged on today's shipped world (a warning, bake/band_dry_run.py);
#   5b. the props layer is baked here when the world needs no bake but the layer is stale (branches need not carry it);
#   6. tools/land.sh --session=Coordinator --gate --bake: it decides whether a bake is needed (bake/stale.py), bakes when it
#      is, runs the quick gate once and lands. No full tests: those are the verifier's, when the user asks for it.
#      A red gate whose new reds belong to some branches (tools/package_culprit.py) drops them; the same package resumes
#      with the rest, first in the queue (FIX.791 9c).
# Then the next line of the landing queue (<storage>/landing-queue.txt: `NAME [--changelog-file=F] BRANCH ...`) starts at
# once, so arch never waits for the coordinator between packages.
# BATCHED BY DEFAULT (the user, 2026-11-15: "always try to bake batches of packages"): as it starts, a package takes every
# waiting line of the queue into itself (tools/landing_queue.py absorb: their branches, one bake), unless it or the line is
# `--alone`. Queue a package with `tools/landing_queue.py add NAME BRANCH...`, which batches as well.
# THE CHANGELOG comes from the `Changelog:` trailers of the branches that MERGED. A --changelog-file is used only when it is
# the one file given and no branch was dropped: a file's entry for a dropped branch landed twice (MAPEDIT.448-480).
# The run is a recorded job, package-NAME (tools/lib/job.sh): wait for it with `tools/wait_for.sh package-NAME`, which also
# says when it died without a line; never with pgrep.
# STALE TOOLS (FIX.705): a plain start refuses (exit 5, nothing merged, locked or baked) when the checkout it runs from lacks tools/ or
# bake/ files origin/main changed; checked once at the start only (never mid-run; --resume skips it). --allow-stale-tools runs anyway,
# noted in steps.log.
# Each step is a line in <storage>/packages/NAME/steps.log (`tools/package_status.py NAME` reads it: attempts, failures, next command); the laptop channel (<storage>/laptop-channel/FROM-LAPTOP.md, when
# present) gets a Heavy line at the start and an ENDED line at the end. Exit 0 landed, 1 failed (the step named), 5 usage, or ROLE (machine.conf) not integrator.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
orig=("$@")
resume=0 dry=0
[[ "${1:-}" != --resume ]] || { resume=1; shift; }
[[ $# -ge $(( resume ? 1 : 2 )) ]] || { sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 5; }
name="$1"; shift
changelogs=() orders=() alone=0 bake_from="" allow_stale=0 sides_warn=""
branches=()
for argument in "$@"; do
  case "$argument" in
    --changelog-file=*) changelogs+=("$(realpath "${argument#--changelog-file=}")") ;;
    --spec-order=*) orders+=("$(realpath "${argument#--spec-order=}")") ;;
    --alone) alone=1 ;;
    --dry-run) dry=1 ;;
    --allow-stale-tools) allow_stale=1 ;;
    # the coordinator's recorded override of the preflight's side probe (ADR 0241): its red becomes a WARN with this reason in steps.log;
    # for a red the kept world gives and the bake will not (a new plan or edge format, new rooms, a frame whose land the package brings)
    --sides-probe=warn:?*) sides_warn="${argument#--sides-probe=warn:}" ;;
    --sides-probe=*) echo "land_package.sh: --sides-probe=warn:REASON (the reason is recorded in steps.log)" >&2; exit 5 ;;
    --bake-from=*) bake_from="$(realpath "${argument#--bake-from=}")" alone=1 ;;
    -*) echo "land_package.sh: unknown argument $argument" >&2; exit 5 ;;
    *) branches+=("$argument") ;;
  esac
done
(( ${#branches[@]} || resume )) || { echo "land_package.sh: name at least one branch" >&2; exit 5; }
(( ! dry || resume )) || { echo "land_package.sh: --dry-run goes with --resume" >&2; exit 5; }
[[ -z "$bake_from" ]] || (( ! resume )) || { echo "land_package.sh: --resume and --bake-from do not go together (the kept bake is what is reused)" >&2; exit 5; }
(( ! resume )) || alone=1
# --resume: the failed package's branch must be there; its worktree is the one that has it checked out, else the landing worktree.
wt="${LAND_WORKTREE:-$(python3 "$here/tools/store_paths.py" sibling indemma-landing)}"
if (( resume )); then
  git -C "$here" rev-parse --verify -q "refs/heads/land/$name" > /dev/null \
    || { echo "land_package.sh: --resume $name: no branch land/$name (a package that failed before its landing worktree had it, or never ran); start it plain: land_package.sh $name BRANCH..." >&2; exit 5; }
  held="$(git -C "$here" worktree list --porcelain | awk -v b="branch refs/heads/land/$name" '/^worktree /{w=substr($0,10)} $0==b{print w}')"
  [[ -z "$held" ]] || wt="$held"
fi
if (( dry )); then
  git -C "$here" fetch -q origin || { echo "land_package.sh: fetch failed" >&2; exit 1; }
  tip="$(git -C "$here" rev-parse --short "land/$name")"
  echo "dry run: --resume $name in $wt (land/$name at $tip)"
  [[ -d "$wt" ]] || echo "  (the worktree $wt is missing: a real run stops there)"
  echo "  1. keep land/$name; abort a half merge; commit tracked leftovers as WIP; remove untracked leftovers except data/world/"
  for b in "${branches[@]}"; do
    git -C "$here" rev-parse --verify -q "refs/remotes/origin/$b" > /dev/null || { echo "  2. origin/$b: NOT FOUND (it would be dropped)"; continue; }
    echo "  2. merge origin/$b: $(git -C "$here" rev-list --count "land/$name..origin/$b") new commit(s), touching $(git -C "$here" diff --name-only "land/$name...origin/$b" | wc -l) file(s)"
  done
  (( ${#branches[@]} )) || echo "  2. no branch listed: only what main brought"
  echo "  2b. after a failure in land, bake or publish: tools/publish_pending.sh (a verified world's store push again; a world whose"
  echo "      release verify did not pass is verified here when its inputs are unchanged, else land.sh bakes the stale stages and verifies; FIX.852;"
  echo "      a release that failed part way is continued from its kept stages, bake/stale.py plan: FIX.880)"
  [[ ! -d "$wt" ]] || echo "      data/world now: $(cd "$wt" && python3 tools/store_check.py world-pending 2>&1 | head -n 1)"
  echo "  3. main: $(git -C "$here" rev-list --count "land/$name..origin/main") new commit(s) since land/$name (land.sh merges them)"
  if [[ -d "$wt" ]]; then
    echo "  4. bake/stale.py on the worktree as it stands (land.sh asks again after the merges): $(cd "$wt" && python3 bake/stale.py 2>&1 | head -n 1)"
  fi
  echo "  5. specs, found and props steps as in a plain run, over what the new commits changed (the whole package when the failed run stopped before its landing step)"
  echo "  5a. preflight after the found step (tools/preflight.sh --dry-run, the specs step 5 applies added):"
  (cd "$here" && tools/preflight.sh --dry-run) | sed -n '2,$p' | sed 's/^preflight: */        /'
  echo "  6. tools/land.sh --gate --bake: bakes only if stale (release.sh starts at the earliest stale stage), then the gate, then lands"
  exit 0
fi
[[ -z "$bake_from" || ${#branches[@]} == 1 ]] || { echo "land_package.sh: --bake-from lands one branch (its preview bake is of that branch alone)" >&2; exit 5; }
[[ -z "$bake_from" || -f "$bake_from/preview.stamp" ]] || { echo "land_package.sh: --bake-from=$bake_from: no preview.stamp there" >&2; exit 5; }
# Only the designated integrator lands (ROLE in machine.conf, AGENTS.md "Integrate"): exit 5 before any merge, lock or bake.
source "$here/tools/lib/machine.sh"
require_integrator land_package.sh
# Stale landing tools (FIX.705): checked ONCE, here, before any merge, lock or bake (the re-run under the locks below has
# GODOT_SLOT_PACKAGE set and skips it; a --resume skips it, its worktree is the package's own). Only tools/ and bake/ count.
if [[ -z "${GODOT_SLOT_PACKAGE:-}" ]] && (( ! resume )); then
  source "$here/tools/lib/stale_tools.sh"
  git -C "$here" fetch -q origin || { echo "land_package.sh: fetch failed" >&2; exit 1; }
  mapfile -t stale_files < <(stale_tools "$here" origin/main tools/ bake/)
  if (( ${#stale_files[@]} )); then
    if (( allow_stale )); then
      export LAND_PACKAGE_STALE_TOOLS="${#stale_files[@]} tool file(s) behind origin/main at $(git -C "$here" rev-parse --short HEAD)"
    else
      refusal="$(echo "land_package.sh: $name not started."; stale_tools_refusal "$here" origin/main "${#stale_files[@]}"
        printf '  e.g. %s\n' "${stale_files[@]:0:5}")"
      echo "$refusal" >&2
      # A queued package starts detached (next_package): its refusal goes where the coordinator reads, not only to stderr.
      storage="$(cd "$here" && python3 tools/store_paths.py storage)"
      mkdir -p "$storage/packages/$name" && printf '== %s NOT STARTED (stale landing tools)\n%s\n' "$(date +%H:%M)" "$refusal" >> "$storage/packages/$name/steps.log"
      [[ -f "$storage/laptop-channel/FROM-LAPTOP.md" ]] && printf '\ncoordinator: package %s NOT STARTED: %s tool file(s) behind origin/main in %s (steps.log).\n' \
        "$name" "${#stale_files[@]}" "$here" >> "$storage/laptop-channel/FROM-LAPTOP.md"
      exit 5
    fi
  fi
fi
if [[ -z "${GODOT_SLOT_PACKAGE:-}" ]]; then
  # The locks first, then the mark (tools/package_locks.sh: one lock order, so that a package and a bake never wait for each other).
  cd "$here" && exec tools/package_locks.sh tools/godot_slot.sh "--package=$name" "$here/tools/land_package.sh" "${orig[@]}"
fi

storage="$(cd "$here" && python3 tools/store_paths.py storage)"
log_dir="$storage/packages/$name"; mkdir -p "$log_dir"
channel="$storage/laptop-channel/FROM-LAPTOP.md"
step() { echo "== $(date +%H:%M) $*" | tee -a "$log_dir/steps.log"; }
# A retry would replace land.log, preflight.log and publish.log: the earlier attempt's stays as NAME.attempt-N.log, and each run of them
# writes a step first (`land.sh --gate`, `preflight: tools/preflight.sh`, `publish: tools/publish_pending.sh`): tools/package_status.py
# pairs the kept logs with the attempts that wrote them.
keep_log() { [[ -s "$1" ]] || return 0; local n=1; while [[ -e "${1%.log}.attempt-$n.log" ]]; do n=$((n+1)); done; mv "$1" "${1%.log}.attempt-$n.log"; }
source "$here/tools/lib/job.sh"
job_record "package-$name" "$log_dir/steps.log" "land_package $name ${branches[*]}"
[[ -z "${LAND_PACKAGE_STALE_TOOLS:-}" ]] || step "--allow-stale-tools: ran with stale landing tools ($LAND_PACKAGE_STALE_TOOLS)"
# Everything that waits in the queue comes along: one package, one bake.
if (( ! alone )); then
  have=(); for b in "${branches[@]}"; do have+=("--have=$b"); done
  while read -r kind value; do
    case "$kind" in
      from) step "batched: the queue's waiting package $value joins this one" ;;
      branch) branches+=("$value") ;;
      changelog) changelogs+=("$value") ;;
      order) orders+=("$value") ;;
    esac
  done < <(cd "$here" && python3 tools/landing_queue.py absorb "${have[@]}")
fi
say() { [[ -f "$channel" ]] && printf '\n%s\n' "$*" >> "$channel"; return 0; }
next_package() {
  local queue="$storage/landing-queue.txt" line
  [[ -s "$queue" ]] || return 0
  line="$(head -n 1 "$queue")"; sed -i 1d "$queue"
  step "next package: $line"
  # Started apart: its own --package waits until this one's mark is gone, a moment after this exits.
  # shellcheck disable=SC2086
  (cd "$here" && source tools/lib/detach.sh && detach env -u GODOT_SLOT_PACKAGE -u BAKE_LOCK_HELD tools/land_package.sh $line 7>&- 6>&- > /dev/null 2>&1)
}
# FIX.791 step 5: the rooms of the tickets the branches' `Fixes:` trailers name, and (the tied feed, the review of 2026-12-03
# 3.A) of every active ticket tied to a root the branches name ("Covered by ROOT"; the root: a `Root:` trailer, else the
# record whose `branch:` names the branch, and the Fixes: tickets; tools/land_stages.py roots()), are printed
# (tools/room_prints.sh) on main's world before the merges and on the landed world after; tools/room_changes.py judge writes
# per ticket whether they changed (<storage>/room-changes/ID.json), which verify_tickets.py capture shows and apply holds a
# pass to, and the package's feed file (feed.json). Then feed_tied: tools/land_stages.py feed stages the tied tickets whose
# print changed (landed:, shots; the tool, not a person's trailer), lists the unchanged, lets standing trial verdicts stand,
# and the records go to main as one text-only landing (land.sh --no-tests); the per-root report (3.G) goes into steps.log
# and feed-report.txt. Never stops a package: a step that fails is noted and the tickets get no word. --resume keeps the
# first run's before-prints (the package's log folder).
room_print() { tools/room_prints.sh "$1" "$2" >> "$log_dir/room-prints.log" 2>&1; }
room_prints_before() {
  [[ -f tools/room_changes.py ]] || return 0
  local rooms
  rooms="$(python3 tools/room_changes.py plan --base=HEAD --out="$log_dir/room-plan.json" "${branches[@]}" 2>> "$log_dir/room-prints.log")" \
    || { step "room prints: no plan (room-prints.log)"; return 0; }
  [[ -n "$rooms" ]] || { step "room prints: no Fixes: or tied ticket with a room"; return 0; }
  # main's own world under the prints: the worktree may hold a failed package's bake
  if ! tools/sync_checkout.sh "--from=$1" >> "$log_dir/room-prints.log" 2>&1 || ! room_print "$rooms" "$log_dir/rooms-before.json"; then
    rm -f "$log_dir/rooms-before.json"; step "room prints before: failed (room-prints.log); the tickets get no word"; return 0
  fi
  step "room prints before: $(tr ',' '\n' <<< "$rooms" | wc -l) rooms of the package's Fixes: and tied tickets ($(python3 -c 'import json, sys; print(len(json.load(open(sys.argv[1])).get("tied", {})))' "$log_dir/room-plan.json") tied)"
}
room_prints_after() {
  [[ -f "$log_dir/room-plan.json" && -f "$log_dir/rooms-before.json" ]] || return 0
  local rooms
  rooms="$(python3 -c 'import json, sys; sys.path.insert(0, "tools"); import room_changes; print(",".join(room_changes.all_rooms(json.load(open(sys.argv[1])))))' "$log_dir/room-plan.json")"
  room_print "$rooms" "$log_dir/rooms-after.json" || { step "room prints after: failed (room-prints.log); the tickets get no word"; return 0; }
  python3 tools/room_changes.py judge "--plan=$log_dir/room-plan.json" "--before=$log_dir/rooms-before.json" \
    "--after=$log_dir/rooms-after.json" "--feed=$log_dir/feed.json" "--package=$name" > "$log_dir/room-changes.log" 2>&1 \
    || { step "room changes: judge failed (room-changes.log)"; return 0; }
  step "room changes: $(grep -c ': changed' "$log_dir/room-changes.log") changed, $(grep -c ': UNCHANGED' "$log_dir/room-changes.log") UNCHANGED (room-changes.log)"
}
feed_tied() {   # after LANDED: the tied tickets whose rooms changed go to shots by the tool, in one text-only landing
  [[ -f "$log_dir/feed.json" ]] || return 0
  python3 tools/land_stages.py feed "--judged=$log_dir/feed.json" > "$log_dir/feed.log" 2>&1 || { step "feed: failed (feed.log); no tied ticket staged"; git checkout -q -- docs/tasks 2>/dev/null; return 0; }
  while IFS= read -r line; do step "feed: $line"; done < <(grep -E '^(staged|unchanged|already|trial)' "$log_dir/feed.log")
  python3 tools/room_changes.py report "--package=$name" > "$log_dir/feed-report.txt" 2>&1
  while IFS= read -r line; do step "report: $line"; done < "$log_dir/feed-report.txt"
  git diff --quiet -- docs/tasks && return 0
  python3 tools/task_index.py rebuild > /dev/null 2>&1
  git add docs/tasks TODO.md && git -c user.email=lachupe@gmail.com commit -q -m "Pipeline: tied tickets whose rooms changed in package $name to shots (tools/land_stages.py feed)" \
    || { step "feed: the records commit could not be made (feed.log)"; return 0; }
  tools/land.sh --session="Coordinator" --no-tests > "$log_dir/feed-land.log" 2>&1
  local code=$?
  if (( code == 0 || code == 7 )); then   # 7: landed, the shared checkout behind (feed-land.log says why; FIX.740)
    step "feed: records landed $(git rev-parse --short HEAD) (feed-land.log)"
    (( code == 0 )) || step "feed: $(grep -F 'land.sh: RED: ' "$log_dir/feed-land.log" | tail -n 2 | paste -sd' ')"
  else
    step "feed: the records commit did not land (feed-land.log); land it from $wt: tools/land.sh --session=Coordinator --no-tests"
  fi
}
# 9c (FIX.791): a fix that passed its own gate lands. When the package's quick gate is red (land.sh exit 1) and every red not
# shared with main (the gate record's new_reds) belongs to some merged branches (tools/package_culprit.py: a branch that edits
# the red test, else those whose own change picks it), THE SAME PACKAGE goes on without them (skill indemma-run-batch step 6:
# resumed, never a new one): land/NAME is merged again from the main it started on with the rest, the failed phase is set to
# `merge` and `--resume NAME` goes first in the landing queue, so specs, found, props and the preflight are checked again and
# bake/stale.py bakes only what is stale (data/world stays). The dropped branches go back to their sessions (the channel line).
# On 2026-12-02 one room of one branch stopped six packages in a row. A red no merged branch reaches, one every branch
# reaches, or a merge of the rest that does not go cleanly fails the package as before, land/NAME as it was.
drop_red_branches() {
  local record reds rest=() drop=() b orig
  record="$(git rev-parse --git-common-dir)/gate-results/$(git rev-parse HEAD).json"
  [[ -f "$record" && -f tools/package_culprit.py ]] || return 0
  reds="$(python3 -c 'import json, sys; print(",".join(json.load(open(sys.argv[1])).get("new_reds") or []))' "$record" 2>/dev/null)"
  [[ -n "$reds" ]] || return 0
  mapfile -t drop < <(python3 tools/package_culprit.py "--base=$before" "--reds=$reds" "${merged[@]}" 2>> "$log_dir/culprit.log") \
    || { step "gate red ($reds): no single cause among the merged branches (culprit.log)"; return 0; }
  (( ${#drop[@]} )) || return 0
  for b in "${merged[@]}"; do [[ " ${drop[*]} " == *" $b "* ]] || rest+=("$b"); done
  orig="$(git rev-parse HEAD)"
  git reset -q --hard "$before"
  for b in "${rest[@]}"; do
    if ! git merge -q --no-edit "origin/$b" >> "$log_dir/merge.log" 2>&1; then
      git merge --abort 2>/dev/null; git reset -q --hard "$orig"
      step "gate red ($reds) belongs to ${drop[*]}, but the rest does not merge cleanly without it ($b): the package fails whole"
      return 0
    fi
  done
  merged=("${rest[@]}") dropped+=("${drop[@]}") phase=merge
  python3 tools/landing_queue.py "--queue=$storage/landing-queue.txt" resume "$name" --no-start >> "$log_dir/culprit.log" 2>&1
  step "DROPPED for the gate red ($reds): ${drop[*]} (culprit.log); land/$name merged again with the rest, --resume $name next: ${rest[*]}"
  say "coordinator: package $name: gate red $reds belongs to ${drop[*]}: DROPPED, back to its session; the other ${#rest[@]} branch(es) go on (--resume $name, first in the queue)."
}
phase=start
# A failed package keeps land/$name for --resume (FEAT.326): its tracked leftovers (partial bake outputs) are committed as WIP so the
# next package in this worktree cannot reset them, and the phase is noted so a resume knows what to redo.
fail() {
  echo "$phase" > "$log_dir/failed-phase"
  if [[ "$(git -C "${wt:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null)" == "land/$name" && -n "$(git -C "$wt" status --porcelain --untracked-files=no 2>/dev/null)" ]]; then
    git -C "$wt" merge --abort 2>/dev/null
    git -C "$wt" -c user.email=lachupe@gmail.com commit -qam "WIP: package $name failed at $phase; kept for --resume" > /dev/null 2>&1
  fi
  step "FAILED: $*"; say "coordinator: package $name ENDED, FAILED at $* ($(date +%H:%M))."; next_package; exit 1; }
say "## Heavy job (coordinator, $(date +%H:%M)): package $name (${#branches[@]} branches). Packages first: other jobs wait, trial bakes are refused until it ends."

# 1. The landing worktree, reused.
phase=fetch
cd "$here" && git fetch -q origin || fail "fetch"
if (( resume )) && [[ ! -d "$wt" ]]; then fail "resume: no landing worktree $wt"; fi
if [[ ! -d "$wt" ]]; then
  # FIX.789: no new landing worktree (4-7 GB) and so no bake under the disk floor (DISK_FLOOR_GB, machine.conf).
  source "$here/tools/lib/disk_floor.sh"
  disk_floor_ok "$here" "package $name (its landing worktree)" || fail "disk floor: under DISK_FLOOR_GB free"
  git worktree add -q -B "land/$name" "$wt" origin/main && (cd "$wt" && tools/worktree_setup.sh > "$log_dir/setup.log" 2>&1) || fail "landing worktree"
fi
cd "$wt" || fail "landing worktree"
git merge --abort 2>/dev/null
git config rerere.enabled true; git config rerere.autoupdate true
# The landing worktree is the coordinator's own: what a failed package left in its tracked files goes; untracked bake
# outputs stay (they are what lets the next bake start where it can).
if (( resume )); then
  # --resume (FEAT.326): nothing is thrown away. Tracked leftovers (a bake's partial outputs) are kept as a WIP commit; only
  # untracked junk goes (not data/world/); the branch stays where the failed run left it.
  git status --porcelain --untracked-files=no | grep -q . && git -c user.email=lachupe@gmail.com commit -qam "WIP: leftovers of the failed package $name, kept by --resume"
  git clean -fdq -e data/world/
  git checkout -q "land/$name" || fail "resume: branch land/$name (checked out in another worktree?)"
  last="$(cat "$log_dir/failed-phase" 2>/dev/null || echo land)"
  step "RESUME at land/$name $(git rev-parse --short HEAD); the failed run stopped in: $last"
  case "$last" in
    land|bake|start|publish) before="$(git rev-parse HEAD)" ;;   # merges, specs, found and props were done: only the new commits count
    *) before="$(git merge-base HEAD origin/main)"; step "the failed run stopped before its landing step: specs, found and props are checked again over the whole package" ;;
  esac
  rm -f "$log_dir/failed-phase"
else
was="$(git rev-parse HEAD)"
git reset -q --hard
git clean -fdq -e data/world/   # a failed package's untracked leftovers (a .uid stopped the next gate, 2026-11-08)
git checkout -q -B "land/$name" origin/main || fail "branch land/$name (uncommitted changes in $wt?)"
before="$(git rev-parse HEAD)"
room_prints_before "$was"
fi
phase=merge

# 2. The branches; a conflicting one is dropped.
merged=() dropped=()
for b in "${branches[@]}"; do
  if git merge -q --no-edit "origin/$b" > "$log_dir/merge.log" 2>&1; then merged+=("$b"); step "merged $b"; continue; fi
  # Conflicts a script resolves: props.json.gz (main's kept, the bake makes it again) and the hand layers (tools/hand_merge.py:
  # both sides' entries, refused when one entry changed differently); git rerere replays a resolution made once by hand.
  mapfile -t conflicted < <(git diff --name-only --diff-filter=U)
  resolved=1 views=0 facts=0
  for f in "${conflicted[@]}"; do
    case "$f" in
      # The registry merges by row and the architecture page is regenerated from it, once, after this loop (tools/facts.py
      # merge; FIX.800: w1202 dropped two branches that each added a row).
      docs/contracts/facts.json|docs/architecture/where-things-are-decided.md) facts=1 ;;
      data/overlays/props.json.gz) git checkout -q --ours "$f" && git add "$f" || resolved=0 ;;
      docs/adr/INDEX.md) python3 tools/adr_index.py merge >> "$log_dir/merge.log" 2>&1 && git add "$f" || resolved=0 ;;
      data/overlays/*_hand.json) python3 tools/hand_merge.py "$f" >> "$log_dir/merge.log" 2>&1 && git add "$f" || resolved=0 ;;
      # Generated task views: either side, rebuilt below. A ticket record keeps both sides (tools/merge_task_views.py record:
      # frontmatter keys of both, status/stage from the further status, main's evidence; body both, main's first; FIX.791).
      *) if python3 tools/merge_task_views.py is-view "$f"; then git checkout -q --ours "$f" && git add "$f" && views=1 || resolved=0
         elif python3 tools/merge_task_views.py record "$f" >> "$log_dir/merge.log" 2>&1; then git add "$f" && views=1
         elif [[ -z "$(git rerere remaining -- "$f" 2>/dev/null)" ]] && ! grep -qE '^(<<<<<<<|>>>>>>>) ' "$f"; then git add "$f"
         else resolved=0; fi ;;
    esac
  done
  if (( resolved && facts )); then
    python3 tools/facts.py merge >> "$log_dir/merge.log" 2>&1 \
      && git add docs/contracts/facts.json docs/architecture/where-things-are-decided.md || resolved=0
  fi
  if (( resolved && views )) && [[ -z "$(git diff --name-only --diff-filter=U)" ]]; then
    python3 tools/task_index.py rebuild >> "$log_dir/merge.log" 2>&1 && git add TODO.md docs/tasks/pipeline.md || resolved=0
  fi
  if (( resolved )) && [[ -z "$(git diff --name-only --diff-filter=U)" ]] && git -c user.email=lachupe@gmail.com commit -q --no-edit; then
    merged+=("$b"); step "merged $b (resolved by script: ${conflicted[*]})"; continue
  fi
  step "DROPPED $b: conflicts in $(git diff --name-only --diff-filter=U | paste -sd' ')"
  git merge --abort; dropped+=("$b")
done
(( ${#merged[@]} || resume )) || fail "no branch merged"
[[ -z "$(git diff --name-only --diff-filter=U)" ]] || fail "unmerged paths"
# The fact registry on the merged package (FIX.900): branches that each pass the unchecked-row ceiling can fail it together.
# Checked here, before found, the preflight and a bake; land.sh checks again after its merge of main.
if [[ -f docs/contracts/facts.json && -f tools/facts.py ]]; then
  python3 tools/facts.py check > "$log_dir/facts-check.log" 2>&1 || fail "tools/facts.py check on the merged branches (facts-check.log)"
fi

# 2b. FIX.671: a failed run whose release verified but whose store push failed is published before the sync, which would put
# the store's older world pack under the new world.json (tools/publish_pending.sh). A push that fails again stops here, and so
# does (FIX.686) a world whose release verify never passed: it is neither published nor landed as a fresh world.
if (( resume )) && [[ "$last" == land || "$last" == bake || "$last" == publish ]]; then
  phase=publish
  keep_log "$log_dir/publish.log"
  step "publish: tools/publish_pending.sh $name"
  tools/publish_pending.sh "$name" > "$log_dir/publish.log" 2>&1; published=$?
  case "$published" in
    0) ;;
    # FIX.686/852: a world no passed release verify stamped neither publishes nor lands as fresh. publish_pending.sh runs the verify
    # itself when the inputs are unchanged (or leaves a stale world to land.sh's bake); 2 is that verify failing again.
    2) fail "data/world failed its release verify again: $(tail -n 1 "$log_dir/publish.log" | sed 's/^publish: [^:]*: //') (publish.log); data/world and land/$name are kept" ;;
    3) fail "the store push went out but its record was not committed (publish.log); data/world and land/$name are kept" ;;
    *) fail "the store push of the verified world failed again (publish.log); data/world and land/$name are kept" ;;
  esac
  # each `publish:` line is a step: a verify run here (FIX.852) shows in the package's step list, not only in publish.log
  while IFS= read -r line; do step "$line"; done < <(grep -E '^publish: ' "$log_dir/publish.log")
fi

# 3. The store, the import, the hand ids.
phase=sync
tools/sync_checkout.sh "--from=$before" > "$log_dir/sync.log" 2>&1 || fail "sync_checkout (sync.log)"
[[ ! -f tools/hand_ids.py ]] || python3 tools/hand_ids.py check > "$log_dir/hand_ids.log" 2>&1 || fail "an id twice (hand_ids.log)"

phase=specs
# 4. The package's hand specs, the owners' order first: only those whose content changed (a spec a merge re-touched,
# reformatted, 89 -> 89.0, or renamed, is not applied again), each with --force, which takes only older work (FIX.560: an older spec
# re-applied gave the castle keep's line back to 11-07); the lines it keeps are named in the step.
# The one decider of which specs changed: tools/place_by_hand.py changed (a data file beside the specs is none; a spec
# reformatted, or renamed with only the renamed specs' names different, is unchanged: rs791 re-applied 127 renamed specs).
python3 tools/place_by_hand.py changed "$before" HEAD > "$log_dir/specs-changed.txt" 2>> "$log_dir/apply.log" \
  || fail "which specs changed (place_by_hand.py changed, apply.log)"
mapfile -t really < "$log_dir/specs-changed.txt"
step "specs changed in content: ${#really[@]}"
specs=()
for order in "${orders[@]+"${orders[@]}"}"; do while read -r s; do
  [[ -n "$s" && " ${really[*]} " == *" tools/place_by_hand/$s "* ]] && specs+=("tools/place_by_hand/$s"); done < "$order"; done
for s in "${really[@]+"${really[@]}"}"; do [[ " ${specs[*]} " == *" $s "* ]] || specs+=("$s"); done
if (( ${#specs[@]} )); then
  step "apply ${#specs[@]} specs --force"
  # apply.log is kept across a package's resumes: count only the lines this attempt writes (each resume counted them all again: 1, 2, 3, 4)
  apply_from=$(( $(wc -l < "$log_dir/apply.log" 2>/dev/null || echo 0) + 1 ))
  for s in "${specs[@]}"; do python3 tools/place_by_hand.py apply --force "$s" >> "$log_dir/apply.log" 2>&1 || fail "apply $s (apply.log)"; done
  kept="$(tail -n "+$apply_from" "$log_dir/apply.log" | grep -c '(newer: ' || true)"
  (( kept == 0 )) || step "kept $kept newer hand lines an older spec would have taken (apply.log, '(newer: ')"
  git add data/overlays/layout_hand.json tools/place_by_hand/applied && git -c user.email=lachupe@gmail.com commit -q -m "Apply the package's map edits to the hand layer ($name)" || step "hand layer unchanged"
fi

# 5. The found layer (the coordinator is its one writer), only for a package that carries map edits, changes the rules that
# find it (src/shared/map: SpaceRules, LayoutPipeline; FIX.636 changed a rule and the refresh was skipped) or changes what the found
# layer exports (bake-input: bake/steps/bake_answer.gd, tools/found.gd, its schema): a refresh rewrites found.json, a bake input,
# so a package of scripts or docs would otherwise bake for nothing (scripts-1107, 2026-11-07); one that adds an export without it
# bakes without the export (S3.1's bake.aloft, 2026-11-08: the rooms up a tree lost their leaves).
phase=found
map="$(python3 tools/store_paths.py map)"
found() { tools/godot_slot.sh ./run.sh --headless --no-header --script tools/found.gd -- "$@"; }
if ! git diff --name-only "$before"...HEAD -- data/overlays tools/place_by_hand bake/steps/bake_answer.gd bake/steps/found_tool.gd tools/found.gd data/schemas/bake_answer.json src/shared/map | grep -q .; then
  step "found left alone: no map edits and no change to its exports or its rules in the package"
else
step "found"
found "--map=$map" run > "$log_dir/found-run.log" 2>&1 || fail "found run (found-run.log)"
# flagged entries are a counting check (FEAT.358, data/count_bands.json found_flags): a few warn and are accepted for review after the
# landing, past the fail band the package stops
flagged="$(grep -oE "[0-9]+ flagged" "$log_dir/found-run.log" | head -n 1 | grep -oE "^[0-9]+")"
band="$(python3 -m bake.count_bands judge found_flags "${flagged:-0}" --what="found diff: ${flagged:-0} flagged entries (found-run.log)")"
code=$?
step "$band"
(( code == 0 )) || fail "found diff has flagged entries past the band (found-run.log)"
found review > /dev/null 2>&1; found accept --all > /dev/null 2>&1
found "--map=$map" bake-input > /dev/null 2>&1 || fail "found bake-input"
found "--map=$map" status > "$log_dir/found-status.log" 2>&1 || fail "found status"
git add data/overlays/found.json && git -c user.email=lachupe@gmail.com commit -q -m "found.json refreshed for package $name" || step "found unchanged"
fi

# 5a. The preflight (FEAT.357; the user, 2026-11-25): what can fail without a bake fails here, before land.sh bakes. A failed preflight
# resumes as a failed spec or found step does: --resume checks specs, found, props and the preflight again over the whole package.
phase=preflight
step "preflight: tools/preflight.sh (${#specs[@]} applied spec(s) checked)"
keep_log "$log_dir/preflight.log"
sides_flag=()
if [[ -n "$sides_warn" ]]; then
  sides_flag=(--sides-probe=warn)
  step "WARN: the side probe's red is held as a warning by the coordinator (--sides-probe=warn): $sides_warn"
fi
tools/preflight.sh "--out=$log_dir/preflight" "--map=$map" "${sides_flag[@]+"${sides_flag[@]}"}" "${specs[@]+"${specs[@]}"}" > "$log_dir/preflight.log" 2>&1
code=$?
grep '^preflight: ' "$log_dir/preflight.log" | tail -n 12 >> "$log_dir/steps.log"
# the bake goes unprobed: said where the coordinator reads (steps.log above carries the last line; the channel too)
if grep -q 'SIDES PROBE NOT RUN' "$log_dir/preflight.log"; then
  say "coordinator: package $name: $(grep -m 1 '^preflight: SIDES PROBE NOT RUN' "$log_dir/preflight.log" | sed 's/^preflight: //')"
fi
(( code == 0 )) || fail "preflight (preflight.log)"

# 5b. The props layer, when no world bake will renew it: a package whose world is fresh but whose props inputs changed (or whose
# props.json.gz conflict kept main's, above) would land a stale layer and fail its gate on tests.test_props_layer_fresh. So
# branches need not carry props.json.gz at all: the package bakes it.
phase=props
if [[ -f bake/stale.py && -f tests/test_props_layer_fresh.py ]] && python3 bake/stale.py > /dev/null 2>&1 \
   && ! python3 -m unittest tests.test_props_layer_fresh > "$log_dir/props-fresh.log" 2>&1; then
  step "props layer stale and no world bake to renew it: tools/props_bake.sh"
  tools/props_bake.sh > "$log_dir/props-bake.log" 2>&1 || fail "props bake (props-bake.log)"
  git add data/overlays/props.json.gz && git -c user.email=lachupe@gmail.com commit -q -m "Props layer baked for package $name" || step "props layer unchanged"
fi

# 5c. The band dry run (2026-11-29: s1129e and s1129i failed their release verify only because a branch set a count_bands base from
# an older world): the verify limits the package changed, judged on the shipped world still in data/world, before the bake
# (bake/band_dry_run.py, about two minutes, only when data/count_bands.json changed). A warning, never a stop: the package's code may
# lower the count. Not on --resume (its data/world may already be the package's bake).
phase=bands
if (( ! resume )) && [[ -f bake/band_dry_run.py ]] && ! git diff --quiet "$before" HEAD -- data/count_bands.json; then
  step "band dry run: the changed verify limits against today's world (bands-dry-run.log)"
  python3 -m bake.band_dry_run --old="$before" > "$log_dir/bands-dry-run.log" 2>&1
  while IFS= read -r line; do
    step "$line"
    say "coordinator: package $name: $line"
  done < <(grep -E '^warn: ' "$log_dir/bands-dry-run.log")
fi

# 6. land.sh: the bake when needed, the quick gate, the landing. (--resume: land.sh merges a moved main itself, asks bake/stale.py on
# the result and bakes only what is stale; with data/world kept, none for a test or docs fix.)
phase=land
step "land.sh --gate ${bake_from:+--bake-from=$bake_from }--bake (merged: ${merged[*]}${dropped:+; dropped: ${dropped[*]}})"
# The CHANGELOG: the one file when nothing was dropped, else the merged branches' own trailers (land.sh's default).
changelog=""
if (( ${#changelogs[@]} == 1 && ${#dropped[@]} == 0 )); then changelog="${changelogs[0]}"
elif (( ${#changelogs[@]} )); then step "CHANGELOG: ${#changelogs[@]} file(s) NOT used (${dropped:+dropped: ${dropped[*]}; }only the merged branches' Changelog: trailers land); check the entry after the landing"; fi
# --bake-from: the branch's tip is what its preview baked (the package's merge commit is not it); land.sh holds the rest by freshness
bake=(--bake)
[[ -z "$bake_from" ]] || bake=("--bake-from=$bake_from" "--bake-from-tip=$(git rev-parse "origin/${merged[0]}")")
keep_log "$log_dir/land.log"
tools/land.sh --session="Coordinator" --gate "${bake[@]}" ${changelog:+"--changelog-file=$changelog"} > "$log_dir/land.log" 2>&1
code=$?
tail -n 5 "$log_dir/land.log" >> "$log_dir/steps.log"
(( code == 1 && ! resume )) && drop_red_branches
# 7: landed and pushed, but the shared checkout stayed behind (FIX.740): the package ended; say it, never resume it.
if (( code == 7 )); then
  while IFS= read -r line; do step "$line"; say "coordinator: package $name: $line"; done < <(grep -F 'land.sh: RED: ' "$log_dir/land.log")
  code=0
fi
(( code == 0 )) || fail "land.sh exit $code (land.log)"
rm -f "$log_dir/failed-phase"
room_prints_after
step "LANDED $(git rev-parse --short HEAD)${dropped:+; dropped: ${dropped[*]}}"
feed_tied
say "coordinator: package $name ENDED, landed $(git rev-parse --short HEAD) ($(date +%H:%M))${dropped:+; dropped: ${dropped[*]}}."
next_package
exit 0
