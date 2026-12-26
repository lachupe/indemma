---
id: "FIX.1835"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "user_data_migration_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "user_data_migration_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1835 — Preserve migration inputs and report failed moves

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Preserve migration inputs and report failed moves. Preserve normal operation. No performance changes or bake.

## Acceptance

- Atomic replacement preserves configuration on failure. Rename failures are surfaced while existing destinations remain safe.
- Exercise the failure and the successful path without a live game.

## Validation

tests/user_data_migration_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
