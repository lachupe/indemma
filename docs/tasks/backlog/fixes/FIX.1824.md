---
id: "FIX.1824"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_room_tile_shards.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_room_tile_shards.py"
deep_check: "Local fake process tests and room tile contracts"
---

# FIX.1824 — Reap room tile shards on every producer exit

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Reap room tile shards on every producer exit. Preserve normal operation. No performance changes or bake.

## Acceptance

- Failed launches, interrupted polling and exceptions stop and join previously started commands before handover ends. Keep the primary failure and resumable checkpoints.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_room_tile_shards.py and Local fake process tests and room tile contracts.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.
