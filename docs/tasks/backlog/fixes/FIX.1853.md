---
id: "FIX.1853"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_step_folders.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_step_folders.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1853 — Preserve cancellation when a bake child already exited

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Preserve cancellation when a bake child already exited. Preserve normal operation. No performance changes or bake.

## Acceptance

- Process group disappearance at either signal leaves the original stop visible and the child reaped.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_step_folders.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
