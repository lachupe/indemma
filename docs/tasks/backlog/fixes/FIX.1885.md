---
id: "FIX.1885"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
worker_size: "medium"
topic_plan: "self"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
verification: {"test": "test_requests_worker.py"}
fast_check: "test_requests_worker.py"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Fixed-width Worker comparison regression"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T10:02:39Z"}
---

# FIX.1885 — Use fixed-length comparison for administrator credentials

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Use fixed-length comparison for administrator credentials. Preserve normal operation. No performance changes or bake.

## Acceptance

- All nonmatching credentials are refused and equal tokens work. Compare fixed-size values without branching on secret length.
- Exercise the failure and the successful path without a live game.

## Validation

Run tests/test_requests_worker.py and the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
