---
id: "FIX.1822"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "test_requests_worker.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_requests_worker.py"
deep_check: "Use local interleaved D1 and R2 stand-ins, including a failed delete and retry"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:30:34Z"}
---

# FIX.1822 — Keep picture uploads and cleanup consistent across request races

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Keep picture uploads and cleanup consistent across request races. Preserve normal operation. No performance changes or bake.

## Acceptance

- Only the current request owner can attach one upload. Losing or failed writes cannot replace a winner or leak an untracked picture. Retrying deletion is safe.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_requests_worker.py and Use local interleaved D1 and R2 stand-ins, including a failed delete and retry.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
