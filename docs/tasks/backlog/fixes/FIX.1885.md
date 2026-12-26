---
id: "FIX.1885"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "services/requests-worker/test/worker.test.js"}
worker_size: "medium"
topic_plan: "self"
fast_check: "services/requests-worker/test/worker.test.js"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1885 — Use fixed-length comparison for administrator credentials

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Use fixed-length comparison for administrator credentials. Preserve normal operation. No performance changes or bake.

## Acceptance

- All nonmatching credentials are refused and equal tokens work. Compare fixed-size values without branching on secret length.
- Exercise the failure and the successful path without a live game.

## Validation

tests/services/requests-worker/test/worker.test.js.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
