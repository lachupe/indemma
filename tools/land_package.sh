#!/usr/bin/env bash
# Lands a package of handed-over branches in one run (the user, 2026-11-07: "pack everything that needs a bake and a gate into
# one package, run and land it"; "all landings should happen over scripts"). The coordinator's tool; arch runs it.
#
#   tools/land_package.sh NAME [--alone] [--allow-stale-tools] [--changelog-file=FILE] [--spec-order=FILE] [--sides-probe=warn:REASON] BRANCH [BRANCH ...]
#   tools/land_package.sh --resume NAME [--dry-run] [--bake-from=TAG] [--sides-probe=warn:REASON] [BRANCH ...]     a failed package continues (FEAT.326): land/NAME, its worktree and
#                         its bake stay; the listed branches' new commits (the fixes) are merged on top and the run starts at the
#                         first phase not done (FIX.1074: <storage>/packages/NAME/phases); when the merge brought new commits, the
#                         phases after the merge run again. land.sh merges main if it moved, bake/needs.py decides whether that needs
#                         a bake (none for a test or docs fix), the gate runs again, then it lands. A bake that failed is kept
#                         (<storage>/packages/NAME/bake-kept names it) and the resume's bake continues it from its failed step
#                         (bake/release.sh --resume; --bake-from=TAG an earlier step); a plain start never resumes one. No land/NAME:
#                         exit 5. --dry-run prints the steps and changes nothing.
# WHICH CODE RUNS A PACKAGE (FIX.1074): the copy started (any checkout) fetches, merges and records the attempt; from the moment the merge
# exists, the landing worktree's own tools/land_package.sh goes on (exec, same process, locks and mark), so every later step and every
# module it names is the merged tree's.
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
#   5c. the band dry run: data/count_bands.json rows the package changed, judged on today's shipped world (a warning, bake/tools/band_dry_run.py);
#   5b. the props layer is baked here when the world needs no bake but the layer is stale (branches need not carry it);
#   6. tools/land.sh --session=Coordinator --gate --bake: it decides whether a bake is needed (bake/needs.py), bakes when it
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
resume=0 dry=0 continuing=0
case "${1:-}" in
  --resume) resume=1; shift ;;
  --continue) continuing=1; shift ;;
esac
[[ $# -ge $(( resume || continuing ? 1 : 2 )) ]] || { sed -n '2,36p' "$0" | sed 's/^# \{0,1\}//'; exit 5; }
name="$1"; shift
changelogs=() orders=() alone=0 allow_stale=0 sides_warn="" bake_from=""
branches=()
for argument in "$@"; do
  case "$argument" in
    --changelog-file=*) changelogs+=("$(realpath "${argument#--changelog-file=}")") ;;
    --spec-order=*) orders+=("$(realpath "${argument#--spec-order=}")") ;;
    --alone) alone=1 ;;
    --dry-run) dry=1 ;;
    --allow-stale-tools) allow_stale=1 ;;
    --bake-from=*) bake_from="${argument#--bake-from=}" ;;
    --sides-probe=warn:?*) sides_warn="${argument#--sides-probe=warn:}" ;;
    --sides-probe=*) echo "land_package.sh: --sides-probe=warn:REASON (the reason is recorded in steps.log)" >&2; exit 5 ;;
    -*) echo "land_package.sh: unknown argument $argument" >&2; exit 5 ;;
    *) branches+=("$argument") ;;
  esac
