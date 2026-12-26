---
id: "FIX.1817"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "test_requests_worker.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_requests_worker.py"
deep_check: "Run local Worker and finds pull tests"
---

# FIX.1817 — Bound streamed request and picture bodies and enforce numeric limits

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Bound streamed request and picture bodies and enforce numeric limits. Preserve normal operation. No performance changes or bake.

## Acceptance

- The requests worker stops oversized chunked input before materialization, respects zero caps and never exports unbounded rows.
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_requests_worker.py and Run local Worker and finds pull tests.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/comms.md for the trace and proof.
