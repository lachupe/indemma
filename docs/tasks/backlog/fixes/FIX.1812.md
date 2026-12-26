---
id: "FIX.1812"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "barrier_preload_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "barrier_preload_smoke"
deep_check: "isolated preload cancellation and existing mesh parity checks"
---

# FIX.1812 — Synchronize barrier preload cancellation and discard late results

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Synchronize barrier preload cancellation and discard late results. Preserve normal operation. No performance changes or bake.

## Acceptance

- Drain must retire work safely without accepting late reads or publishing obsolete results. Preserve the rendering synchronization required during join.
- Exercise the failure and the successful path without a live game.

## Validation

tests/barrier_preload_smoke.gd and isolated preload cancellation and existing mesh parity checks.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/barrier.md for the ownership trace and proof.
