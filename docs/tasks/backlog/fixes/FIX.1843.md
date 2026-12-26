---
id: "FIX.1843"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_planes_state.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_planes_state.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1843 — Require four in-bounds grid samples for bilinear height reads

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Require four in-bounds grid samples for bilinear height reads. Preserve normal operation. No performance changes or bake.

## Acceptance

- Negative, short and edge slices cannot sample unrelated heights or mask verification failures. Interior interpolation is unchanged.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_planes_state.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
