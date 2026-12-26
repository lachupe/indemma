---
id: "FIX.1881"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "protocol_decoder_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "protocol_decoder_smoke"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
---

# FIX.1881 — Enforce the protocol size bound in bytes and validate known message shapes

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Enforce the protocol size bound in bytes and validate known message shapes. Preserve normal operation. No performance changes or bake.

## Acceptance

- Limit every incoming payload by encoded byte count. Preserve documented empty and nullable messages while rejecting invalid shapes.
- Exercise the failure and the successful path without a live game.

## Validation

tests/protocol_decoder_smoke.gd and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
