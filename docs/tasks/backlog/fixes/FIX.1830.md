---
id: "FIX.1830"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Performance"
worker_size: "medium"
topic_plan: "self"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
verification: {"test": "io_queue_smoke"}
fast_check: "io_queue_smoke"
review: {"reviewer": "Codex second_e and refresh_high", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "29505615b4e4", "verdict": "land", "check": ["io_queue_smoke"], "source": "Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "927ad807-151c-5fc8-8bcf-b5815dc2ebac", "AGY Stage E", "Performance", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
stage: "handed-over"
branch: "fix/shader-release-1227@51c1ee8a8b"
worktree: "mume3d"
stage_note: "PLEASE LAND sent 2026-12-27 05:10; landing gate 9 of 9, laptop proof passed; lands together with PERF.225, 226, 254, FIX.1830"
assignment: {"session": "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8", "name": "Performance", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/shader-release-1227@51c1ee8a8b", "started": "2026-12-27T04:10:32Z"}
---

# FIX.1830 — Repair only verified oversized pipeline caches

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Repair only verified oversized pipeline caches. Preserve normal operation. No performance changes or bake.

## Acceptance

- Validate the header and bounds on the handle used for repair. Corrupt or unrelated files stay byte-identical.
- Exercise the failure and the successful path without a live game.

## Validation

Run tests/io_queue_smoke.gd and the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.

## Independent review 2026-12-26 · 29505615b4e4 · Codex second_e and refresh_high

- reviewer: Codex second_e and refresh_high
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 29505615b4e4
- verdict: land
- check: io_queue_smoke
- source: Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Note 2026-12-27

Landed on main in c7a5ea6b09 (2026-12-27 07:12) with fix/shader-release-1227 @ 574ffc95aa. The commits carry no trailer for this ticket, so the stage still reads handed-over.
