---
id: "FIX.1839"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "native_bands_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "native_bands_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1839 — Reject incomplete native body palettes before geometry generation

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Reject incomplete native body palettes before geometry generation. Preserve normal operation. No performance changes or bake.

## Acceptance

- Malformed palettes return safely without output mutations, including empty and undersized arrays. Valid geometry is unchanged.
- Exercise the failure and the successful path without a live game.

## Validation

tests/native_bands_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
