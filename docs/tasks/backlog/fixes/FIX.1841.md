---
id: "FIX.1841"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_piece_store.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_piece_store.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1841 — Accept only round-trippable piece store JSON

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Accept only round-trippable piece store JSON. Preserve normal operation. No performance changes or bake.

## Acceptance

- Reject nonfinite values, handle nested tuple set members without corrupting existing JSON or set data.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_piece_store.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
