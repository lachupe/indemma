---
id: "FIX.1805"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "job_queue_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "job_queue_smoke"
deep_check: "quit_pool_smoke"
---

# FIX.1805 — Release final worker wait markers when ownership ends

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Release final worker wait markers when ownership ends. Preserve normal operation. No performance changes or bake.

## Acceptance

- Keep admission separate from joining. Release terminal markers and preserve outstanding owner obligations.
- Exercise the failure and the successful path without a live game.

## Validation

tests/job_queue_smoke.gd and quit_pool_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/room.md for the ownership trace and proof.
