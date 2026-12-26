---
id: "FIX.1810"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "saddle_release_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "saddle_release_smoke"
deep_check: "figure_pool_smoke"
---

# FIX.1810 — Release interrupted saddle modifiers on rapid remount

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Release interrupted saddle modifiers on rapid remount. Preserve normal operation. No performance changes or bake.

## Acceptance

- A dismount fade interrupted by another hold must not leave the previous skeleton modifier alive.
- Exercise the failure and the successful path without a live game.

## Validation

tests/saddle_release_smoke.gd and figure_pool_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/body.md for the ownership trace and proof.
