---
id: "FIX.1807"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "body_action_lifetime_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "body_action_lifetime_smoke"
deep_check: "figure_pool_smoke"
---

# FIX.1807 — Tie action timers to the lifetime of their figure

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Tie action timers to the lifetime of their figure. Preserve normal operation. No performance changes or bake.

## Acceptance

- Detached figures must not request a null tree and retired figures must not be accessed on timeout. Keep live completion and cancellation tokens.
- Exercise the failure and the successful path without a live game.

## Validation

tests/body_action_lifetime_smoke.gd and figure_pool_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/body.md for the ownership trace and proof.
