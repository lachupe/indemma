---
id: "FIX.1823"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "launcher_http_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "launcher_http_smoke"
deep_check: "Check resumable chunks and whole-response fallback"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:30:38Z"}
---

# FIX.1823 — Validate launcher response ranges and redirect addresses before continuing a download

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Validate launcher response ranges and redirect addresses before continuing a download. Preserve normal operation. No performance changes or bake.

## Acceptance

- Reject unsolicited or mismatched partial replies before writing bytes and handle mixed-case redirects and valid endpoints without accepting invalid ports.
- Exercise the failure and the successful path without a live game.

## Validation

tests/launcher_http_smoke.gd and Check resumable chunks and whole-response fallback.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
