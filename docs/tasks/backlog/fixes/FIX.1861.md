---
id: "FIX.1861"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "gpu_readback_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "gpu_readback_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1861 — Synchronize mesh readback metadata and failed disk staging

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Synchronize mesh readback metadata and failed disk staging. Preserve normal operation. No performance changes or bake.

## Acceptance

- Readers cannot see partly published metadata or lose retained arrays after failed writes.
- Exercise the failure and the successful path without a live game.

## Validation

tests/gpu_readback_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