done
(( ! continuing || ${#branches[@]} == 0 )) || { echo "land_package.sh: --continue takes no branch" >&2; exit 5; }
(( ${#branches[@]} || resume || continuing )) || { echo "land_package.sh: name at least one branch" >&2; exit 5; }
(( ! dry || resume )) || { echo "land_package.sh: --dry-run goes with --resume" >&2; exit 5; }
[[ -z "$bake_from" ]] || (( resume || continuing )) || { echo "land_package.sh: --bake-from=TAG goes with --resume (a plain start bakes fresh)" >&2; exit 5; }
(( ! resume && ! continuing )) || alone=1
wt="${LAND_WORKTREE:-$(python3 "$here/tools/store_paths.py" sibling indemma-landing)}"
if (( resume || continuing )); then
  git -C "$here" rev-parse --verify -q "refs/heads/land/$name" > /dev/null \
    || { echo "land_package.sh: --resume $name: no branch land/$name (a package that failed before its landing worktree had it, or never ran); start it plain: land_package.sh $name BRANCH..." >&2; exit 5; }
  held="$(git -C "$here" worktree list --porcelain | awk -v b="branch refs/heads/land/$name" '/^worktree /{w=substr($0,10)} $0==b{print w}')"
  [[ -z "$held" ]] || wt="$held"
fi
storage="$(cd "$here" && python3 tools/store_paths.py storage)"
log_dir="$storage/packages/$name"
phases_file="$log_dir/phases" attempt_file="$log_dir/attempt"
phase_done() { grep -qx "$1" "$phases_file" 2>/dev/null; }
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
  echo "  3. then land/$name's own tools/land_package.sh goes on, at the first phase not done:"
  echo "     done: $(paste -sd' ' "$phases_file" 2>/dev/null || echo none)"
  echo "     (a merge that brings new commits runs every phase after it again)"
  echo "  4. main: $(git -C "$here" rev-list --count "land/$name..origin/main") new commit(s) since land/$name (land.sh merges them)"
  if [[ -d "$wt" ]]; then
    echo "  5. bake/needs.py on the worktree as it stands (land.sh asks again after the merges): $(cd "$wt" && python3 -m bake.needs 2>&1 | head -n 1)"
    echo "     data/world now: $(cd "$wt" && python3 tools/store_check.py world-pending 2>&1 | head -n 1)"
  fi
  kept_bake="$(cat "$log_dir/bake-kept" 2>/dev/null)"
  if [[ -n "$kept_bake" && -f "$kept_bake/failed.json" ]]; then
    echo "  6. the bake continues the kept failed run $kept_bake from step ${bake_from:-$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["tag"] or "1")' "$kept_bake/failed.json")}"
  else
    echo "  6. no kept bake: a bake starts fresh"
  fi
  exit 0
fi
source "$here/tools/lib/machine.sh"
require_integrator land_package.sh
if [[ -z "${GODOT_SLOT_PACKAGE:-}" ]] && (( ! resume && ! continuing )); then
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
      mkdir -p "$log_dir" && printf '== %s NOT STARTED (stale landing tools)\n%s\n' "$(date +%H:%M)" "$refusal" >> "$log_dir/steps.log"
      [[ -f "$storage/laptop-channel/FROM-LAPTOP.md" ]] && printf '\ncoordinator: package %s NOT STARTED: %s tool file(s) behind origin/main in %s (steps.log).\n' \
        "$name" "${#stale_files[@]}" "$here" >> "$storage/laptop-channel/FROM-LAPTOP.md"
      exit 5
    fi
  fi
fi
if [[ -z "${GODOT_SLOT_PACKAGE:-}" ]]; then
  cd "$here" && exec tools/package_locks.sh tools/godot_slot.sh "--package=$name" "$here/tools/land_package.sh" "${orig[@]}"
fi

mkdir -p "$log_dir"
channel="$storage/laptop-channel/FROM-LAPTOP.md"
step() {
  echo "== $(date +%H:%M) $*" | tee -a "$log_dir/steps.log"
  python3 -B "$here/tools/status.py" event package "package=$name" "step=$*" "branches=$(IFS=,; echo "${branches[*]}")" > /dev/null || true
}
keep_log() { [[ -s "$1" ]] || return 0; local n=1; while [[ -e "${1%.log}.attempt-$n.log" ]]; do n=$((n+1)); done; mv "$1" "${1%.log}.attempt-$n.log"; }
source "$here/tools/lib/job.sh"
job_record "package-$name" "$log_dir/steps.log" "land_package $name ${branches[*]}"
say() { [[ -f "$channel" ]] && printf '\n%s\n' "$*" >> "$channel"; return 0; }
attempt() { sed -n "s/^$1 //p" "$attempt_file" 2>/dev/null | head -n 1; }
home="$here"
(( ! continuing )) || home="$(attempt home)"
next_package() {
  local queue="$storage/landing-queue.txt" line
  [[ -s "$queue" ]] || return 0
  line="$(head -n 1 "$queue")"; sed -i 1d "$queue"
  step "next package: $line"
  # shellcheck disable=SC2086
  (cd "$home" && source tools/lib/detach.sh && detach env -u GODOT_SLOT_PACKAGE -u BAKE_LOCK_HELD tools/land_package.sh $line 7>&- 6>&- > /dev/null 2>&1)
}
phase=start
fail() {
  echo "$phase" > "$log_dir/failed-phase"
  if [[ "$(git -C "${wt:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null)" == "land/$name" && -n "$(git -C "$wt" status --porcelain --untracked-files=no 2>/dev/null)" ]]; then
    git -C "$wt" merge --abort 2>/dev/null
    git -C "$wt" -c user.email=lachupe@gmail.com commit -qam "WIP: package $name failed at $phase; kept for --resume" > /dev/null 2>&1
  fi
  step "FAILED: $*"; say "coordinator: package $name ENDED, FAILED at $* ($(date +%H:%M))."; next_package; exit 1; }
room_print() { tools/room_prints.sh "$1" "$2" >> "$log_dir/room-prints.log" 2>&1; }
room_prints_before() {
  [[ -f tools/room_changes.py ]] || return 0
  local rooms
  rooms="$(python3 tools/room_changes.py plan --base=HEAD --out="$log_dir/room-plan.json" "${branches[@]}" 2>> "$log_dir/room-prints.log")" \
    || { step "room prints: no plan (room-prints.log)"; return 0; }
  [[ -n "$rooms" ]] || { step "room prints: no Fixes: or tied ticket with a room"; return 0; }
  if ! tools/sync_checkout.sh "--from=$1" >> "$log_dir/room-prints.log" 2>&1 || ! room_print "$rooms" "$log_dir/rooms-before.json"; then
    rm -f "$log_dir/rooms-before.json"; step "room prints before: failed (room-prints.log); the tickets get no word"; return 0
  fi
  step "room prints before: $(tr ',' '\n' <<< "$rooms" | wc -l) rooms of the package's Fixes: and tied tickets ($(python3 -c 'import json, sys; print(len(json.load(open(sys.argv[1])).get("tied", {})))' "$log_dir/room-plan.json") tied)"
}

if (( ! continuing )); then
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
  [[ -z "${LAND_PACKAGE_STALE_TOOLS:-}" ]] || step "--allow-stale-tools: ran with stale landing tools ($LAND_PACKAGE_STALE_TOOLS)"
  say "## Heavy job (coordinator, $(date +%H:%M)): package $name (${#branches[@]} branches). Packages first: other jobs wait, trial bakes are refused until it ends."
  phase=fetch
  cd "$here" && git fetch -q origin || fail "fetch"
  if (( resume )) && [[ ! -d "$wt" ]]; then fail "resume: no landing worktree $wt"; fi
  if [[ ! -d "$wt" ]]; then
    source "$here/tools/lib/disk_floor.sh"
    disk_floor_ok "$here" "package $name (its landing worktree)" || fail "disk floor: under DISK_FLOOR_GB free"
    git worktree add -q -B "land/$name" "$wt" origin/main && (cd "$wt" && tools/worktree_setup.sh > "$log_dir/setup.log" 2>&1) || fail "landing worktree"
  fi
  cd "$wt" || fail "landing worktree"
  git merge --abort 2>/dev/null
  git config rerere.enabled true; git config rerere.autoupdate true
  if (( resume )); then
    git status --porcelain --untracked-files=no | grep -q . && git -c user.email=lachupe@gmail.com commit -qam "WIP: leftovers of the failed package $name, kept by --resume"
    git clean -fdq -e data/world/
    git checkout -q "land/$name" || fail "resume: branch land/$name (checked out in another worktree?)"
    last="$(cat "$log_dir/failed-phase" 2>/dev/null || echo land)"
    step "RESUME at land/$name $(git rev-parse --short HEAD); the failed run stopped in: $last"
    rm -f "$log_dir/failed-phase"
    base="$(git merge-base HEAD origin/main)"
  else
    rm -f "$log_dir/bake-kept" "$phases_file" "$log_dir/merged" "$log_dir/dropped" "$log_dir/specs-applied"
    last=""
    was="$(git rev-parse HEAD)"
    git reset -q --hard
    git clean -fdq -e data/world/
    git checkout -q -B "land/$name" origin/main || fail "branch land/$name (uncommitted changes in $wt?)"
    base="$(git rev-parse HEAD)"
    room_prints_before "$was"
  fi
  premerge="$(git rev-parse HEAD)"
  phase=merge
  for b in "${branches[@]}"; do
    if git merge -q --no-edit "origin/$b" > "$log_dir/merge.log" 2>&1; then echo "$b" >> "$log_dir/merged"; step "merged $b"; continue; fi
    mapfile -t conflicted < <(git diff --name-only --diff-filter=U)
    resolved=1 views=0 facts=0
    for f in "${conflicted[@]}"; do
      case "$f" in
        docs/contracts/facts.json|docs/architecture/where-things-are-decided.md) facts=1 ;;
        data/overlays/props.json.gz) git checkout -q --ours "$f" && git add "$f" || resolved=0 ;;
        docs/adr/INDEX.md) python3 tools/adr_index.py merge >> "$log_dir/merge.log" 2>&1 && git add "$f" || resolved=0 ;;
        data/overlays/*_hand.json) python3 tools/hand_merge.py "$f" >> "$log_dir/merge.log" 2>&1 && git add "$f" || resolved=0 ;;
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
      echo "$b" >> "$log_dir/merged"; step "merged $b (resolved by script: ${conflicted[*]})"; continue
    fi
    step "DROPPED $b: conflicts in $(git diff --name-only --diff-filter=U | paste -sd' ')"
    git merge --abort; echo "$b" >> "$log_dir/dropped"
  done
  [[ -s "$log_dir/merged" ]] || (( resume )) || fail "no branch merged"
  [[ -z "$(git diff --name-only --diff-filter=U)" ]] || fail "unmerged paths"
  if [[ "$(git rev-parse HEAD)" != "$premerge" ]]; then
    changed=1
  else
    changed=0
  fi
  printf 'kind %s\nhome %s\npremerge %s\nbase %s\nlast %s\nchanged %s\n' "$( (( resume )) && echo resume || echo plain)" "$here" "$premerge" "$base" "${last:--}" "$changed" > "$attempt_file"
  carry=()
  for f in "${changelogs[@]+"${changelogs[@]}"}"; do carry+=("--changelog-file=$f"); done
  for f in "${orders[@]+"${orders[@]}"}"; do carry+=("--spec-order=$f"); done
  [[ -z "$sides_warn" ]] || carry+=("--sides-probe=warn:$sides_warn")
  [[ -z "$bake_from" ]] || carry+=("--bake-from=$bake_from")
  step "the merge exists: land/$name's own tools/land_package.sh goes on ($(git rev-parse --short HEAD))"
  exec "$wt/tools/land_package.sh" --continue "$name" "${carry[@]+"${carry[@]}"}"
  fail "exec of land/$name's own tools/land_package.sh"
fi

[[ -s "$attempt_file" ]] || { echo "land_package.sh: --continue $name: no attempt record $attempt_file (start it plain or --resume it)" >&2; exit 5; }
cd "$wt" || fail "landing worktree"
kind="$(attempt kind)" premerge="$(attempt premerge)" base="$(attempt base)" last="$(attempt last)" changed="$(attempt changed)"
[[ "$last" != - ]] || last=""
resume=0; [[ "$kind" != resume ]] || resume=1
mapfile -t merged < <(awk '!seen[$0]++' "$log_dir/merged" 2>/dev/null)
mapfile -t dropped < <(awk '!seen[$0]++' "$log_dir/dropped" 2>/dev/null)
branches=("${merged[@]+"${merged[@]}"}")
phase_base() { if phase_done "$1"; then echo "$premerge"; else echo "$base"; fi; }
specs_base="$(phase_base specs)" found_base="$(phase_base found)" sync_base="$(phase_base sync)"
if (( changed )); then
  [[ ! -s "$phases_file" ]] || step "the merge brought new commits: every phase after it runs again (done before: $(paste -sd' ' "$phases_file"))"
  rm -f "$phases_file"
elif [[ -s "$phases_file" ]]; then
  step "the merge brought nothing new: phases done in an earlier attempt stay done ($(paste -sd' ' "$phases_file"))"
fi
run_phase() {
  phase="$1"
  if phase_done "$1"; then step "$1: done in an earlier attempt"; return 0; fi
  "phase_$1"
  echo "$1" >> "$phases_file"
}

phase_facts() {
  [[ -f docs/contracts/facts.json && -f tools/facts.py ]] || return 0
  python3 tools/facts.py check > "$log_dir/facts-check.log" 2>&1 || fail "tools/facts.py check on the merged branches (facts-check.log)"
}
phase_publish() {
  [[ "$last" == land || "$last" == bake || "$last" == publish ]] || return 0
  keep_log "$log_dir/publish.log"
  step "publish: tools/publish_pending.sh $name"
  tools/publish_pending.sh "$name" > "$log_dir/publish.log" 2>&1
  case "$?" in
    0) ;;
    3) fail "the store push went out but its record was not committed (publish.log); data/world and land/$name are kept" ;;
    *) fail "the store push of the verified world failed again (publish.log); data/world and land/$name are kept" ;;
  esac
  while IFS= read -r line; do step "$line"; done < <(grep -E '^publish: ' "$log_dir/publish.log")
}
phase_sync() {
  tools/sync_checkout.sh "--from=$sync_base" > "$log_dir/sync.log" 2>&1 || fail "sync_checkout (sync.log)"
  [[ ! -f tools/hand_ids.py ]] || python3 tools/hand_ids.py check > "$log_dir/hand_ids.log" 2>&1 || fail "an id twice (hand_ids.log)"
}
phase_specs() {
  local specs=()
  python3 tools/place_by_hand.py changed "$specs_base" HEAD > "$log_dir/specs-changed.txt" 2>> "$log_dir/apply.log" \
    || fail "which specs changed (place_by_hand.py changed, apply.log)"
  local really order s kept apply_from
  mapfile -t really < "$log_dir/specs-changed.txt"
  step "specs changed in content: ${#really[@]}"
  for order in "${orders[@]+"${orders[@]}"}"; do while read -r s; do
    [[ -n "$s" && " ${really[*]} " == *" tools/place_by_hand/$s "* ]] && specs+=("tools/place_by_hand/$s"); done < "$order"; done
  for s in "${really[@]+"${really[@]}"}"; do [[ " ${specs[*]} " == *" $s "* ]] || specs+=("$s"); done
  printf '%s\n' "${specs[@]+"${specs[@]}"}" | grep . > "$log_dir/specs-applied"
  (( ${#specs[@]} )) || return 0
  step "apply ${#specs[@]} specs --force"
  apply_from=$(( $(wc -l < "$log_dir/apply.log" 2>/dev/null || echo 0) + 1 ))
  for s in "${specs[@]}"; do python3 tools/place_by_hand.py apply --force "$s" >> "$log_dir/apply.log" 2>&1 || fail "apply $s (apply.log)"; done
  kept="$(tail -n "+$apply_from" "$log_dir/apply.log" | grep -c '(newer: ' || true)"
  (( kept == 0 )) || step "kept $kept newer hand lines an older spec would have taken (apply.log, '(newer: ')"
  git add data/overlays/layout_hand.json tools/place_by_hand/applied && git -c user.email=lachupe@gmail.com commit -q -m "Apply the package's map edits to the hand layer ($name)" || step "hand layer unchanged"
}
map="$(python3 tools/store_paths.py map)"
found() { tools/godot_slot.sh ./run.sh --headless --no-header --script tools/found.gd -- "$@"; }
phase_found() {
  if ! git diff --name-only "$found_base"...HEAD -- data/overlays tools/place_by_hand bake/steps/bake_answer.gd bake/steps/found_tool.gd tools/found.gd data/schemas/bake_answer.json src/shared/map | grep -q .; then
    step "found left alone: no map edits and no change to its exports or its rules in the package"
    return 0
  fi
  step "found"
  found "--map=$map" run > "$log_dir/found-run.log" 2>&1 || fail "found run (found-run.log)"
  local flagged band code
  flagged="$(grep -oE "[0-9]+ flagged" "$log_dir/found-run.log" | head -n 1 | grep -oE "^[0-9]+")"
  band="$(python3 -m bake.tools.count_bands judge found_flags "${flagged:-0}" --what="found diff: ${flagged:-0} flagged entries (found-run.log)")"
  code=$?
  step "$band"
  (( code == 0 )) || fail "found diff has flagged entries past the band (found-run.log)"
  found review > /dev/null 2>&1; found accept --all > /dev/null 2>&1
  found "--map=$map" bake-input > /dev/null 2>&1 || fail "found bake-input"
  found "--map=$map" status > "$log_dir/found-status.log" 2>&1 || fail "found status"
  git add data/overlays/found.json && git -c user.email=lachupe@gmail.com commit -q -m "found.json refreshed for package $name" || step "found unchanged"
}
phase_preflight() {
  local specs=() sides_flag=() code
  mapfile -t specs < <(cat "$log_dir/specs-applied" 2>/dev/null)
  step "preflight: tools/preflight.sh (${#specs[@]} applied spec(s) checked)"
  keep_log "$log_dir/preflight.log"
  if [[ -n "$sides_warn" ]]; then
    sides_flag=(--sides-probe=warn)
    step "WARN: the side probe's red is held as a warning by the coordinator (--sides-probe=warn): $sides_warn"
  fi
  tools/preflight.sh "--out=$log_dir/preflight" "--map=$map" "${sides_flag[@]+"${sides_flag[@]}"}" "${specs[@]+"${specs[@]}"}" > "$log_dir/preflight.log" 2>&1
  code=$?
  grep '^preflight: ' "$log_dir/preflight.log" | tail -n 12 >> "$log_dir/steps.log"
  if grep -q 'SIDES PROBE NOT RUN' "$log_dir/preflight.log"; then
    say "coordinator: package $name: $(grep -m 1 '^preflight: SIDES PROBE NOT RUN' "$log_dir/preflight.log" | sed 's/^preflight: //')"
  fi
  (( code == 0 )) || fail "preflight (preflight.log)"
}
phase_props() {
  if [[ -f bake/needs.py && -f tests/test_props_layer_fresh.py ]] && python3 -m bake.needs > /dev/null 2>&1 \
     && ! python3 -m unittest tests.test_props_layer_fresh > "$log_dir/props-fresh.log" 2>&1; then
    step "props layer stale and no world bake to renew it: tools/props_bake.sh"
    tools/props_bake.sh > "$log_dir/props-bake.log" 2>&1 || fail "props bake (props-bake.log)"
    git add data/overlays/props.json.gz && git -c user.email=lachupe@gmail.com commit -q -m "Props layer baked for package $name" || step "props layer unchanged"
  fi
}
phase_bands() {
  (( ! resume )) && [[ -f bake/tools/band_dry_run.py ]] && ! git diff --quiet "$base" HEAD -- data/count_bands.json || return 0
  step "band dry run: the changed verify limits against today's world (bands-dry-run.log)"
  python3 -m bake.tools.band_dry_run --old="$base" > "$log_dir/bands-dry-run.log" 2>&1
  while IFS= read -r line; do
    step "$line"
    say "coordinator: package $name: $line"
  done < <(grep -E '^warn: ' "$log_dir/bands-dry-run.log")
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
feed_tied() {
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
  if (( code == 0 || code == 7 )); then
    step "feed: records landed $(git rev-parse --short HEAD) (feed-land.log)"
    (( code == 0 )) || step "feed: $(grep -F 'land.sh: RED: ' "$log_dir/feed-land.log" | tail -n 2 | paste -sd' ')"
  else
    step "feed: the records commit did not land (feed-land.log); land it from $wt: tools/land.sh --session=Coordinator --no-tests"
  fi
}
drop_red_branches() {
  local record reds rest=() drop=() b orig
  record="$(git rev-parse --git-common-dir)/gate-results/$(git rev-parse HEAD).json"
  [[ -f "$record" && -f tools/package_culprit.py ]] || return 0
  reds="$(python3 -c 'import json, sys; print(",".join(json.load(open(sys.argv[1])).get("new_reds") or []))' "$record" 2>/dev/null)"
  [[ -n "$reds" ]] || return 0
  mapfile -t drop < <(python3 tools/package_culprit.py "--base=$base" "--reds=$reds" "${merged[@]}" 2>> "$log_dir/culprit.log") \
    || { step "gate red ($reds): no single cause among the merged branches (culprit.log)"; return 0; }
  (( ${#drop[@]} )) || return 0
  for b in "${merged[@]}"; do [[ " ${drop[*]} " == *" $b "* ]] || rest+=("$b"); done
  orig="$(git rev-parse HEAD)"
  git reset -q --hard "$base"
  for b in "${rest[@]}"; do
    if ! git merge -q --no-edit "origin/$b" >> "$log_dir/merge.log" 2>&1; then
      git merge --abort 2>/dev/null; git reset -q --hard "$orig"
      step "gate red ($reds) belongs to ${drop[*]}, but the rest does not merge cleanly without it ($b): the package fails whole"
      return 0
    fi
  done
  merged=("${rest[@]}") dropped+=("${drop[@]}") phase=merge
  printf '%s\n' "${merged[@]}" > "$log_dir/merged"
  printf '%s\n' "${dropped[@]}" > "$log_dir/dropped"
  rm -f "$phases_file"
  python3 tools/landing_queue.py "--queue=$storage/landing-queue.txt" resume "$name" --no-start >> "$log_dir/culprit.log" 2>&1
  step "DROPPED for the gate red ($reds): ${drop[*]} (culprit.log); land/$name merged again with the rest, --resume $name next: ${rest[*]}"
  say "coordinator: package $name: gate red $reds belongs to ${drop[*]}: DROPPED, back to its session; the other ${#rest[@]} branch(es) go on (--resume $name, first in the queue)."
}
phase_land() {
  step "land.sh --gate --bake (merged: ${merged[*]}${dropped:+; dropped: ${dropped[*]}})"
  local changelog="" bake kept_bake code
  if (( ${#changelogs[@]} == 1 && ${#dropped[@]} == 0 )); then changelog="${changelogs[0]}"
  elif (( ${#changelogs[@]} )); then step "CHANGELOG: ${#changelogs[@]} file(s) NOT used (${dropped:+dropped: ${dropped[*]}; }only the merged branches' Changelog: trailers land); check the entry after the landing"; fi
  bake=(--bake "--bake-record=$log_dir/bake-kept")
  kept_bake="$(cat "$log_dir/bake-kept" 2>/dev/null)"
  if (( resume )) && [[ -n "$kept_bake" && -f "$kept_bake/failed.json" ]]; then
    bake+=("--bake-resume=$kept_bake" ${bake_from:+"--bake-from=$bake_from"})
    step "bake: a bake continues the kept failed run $kept_bake${bake_from:+ from step $bake_from}"
  elif [[ -n "$bake_from" ]]; then
    fail "--bake-from=$bake_from: no kept bake named in $log_dir/bake-kept"
  fi
  keep_log "$log_dir/land.log"
  tools/land.sh --session="Coordinator" --gate "${bake[@]}" ${changelog:+"--changelog-file=$changelog"} > "$log_dir/land.log" 2>&1
  code=$?
  tail -n 5 "$log_dir/land.log" >> "$log_dir/steps.log"
  (( code == 1 && ! resume )) && drop_red_branches
  if (( code == 7 )); then
    while IFS= read -r line; do step "$line"; say "coordinator: package $name: $line"; done < <(grep -F 'land.sh: RED: ' "$log_dir/land.log")
    code=0
  fi
  (( code == 0 )) || fail "land.sh exit $code (land.log)"
}

phase=facts; phase_facts
phase=publish; phase_publish
for p in sync specs found preflight props bands land; do run_phase "$p"; done
rm -f "$log_dir/failed-phase"
room_prints_after
step "LANDED $(git rev-parse --short HEAD)${dropped:+; dropped: ${dropped[*]}}"
feed_tied
say "coordinator: package $name ENDED, landed $(git rev-parse --short HEAD) ($(date +%H:%M))${dropped:+; dropped: ${dropped[*]}}."
next_package
exit 0
