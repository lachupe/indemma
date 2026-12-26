---
id: "FIX.1831"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_planes_state.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_planes_state.py"
deep_check: "Test worker failures with synthetic windows without running a bake"
---

# FIX.1831 — Surface background plane window worker failures

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Surface background plane window worker failures. Preserve normal operation. No performance changes or bake.

## Acceptance

- Preserve the original exception and worker context on unexpected exit and prevent a silent or stuck bake.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_planes_state.py and Test worker failures with synthetic windows without running a bake.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
