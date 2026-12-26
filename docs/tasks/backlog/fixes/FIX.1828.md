---
id: "FIX.1828"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "test_piece_runner.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_piece_runner.py"
deep_check: "Controlled futures and cancellation tests"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:31:57Z"}
---

# FIX.1828 — Preserve the first piece runner failure and stop using failed sinks

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Preserve the first piece runner failure and stop using failed sinks. Preserve normal operation. No performance changes or bake.

## Acceptance

- Do not call a failed sink again or mask a worker error with a later sink error. Preserve valid interrupted work.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_piece_runner.py and Controlled futures and cancellation tests.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
