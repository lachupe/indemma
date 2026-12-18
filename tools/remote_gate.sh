#!/usr/bin/env bash
# The coordinator's gate on the test machine, from the edit machine (docs/tasks/agent-efficiency/PLAN.md, H). The edit machine runs no
# Godot, so every gate runs on the test machine (`ssh TEST_HOST`) in ~/mume/indemma-tests, a detached test checkout; on
# 2026-10-22/23 the steps were typed by hand for nine branches and got wrong twice (a conflicted merge gated, a test name
# that does not exist). One command does them the same way every time:
#
#   tools/remote_gate.sh BRANCH [name_smoke ... | --auto] [quick_gate options, e.g. --no-cache]
#   tools/remote_gate.sh --record-main               keep main's map-tier result for origin/main (F), so a branch's reds
#                                                    can be told from main's
#
# On the desktop, in the test checkout, it: refuses when the checkout has modified tracked files or is mid merge, rebase,
# cherry-pick or bisect; fetches; refuses when origin/BRANCH does not contain origin/main (merge main on the branch and
# push it; never merge in the test checkout); checks out origin/BRANCH detached; `tools/store.sh pull` and `check`;
# `./run.sh --headless --import`; `tools/quick_gate.sh` with the names (none, and no --auto: only what the branch
# changed), or A's choice with --auto; deletes the untracked .uid files the import leaves (they block the next checkout; the
# gate has already named any the branch forgot); prints the gate line, the reds and, where main's result is stored,
# which of them are red on main too. Exit: as quick_gate (0 passed, 1 failed, 5 refused/usage, 75 no slot), 1 for a
# refusal of the checkout or a failed pull/import.
#
# Where the test checkout is missing (a fresh test machine), it is made first: a detached worktree of the test machine's
# main checkout at origin/main, readied by tools/worktree_setup.sh, so it shares that checkout's machine.conf, store and
# import cache (FIX.891).
#
# Settings: REMOTE_GATE_SSH (default "ssh TEST_HOST": test_host in tools/lib/machine.sh), REMOTE_GATE_DIR (default ~/mume/indemma-tests, on the desktop),
# REMOTE_GATE_MAIN (the test machine's main checkout the test checkout is made from, default ~/mume/ and this checkout's
# main folder name), REMOTE_GATE_WAIT (seconds a gate waits for another one in the checkout, default 7200: one gate at a
# time, by flock).
set -uo pipefail

