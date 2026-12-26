---
id: "FIX.1869"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "architecture_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "architecture_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:43:25Z"}
---

# FIX.1869 — Close blind spots in architectural source checks

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Close blind spots in architectural source checks. Preserve normal operation. No performance changes or bake.

## Acceptance

- Handle split calls, trailing comments, private receiver forms, scoped names and literal paths. Cover code and string counterexamples and remove exposed violations.
- Exercise the failure and the successful path without a live game.

## Validation

tests/architecture_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.
