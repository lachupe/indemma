#!/usr/bin/env bash
# What runs and waits on this machine, in one look: for the coordinator after a context compaction, a restart or a long wait,
# when what it started is no longer in its head (docs/COORDINATOR.md). Run it on the test machine (from the laptop:
# `ssh TEST_HOST 'cd mume/indemma && tools/coordinator_status.sh'`). It reads only; nothing is started or stopped.
#   tools/coordinator_status.sh
set -uo pipefail
cd "$(dirname "$0")/.."
storage="$(python3 tools/store_paths.py storage)"
echo "== package"; tools/godot_slot.sh --package-status || echo "none runs"
echo "== landing queue (the next package takes every line that is not --alone)"; python3 tools/landing_queue.py show; [[ -s "$storage/landing-queue.txt" ]] || echo "empty"
echo "== the last packages"
for log in $(ls -t "$storage"/packages/*/steps.log 2>/dev/null | head -n 4); do printf '%s: %s\n' "$(basename "$(dirname "$log")")" "$(grep '^== ' "$log" | tail -n 1)"; done
echo "== recorded jobs (tools/wait_for.sh NAME waits; DIED = ended without a status)"; tools/job.sh list | sort -k4 -n | head -n 15
echo "== wait loops older than 3 h (tools/job.sh waiters --stop ends them)"; tools/job.sh waiters
echo "== pipeline (docs/tasks/pipeline.md as checked out here; gate and package rows are the next package)"
grep -m 1 '^Counts:' docs/tasks/pipeline.md
awk '/^## (gate|package|baking) /{show=1; print; next} /^## /{show=0} show && /^- /{print substr($0, 1, 160)}' docs/tasks/pipeline.md
echo "== pictures (FIX.791 step 10: each landing's own tickets; capture --queue takes the oldest, on the picture machine)"
python3 tools/verify_tickets.py queue | head -n 10; python3 tools/verify_tickets.py debt
echo "== channel: tools/channel.sh --as=laptop|desktop new   (your side's file follows from --as; never pick one by hand)"
