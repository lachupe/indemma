---
id: "FIX.1870"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_auto_gate_contract.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_auto_gate_contract.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1870 — Test behavior behind positive source checks

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Test behavior behind positive source checks. Preserve normal operation. No performance changes or bake.

## Acceptance

- Exercise representative gate outcomes and geometry rules independently of implementation spelling while retaining negative guards.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_auto_gate_contract.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/ops.md for the trace and proof.
