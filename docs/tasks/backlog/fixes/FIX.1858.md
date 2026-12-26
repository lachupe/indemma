---
id: "FIX.1858"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_shader_derivatives.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_shader_derivatives.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1858 — Keep screen derivatives defined across dithered fragments

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Keep screen derivatives defined across dithered fragments. Preserve normal operation. No performance changes or bake.

## Acceptance

- Evaluate derivative-dependent samples on coherent paths before discard across all five affected shaders without changing coverage.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_shader_derivatives.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
