---
id: "FIX.1800"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "io_queue_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "io_queue_smoke"
deep_check: "saved_store_smoke"
---

# FIX.1800 — Settle submissions racing IoQueue shutdown

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Settle submissions racing IoQueue shutdown. Preserve normal operation. No performance changes or bake.

## Acceptance

- Never strand a late logging job after writer exit. Preserve ordered writes and normal close.
- Exercise the failure and the successful path without a live game.

## Validation

tests/io_queue_smoke.gd and saved_store_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/io.md for the ownership trace and proof.
