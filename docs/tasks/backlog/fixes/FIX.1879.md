---
id: "FIX.1879"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "ansi_strip_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "ansi_strip_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1879 — Parse complete ANSI color parameters and split terminal escapes

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Parse complete ANSI color parameters and split terminal escapes. Preserve normal operation. No performance changes or bake.

## Acceptance

- Extended color operands do not become unrelated SGR codes. Streaming and complete lines agree and legitimate bracket text survives.
- Exercise the failure and the successful path without a live game.

## Validation

tests/ansi_strip_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
