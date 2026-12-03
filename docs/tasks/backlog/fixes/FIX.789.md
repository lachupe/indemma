---
id: "FIX.789"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.789 — Landing tools: the queue does not start a line added after a package ended; queued landings fill the disk with worktrees
## Goal and scope

Two landing-tool faults of 2026-12-01/02 (the coordinator):
1. The landing queue started its next line only when a package ended (land_package.sh next_package). A line added after
   the last package had ended sat idle: ledge778c waited until started by hand.
2. The test machine's disk filled twice (21:00, 00:41). The second time each queued landing (the coordinator's wrapper)
   had made a full 4-7 GB worktree, then waited in `land.sh --queue-wait`; the store push of that hour lost the world pack
   (FIX.788).

Owned: tools/landing_queue.py, tools/land.sh, tools/land_package.sh, tools/lib/disk_floor.sh, tools/lib/machine.sh and
tools/machine.sh (DISK_FLOOR_GB), docs/manual/landing.md.

## Acceptance

- `landing_queue.py add` starts the first line (tools/land_package.sh, detached) when no package runs
  (tools/godot_slot.sh --package-status); while one runs it only queues; `--no-start` only queues; `start` starts it later.
- `land.sh --sha=SHA --name=NAME` run from the shared checkout waits first in the queue with no worktree, checks the disk
  floor, then makes <main>-NAME-landing on land1/NAME at SHA, lands from it with the queue still held, and removes it.
- Under DISK_FLOOR_GB free (machine.conf; default 40, 0 = off) land.sh makes no landing worktree (exit 6) and starts no
  release bake, and land_package.sh makes no landing worktree; each says what to do (free space, skill indemma-cleanup).

## Validation

tests/test_landing_queue.py (add with no package running starts the line; while one runs only queues; --no-start and
start), tests/test_landing.py LandFromSha (lands from a SHA and removes the worktree; under the floor no worktree; none
while another landing holds the queue), tests/test_godot_slot.py (the new key), quick_gate.

## Decisions and evidence

- Coordinator, 2026-12-02 (stabilization, the user away): one FIX for both, fixed at the source with rule tests; floor
  40 GB in machine.conf. The coordinator's land-generic.sh (in storage's tmp folder) made the worktree before waiting: it can now call
  `tools/land.sh --sha= --name=` instead (its merge-main retry for ticket .md conflicts stays the coordinator's).

## Handoff / resume

Updated: 2026-12-02
Commit: branch fix/landing-queue-disk
Implemented: see Acceptance
Validation: test_landing (30), test_landing_queue (7), test_godot_slot, test_machine, test_package_locks, test_package_status pass
Next action: land; switch land-generic.sh to `land.sh --sha= --name=`
Blockers / unverified: the retry loop of land-generic.sh (merge main, keep all blocks, land again) is not in land.sh
Follow-up (branch fix/land-ticket-merge, on top of fix/landing-queue-disk; the coordinator, 2026-12-02: "move the retry
  into land.sh"): land.sh's finish_conflicted_merge resolves conflicts in ticket records (docs/tasks/**/*.md but
  pipeline.md and the category READMEs) with tools/merge_ticket_blocks.py: both sides' blocks kept in the body (the
  branch's, then main's), main's side in the front matter, an unclosed conflict left as it was; the landing goes on.
  Any other conflict still exits 3. With it, the coordinator's land-generic.sh (in storage's tmp folder) can retire for `land.sh --sha= --name=`.
  Tests: test_merge_ticket_blocks (3), test_landing (two slices' blocks land together; a conflict outside tickets stops).
Closed/marked by the wide round 2026-12-03: landed 1920e5abc and earlier; tools/merge_ticket_blocks.py present; tool-only; tests/test_merge_ticket_blocks.py drives it and passes on main; may close under ADR 0222 once test_landing runs. Status needs-verification.

