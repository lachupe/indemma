---
id: "FIX.1049"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d393cfbd1499 2026-12-10"
stage: "shots"
branch: "fix/1049-worktree-store"
stage_note: "landed 2026-12-10, test-only: python3 tools/verify_tickets.py prove FIX.1049 (no pictures)"
prove_by: "test_store_paths.py,test_worktree_remove.py"
---

# FIX.1049 — Removing a worktree leaves its bake store and kept states behind (<storage>/bake-store/<checkout>/, GBs)
## Goal and scope

tools/land.sh removes a package's worktree (`git worktree remove`) but not its `<storage>/bake-store/<checkout>/` folder: the piece store
(3.6 GB for indemma-landing) and, since PERF.79, the kept states in `keep/` (about 1.45 GB). Removing a worktree removes its bake store
folder too. Owned paths: tools/land.sh (worktree removal). Found in the PERF.79 review (M1), 2026-12-10.

Fact and owner: none new.

## Acceptance

- After a worktree is removed, no `<storage>/bake-store/<its folder name>/` is left; another checkout's folder is untouched.

## Validation

A Python or shell test on a made-up storage folder; quick_gate.

## Decisions and evidence

`<storage>/bake-model/switch/REVIEW-PERF79.md` (M1).

## Handoff / resume

Updated: 2026-12-10
Commit: pending; the linked worktree's Git index is read-only in this session
Implemented: `tools/worktree_remove.py` removes the registered worktree with Git, then removes its private folder as resolved by `bake_store()`. Landing, iGPU reruns, and the cleanup instructions use this entry point. The tests forbid direct Git removal commands in top-level tool scripts.
Validation: `tests/test_worktree_remove.py` passed (13 tests using temporary repositories and storage). `tests/test_store_paths.py` passed (28 tests).
Next action: Commit the implementation once the branch's Git index is writable. Run the normal gate after the active bake ends.
Blockers / unverified: The landing and iGPU flows and the full gate remain unverified.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (d393cfbd14 2026-12-10 One tool removes a worktree and its bake store); not re-verified by picture.
