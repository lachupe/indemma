---
id: "FIX.1821"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "launcher_run_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "launcher_run_smoke"
deep_check: "Verify installer locking and update behavior"
---

# FIX.1821 — Own launcher checks through fetch and retry

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Own launcher checks through fetch and retry. Preserve normal operation. No performance changes or bake.

## Acceptance

- Repeated check and reset requests cannot race an active update, including while waiting for retry. A subsequent fresh check works.
- Exercise the failure and the successful path without a live game.

## Validation

tests/launcher_run_smoke.gd and Verify installer locking and update behavior.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
