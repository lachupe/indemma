---
id: "FIX.1856"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "window_guides_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "window_guides_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:38:23Z"}
---

# FIX.1856 — Retire stale guides and finish pending plans on view replacement

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Retire stale guides and finish pending plans on view replacement. Preserve normal operation. No performance changes or bake.

## Acceptance

- Guide batches disappear with the final stale room. Rebuild and reload cannot abandon plan work.
- Exercise the failure and the successful path without a live game.

## Validation

tests/window_guides_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
