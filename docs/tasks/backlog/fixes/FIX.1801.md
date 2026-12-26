---
id: "FIX.1801"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_godot_slot.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_godot_slot.py"
deep_check: "dummy process interruption fixtures"
---

# FIX.1801 — Reap interrupted Godot commands and settle package slot records

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Reap interrupted Godot commands and settle package slot records. Preserve normal operation. No performance changes or bake.

## Acceptance

- Terminate and reap owned children on wrapper interruption and finish tracking in both package and regular paths.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_godot_slot.py and dummy process interruption fixtures.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/slot.md for the ownership trace and proof.
