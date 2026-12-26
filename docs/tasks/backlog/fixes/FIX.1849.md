---
id: "FIX.1849"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "session_lifecycle_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "session_lifecycle_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1849 — Dispatch lifecycle stages in their defined order on a fresh link

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Dispatch lifecycle stages in their defined order on a fresh link. Preserve normal operation. No performance changes or bake.

## Acceptance

- Reverse registration works for link and session events and preserves the router positions of unrelated listeners. Role is current for every state reader.
- Exercise the failure and the successful path without a live game.

## Validation

tests/session_lifecycle_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
