---
id: "FIX.1798"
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

# FIX.1798 — Join RoomFill reads and shell work on teardown and resume safely

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Join RoomFill reads and shell work on teardown and resume safely. Preserve normal operation. No performance changes or bake.

## Acceptance

- Drain outstanding tasks on lifecycle changes, preserve resumed and inline output once and leave discovery nonblocking.
- Exercise the failure and the successful path without a live game.

## Validation

tests/fill_facts_wait_smoke.gd and tile_store_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/room.md for the ownership trace and proof.
