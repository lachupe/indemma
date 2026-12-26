---
id: "FIX.1865"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "music_player_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "music_player_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1865 — Scope playback resume positions to compatible recordings

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Scope playback resume positions to compatible recordings. Preserve normal operation. No performance changes or bake.

## Acceptance

- Reloading a different recording under a reused key cannot seek to the previous file position.
- Exercise the failure and the successful path without a live game.

## Validation

tests/music_player_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
