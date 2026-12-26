---
id: "FIX.1804"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "watchdog_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "watchdog_smoke"
deep_check: "watchdog_child.gd"
---

# FIX.1804 — Keep hang reporting independent of a blocked I/O writer

## Goal and scope

User, 2026-12-26

> Go ahead with Stage C. Verify the findings, open tickets for the confirmed ones, fix them and add regression tests. Use workers and pick the models yourself. Leave performance to the performance session.

Keep hang reporting independent of a blocked I/O writer. Preserve normal operation. No performance changes or bake.

## Acceptance

- Keep the watchdog able to report a stall and finish even if the writer cannot settle.
- Exercise the failure and the successful path without a live game.

## Validation

tests/watchdog_smoke.gd and watchdog_child.gd.

## Decisions and evidence

AGY concurrency review checked against f1f09e6ed2. See storage/agy-stage-c/io.md for the ownership trace and proof.
