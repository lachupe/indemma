#!/usr/bin/env bash

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
say() { echo "knowledge_push: $*"; }
refuse() { echo "knowledge_push: $*" >&2; cleanup; exit 1; }
tmp=""
cleanup() {
  if [[ -n "$tmp" ]]; then
    git -C "$repo" worktree remove --force "$tmp" > /dev/null 2>&1
    rm -rf "$tmp"
    tmp=""
  fi
}

usage() {
  cat >&2 <<'TEXT'
usage: tools/knowledge_push.sh [BRANCH]
Publishes the knowledge checkout's main to origin by fast-forward only. Local commits on main are rebased onto
origin/main first; with BRANCH (local, else origin/BRANCH) main then fast-forwards to it. Changes in the tree that
holds main, a rebase with conflicts, a BRANCH that is not a fast-forward and any forced push are refused.
TEXT
  exit 2
}
case "${1:-}" in -h|--help) usage ;; esac
(( $# <= 1 )) || usage
branch="${1:-}"
repo="$(python3 "$here/tools/store_paths.py" knowledge)" || refuse "no knowledge checkout found"
git -C "$repo" rev-parse --git-dir > /dev/null 2>&1 || refuse "$repo is not a git checkout"

git -C "$repo" fetch -q origin || refuse "fetch from origin failed"
git -C "$repo" rev-parse -q --verify refs/remotes/origin/main > /dev/null || refuse "origin has no main"
if ! git -C "$repo" rev-parse -q --verify refs/heads/main > /dev/null; then
  git -C "$repo" branch -q main origin/main || refuse "could not make main from origin/main"
fi

holder="$(git -C "$repo" worktree list --porcelain | awk '/^worktree /{path=substr($0, 10)} $0 == "branch refs/heads/main" {print path}')"
if [[ -n "$holder" ]]; then
  work="$holder"
  [[ -z "$(git -C "$work" status --porcelain --untracked-files=no)" ]] || refuse "$work holds main and has changes: commit or move them first"
else
  tmp="$(mktemp -d)"
  git -C "$repo" worktree add -q "$tmp/main" main || refuse "could not open main in a temporary worktree"
  tmp="$tmp/main"
  work="$tmp"
fi

before="$(git -C "$work" rev-parse --short HEAD)"
if ! git -C "$work" rebase -q origin/main > /dev/null 2>&1; then
  git -C "$work" rebase --abort > /dev/null 2>&1
  refuse "main's local commits do not rebase onto origin/main cleanly: rebase aborted, main left at $before"
fi

if [[ -n "$branch" ]]; then
  if git -C "$work" rev-parse -q --verify "refs/heads/$branch" > /dev/null; then
    ref="refs/heads/$branch"
  elif git -C "$work" rev-parse -q --verify "refs/remotes/origin/$branch" > /dev/null; then
    ref="refs/remotes/origin/$branch"
  else
    refuse "no branch $branch, local or on origin"
  fi
  git -C "$work" merge-base --is-ancestor HEAD "$ref" \
    || refuse "$branch is not a fast-forward of main: rebase it onto origin/main (git rebase origin/main $branch) and run again"
  git -C "$work" merge -q --ff-only "$ref" > /dev/null || refuse "main did not fast-forward to $branch"
fi

target="$(git -C "$work" rev-parse HEAD)"
if [[ "$target" == "$(git -C "$work" rev-parse origin/main)" ]]; then
  say "main already at ${target:0:9} on origin"
  cleanup
  exit 0
fi
git -C "$work" push -q origin main:main || refuse "origin refused main at ${target:0:9} (pushed without force)"
remote="$(git -C "$repo" ls-remote origin refs/heads/main | cut -f1)"
[[ "$remote" == "$target" ]] || refuse "origin's main reads ${remote:0:9}, not ${target:0:9}"
say "main at ${target:0:9} on origin (from ${before})${branch:+, fast-forwarded to $branch}"
cleanup
