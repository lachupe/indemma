---
id: "FIX.1799"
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
deep_check: "isolated dummy slot checks"
---

# FIX.1799 — Keep nested Godot slot requests within verified ownership

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Keep nested Godot slot requests within verified ownership. Preserve normal operation. No performance changes or bake.

## Acceptance

- Release newly acquired slots on refused attempts, honor genuine nesting and prevent stale environment from bypassing unrelated locks.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_godot_slot.py and isolated dummy slot checks.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/slot.md for the ownership trace and proof.
