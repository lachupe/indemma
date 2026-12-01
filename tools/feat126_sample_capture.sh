#!/usr/bin/env bash
# FEAT.126 stage 3: the user's look at the props layer, OFF SCREEN. The same 20 rooms and views, before (BASE: origin/main,
# which draws the word rules and the old readings layer) and after (this branch, which draws the props layer), on the real
# GPU under Xvfb (tools/render_capture_set.sh -> tools/headless_gpu_run.sh -> tools/capture_console.gd). Nothing opens on
# the screen. NOT run by the worker: the session that asks the user runs it (CAPTURES `ask`).
#
#   tools/feat126_sample_capture.sh OUT [--base=DIR] [--branch=DIR] [--views=play,playE,eyes0] [--only=before|after]
#
# BASE defaults to .claude/worktrees/f126base beside this checkout's worktrees: created at origin/main (detached, then
# tools/worktree_setup.sh) where it is missing, and brought to origin/main with a fetch. BRANCH defaults to this checkout.
# The pictures land in OUT/before/<room>-<view>.png and OUT/after/<room>-<view>.png; compare a pair with
# tools/capture_diff.py or look at them side by side. The text table of the same rooms: tools/feat126_sample_table.py.
#
# The rooms (MMapper ids): the six the user named (9360 a cavern archway, 111350 the Forest of Cobwebs, 21107 the natural
# archway, 120158 a dwarven mine, 120172 Bree's entrance hall, 4590 the hedge archway), a Shire hole (2448 Bag End), a shop
# (2897 Brenon Took's), a forest of named trees (109194 Thick Forest), and eleven more for coverage: 8771 a living-rock
# archway, 4 Weavers (loses many word props), 866 a storage room (crates and barrels), 6861 a cave with hand statues, 8006 the
# Fountain Square (hand fountain), 108507 a house that loses its rug, 21943 a HERB-flag shaft, 1794 a portcullis, 17262 a marble
# archway, 12 Cobblers Market (crate, barrel, stall lost), 117079 the Prancing Pony.
set -uo pipefail
cd "$(dirname "$0")/.."
here="$PWD"
out="${1:?give the output directory}"; shift
base="" branch="$here" views="play,playE,eyes0" only=""
for a in "$@"; do
  case "$a" in
    --base=*) base="${a#--base=}" ;;
    --branch=*) branch="${a#--branch=}" ;;
    --views=*) views="${a#--views=}" ;;
    --only=*) only="${a#--only=}" ;;
    *) echo "feat126_sample_capture.sh: unknown argument $a" >&2; exit 2 ;;
  esac
done
rooms="9360,111350,21107,120158,120172,4590,2448,2897,109194,8771,4,866,6861,8006,108507,21943,1794,17262,12,117079"
common="$(git rev-parse --git-common-dir)"
[[ -n "$base" ]] || base="$(cd "$common/.." && pwd)/.claude/worktrees/f126base"
if [[ ! -d "$base" ]]; then
  git fetch -q origin main || exit 1
  git worktree add --detach "$base" origin/main || exit 1
  (cd "$base" && tools/worktree_setup.sh) || exit 1
else
  git -C "$base" fetch -q origin main && git -C "$base" checkout -q --detach origin/main || { echo "feat126_sample_capture.sh: cannot bring $base to origin/main" >&2; exit 1; }
fi
mkdir -p "$out"
abs="$(cd "$out" && pwd)"
run() {  # DIR NAME: the capture set of that checkout, off screen
  echo "== $2: $(git -C "$1" rev-parse --short HEAD) at $1"
  (cd "$1" && CAPTURE_VIEWS="$views" tools/render_capture_set.sh "$abs/$2" forward_plus "$rooms") || { echo "feat126_sample_capture.sh: $2 failed" >&2; return 1; }
}
[[ "$only" == after ]] || run "$base" before || exit 1
[[ "$only" == before ]] || run "$branch" after || exit 1
echo "feat126_sample_capture.sh: pictures in $abs/before and $abs/after"
