---
id: "FIX.1820"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "test_store_reads.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_store_reads.py"
deep_check: "Exercise store and land input tests without a bake"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:30:07Z"}
---

# FIX.1820 — Use literal SQLite paths for every read-only piece reader

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Use literal SQLite paths for every read-only piece reader. Preserve normal operation. No performance changes or bake.

## Acceptance

- A file path with URI punctuation opens exactly the requested file in read-only mode, including read_piece.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_store_reads.py and Exercise store and land input tests without a bake.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
