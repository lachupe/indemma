---
id: "FIX.1809"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "animation_loop_ownership_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "animation_loop_ownership_smoke"
deep_check: "figure_pool_smoke"
---

# FIX.1809 — Isolate conflicting animation loop modes between figures

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Isolate conflicting animation loop modes between figures. Preserve normal operation. No performance changes or bake.

## Acceptance

- Changing a clip for one player must not affect another or duplicate unrelated clips.
- Exercise the failure and the successful path without a live game.

## Validation

tests/animation_loop_ownership_smoke.gd and figure_pool_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/media.md for the ownership trace and proof.
