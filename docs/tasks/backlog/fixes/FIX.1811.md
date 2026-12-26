---
id: "FIX.1811"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "audio_loop_ownership_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "audio_loop_ownership_smoke"
deep_check: "point_sounds_smoke and bed_player_smoke"
---

# FIX.1811 — Keep conflicting playback modes local to each audio voice

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Keep conflicting playback modes local to each audio voice. Preserve normal operation. No performance changes or bake.

## Acceptance

- A loop and a single-play voice receiving the same cached recording must preserve their own playback settings without changing the source.
- Exercise the failure and the successful path without a live game.

## Validation

tests/audio_loop_ownership_smoke.gd and point_sounds_smoke and bed_player_smoke.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/media.md for the ownership trace and proof.