remote_main() {
  local mode="$1" branch="$2" dir="$3" main="$4"; shift 4
  local log="${TMPDIR:-/tmp}/remote-gate-$$"
  mkdir -p "$log"
  fail() { echo "remote_gate: REFUSED: $*" >&2; exit 1; }
  dir="${dir/#\~/$HOME}"
  main="${main/#\~/$HOME}"
  if [[ ! -e "$dir" ]]; then
    git -C "$main" rev-parse --git-dir > /dev/null 2>&1 || fail "no test checkout at $dir and no main checkout at $main to make it from"
    exec 8> "$(git -C "$main" rev-parse --path-format=absolute --git-common-dir)/remote-gate-make.lock"
    flock -w "${REMOTE_GATE_WAIT:-7200}" 8 || fail "another gate is making the test checkout"
    if [[ ! -e "$dir" ]]; then
      git -C "$main" fetch -q origin || fail "git fetch origin failed in $main"
      git -C "$main" worktree add -q --detach "$dir" origin/main > "$log/make.log" 2>&1 ||
        { tail -n 15 "$log/make.log" >&2; fail "could not make the test checkout $dir from $main"; }
      echo "remote_gate: made the test checkout $dir (a detached worktree of $main)"
      (cd "$dir" && tools/worktree_setup.sh) > "$log/setup.log" 2>&1 ||
        { tail -n 15 "$log/setup.log" >&2; python3 -B "$main/tools/worktree_remove.py" --force "$dir" > /dev/null 2>&1
          fail "tools/worktree_setup.sh failed in the new test checkout ($log/setup.log); it was removed, the next gate makes it again"; }
    fi
    exec 8>&-
  fi
  cd "$dir" 2>/dev/null || fail "no test checkout at $dir"
  gitdir="$(git rev-parse --absolute-git-dir)"
  # One gate at a time in the test checkout: a second one would check another branch out under the first (2026-10-23,
  # three sessions gating at once). It waits its turn, REMOTE_GATE_WAIT seconds at most (default two hours).
  exec 9> "$gitdir/remote-gate.lock"
  if ! flock -n 9; then
    echo "remote_gate: the test checkout is busy with another gate; waiting (at most ${REMOTE_GATE_WAIT:-7200} s)"
    flock -w "${REMOTE_GATE_WAIT:-7200}" 9 || fail "the test checkout stayed busy for ${REMOTE_GATE_WAIT:-7200} s"
  fi
  for state in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD BISECT_LOG rebase-merge rebase-apply; do
    [[ ! -e "$gitdir/$state" ]] || fail "the test checkout is mid-operation ($state): finish or abort it by hand; never merge there"
  done
  dirty="$(git status --porcelain --untracked-files=no)"
  [[ -z "$dirty" ]] || fail "the test checkout has modified tracked files: $(echo "$dirty" | head -n 3 | tr '\n' ';')"
  git fetch -q origin || fail "git fetch origin failed"
  if [[ "$mode" == main ]]; then
    target=origin/main
  else
    git rev-parse --verify -q "origin/$branch" > /dev/null || fail "origin/$branch does not exist: push the branch first"
    git merge-base --is-ancestor origin/main "origin/$branch" ||
      fail "origin/$branch does not contain origin/main: merge main on the branch and push it (never merge in the test checkout)"
    target="origin/$branch"
  fi
  git checkout -q --detach "$target" || fail "checkout of $target failed"
  echo "remote_gate: at $(git rev-parse --short HEAD) ($target)"
  cleanup_uids() { git ls-files --others --exclude-standard -- '*.uid' | while IFS= read -r f; do rm -f -- "$f"; done; }
  trap cleanup_uids EXIT
  # The packs, the native libraries and the import: tools/sync_checkout.sh (no --from: everything is checked).
  tools/sync_checkout.sh > "$log/sync.log" 2>&1
  code=$?
  (( code == 75 )) && { echo "remote_gate: NO SLOT for the import (not a failure; run it again)"; exit 75; }
  (( code == 0 )) || { tail -n 15 "$log/sync.log" >&2; fail "tools/sync_checkout.sh failed with $code ($log/sync.log)"; }
  tools/store.sh check > "$log/check.log" 2>&1 || { tail -n 15 "$log/check.log" >&2; fail "tools/store.sh check failed ($log/check.log)"; }
  if [[ "$mode" == main ]]; then
    tools/quick_gate.sh --record-main --no-fetch 2>&1 | tee "$log/gate.log"
    exit "${PIPESTATUS[0]}"
  fi
  # The gate leaves gate.json (status, logs, counts) in GATE_OUT_DIR: read the fields, not the wording of gate.log.
  export GATE_OUT_DIR="$log/gate"
  tools/quick_gate.sh "$@" 2>&1 | tee "$log/gate.log"
  gate=${PIPESTATUS[0]}
  # Which reds are red on main too (F), for a gate that named tests: from its results file, when main's result is stored.
  gatelogs=""
  if [[ -f "$log/gate/gate.json" ]]; then gatelogs="$(python3 tools/gate_json.py get "$log/gate/gate.json" logs 2>/dev/null)"
  else gatelogs="$(sed -n 's/.*logs in \(.*\)$/\1/p' "$log/gate.log" | tail -n 1)"   # a branch whose gate predates gate.json
  fi
  results="$gatelogs/tests/results.txt"
  if (( gate == 1 )) && [[ -s "$results" && -f tools/gate_results.py && "$*" != *--auto* ]]; then
    python3 tools/gate_results.py compare "$results" 2>&1 | sed 's/^/remote_gate: /'
  fi
  echo "remote_gate: gate exit $gate; logs on the desktop in ${gatelogs:+$gatelogs and }$log"
  exit "$gate"
}

if [[ "${1:-}" == --help || "${1:-}" == -h || $# -eq 0 ]]; then awk 'NR > 1 && !/^#/ { exit } NR > 1 { sub(/^# ?/, ""); print }' "$0"; exit 5; fi
mode=gate
if [[ "$1" == --record-main ]]; then mode=main; branch=main; shift
else
  branch="$1"; shift
  [[ "$branch" =~ ^[A-Za-z0-9._/-]+$ && "$branch" != -* ]] || { echo "remote_gate: not a branch name: $branch" >&2; exit 5; }
fi
for argument in "$@"; do
  [[ "$argument" =~ ^[A-Za-z0-9._=/@:-]+$ ]] || { echo "remote_gate: unexpected argument: $argument" >&2; exit 5; }
done
source "$(dirname "$0")/lib/machine.sh"
read -ra ssh_command <<< "${REMOTE_GATE_SSH:-ssh $(test_host)}"
dir="${REMOTE_GATE_DIR:-~/mume/indemma-tests}"
main="${REMOTE_GATE_MAIN:-~/mume/$(basename "$(cd "$(git -C "$(dirname "$0")" rev-parse --path-format=absolute --git-common-dir)/.." && pwd)")}"
printf -v quoted ' %q' "$mode" "$branch" "$dir" "$main" "$@"
{ [[ -z "${REMOTE_GATE_WAIT:-}" ]] || printf 'REMOTE_GATE_WAIT=%q\n' "$REMOTE_GATE_WAIT"; declare -f remote_main; echo 'remote_main "$@"'; } | "${ssh_command[@]}" "bash -s --$quoted"
