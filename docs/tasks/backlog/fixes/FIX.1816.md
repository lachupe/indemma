---
id: "FIX.1816"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "test_releases_worker.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_releases_worker.py"
deep_check: "Exercise the local R2 stand-in with mixed conditions and ranges"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:28:59Z"}
---

# FIX.1816 — Return accurate release download errors and conditional responses

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Return accurate release download errors and conditional responses. Preserve normal operation. No performance changes or bake.

## Acceptance

- Malformed URL encoding is rejected, failed preconditions are distinguished from cache hits and storage outages from invalid ranges on GET and HEAD.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_releases_worker.py and Exercise the local R2 stand-in with mixed conditions and ranges.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
