---
id: "FIX.1808"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "fill_facts_wait_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "fill_facts_wait_smoke"
deep_check: "tile_store_smoke"
---

# FIX.1808 — Isolate in-flight room work from live overlay edits

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Isolate in-flight room work from live overlay edits. Preserve normal operation. No performance changes or bake.

## Acceptance

- Use a stable view during facts and faces work and honor later updates when work restarts.
- Exercise the failure and the successful path without a live game.

## Validation

tests/fill_facts_wait_smoke.gd and tile_store_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/room.md for the ownership trace and proof.
