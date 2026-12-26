---
id: "FIX.1806"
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
deep_check: "frame_land_made_up_smoke"
---

# FIX.1806 — Protect worker-visible world caches and build counters

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Protect worker-visible world caches and build counters. Preserve normal operation. No performance changes or bake.

## Acceptance

- Prevent overlapping cache mutations and preserve main-thread probe counts under worker activity.
- Exercise the failure and the successful path without a live game.

## Validation

tests/fill_facts_wait_smoke.gd and frame_land_made_up_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/room.md for the ownership trace and proof.
