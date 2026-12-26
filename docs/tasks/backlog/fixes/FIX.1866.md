---
id: "FIX.1866"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_quick_gate_cache.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_quick_gate_cache.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1866 — Account for room budget and water mode in Godot result reuse

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Account for room budget and water mode in Godot result reuse. Preserve normal operation. No performance changes or bake.

## Acceptance

- Override changes cannot reuse another configuration's passes under coarse or traced keys.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_quick_gate_cache.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.
