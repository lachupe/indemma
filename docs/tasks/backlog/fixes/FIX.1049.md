---
id: "FIX.1049"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
Commit: none
Implemented: nothing
Validation: none
Next action: remove the bake store folder where land.sh removes the worktree
Blockers / unverified: none
