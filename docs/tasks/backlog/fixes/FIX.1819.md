---
id: "FIX.1819"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "weapons_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "weapons_smoke"
deep_check: "Exercise KitLoad replacements and pooled figures"
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "in-progress"
branch: "fix/agy-e-batch"
worktree: "mume3d-agy-e-batch"
stage_note: "Verified failure paths, isolated regression work"
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch", "started": "2026-12-26T09:29:41Z"}
---

# FIX.1819 — Apply the current body effects to late weapon models

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Apply the current body effects to late weapon models. Preserve normal operation. No performance changes or bake.

## Acceptance

- A weapon loaded after its stand-in receives current body effects and shadow exclusions and resets when solid. Handle discarded mounts.
- Exercise the failure and the successful path without a live game.

## Validation

tests/weapons_smoke.gd and Exercise KitLoad replacements and pooled figures.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/runtime.md for the trace and proof.
