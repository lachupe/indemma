---
id: "FIX.1855"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_package_locks.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_package_locks.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1855 — Publish complete push lock ownership and read process identity safely

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Publish complete push lock ownership and read process identity safely. Preserve normal operation. No performance changes or bake.

## Acceptance

- Interrupted publication cannot leave an empty lock. Recognize stopped owners and names with spaces. Preserve manual locks.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_package_locks.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.
