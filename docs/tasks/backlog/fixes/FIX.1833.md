---
id: "FIX.1833"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "client_scripts_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "client_scripts_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1833 — Do not leak rejected client script objects

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Do not leak rejected client script objects. Preserve normal operation. No performance changes or bake.

## Acceptance

- Reject unsupported base classes before constructing them or safely release every rejected instance while preserving supported scripts.
- Exercise the failure and the successful path without a live game.

## Validation

tests/client_scripts_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
