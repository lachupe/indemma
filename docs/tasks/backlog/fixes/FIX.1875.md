---
id: "FIX.1875"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "action_bar_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "action_bar_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1875 — Check invalid action slot refusal and unchanged bindings

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Check invalid action slot refusal and unchanged bindings. Preserve normal operation. No performance changes or bake.

## Acceptance

- Slot 25 produces the expected refusal and leaves existing slots unchanged.
- Exercise the failure and the successful path without a live game.

## Validation

tests/action_bar_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.
