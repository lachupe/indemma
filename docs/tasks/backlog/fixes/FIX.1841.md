---
id: "FIX.1841"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage E"
verification: {"test": "test_piece_store.py"}
worker_size: "medium"
topic_plan: "self"
fast_check: "test_piece_store.py"
deep_check: "Exercise failure and recovery in local fixtures and run the combined landing gate"
review: {"reviewer": "Codex second_e and refresh_high", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "29505615b4e4", "verdict": "land", "check": ["test_piece_store.py"], "source": "Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage E"]
stage: "handed-over"
branch: "fix/agy-e-batch@29505615b4e4f6823b105c085600876db40c3088"
worktree: "mume3d-agy-e-batch"
stage_note: "Both reviews LAND. 78 Python modules passed plus local Worker suites. 58/59 Godot, shared town geometry failures verified on 1806083aea with exact matching checks. Coordinator bake and main verification pending. Includes Stage C at 6040b17f5a. Service migration and deployment separate."
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage E", "machine": "archalpha", "worktree": "mume3d-agy-e-batch", "branch": "fix/agy-e-batch@29505615b4e4f6823b105c085600876db40c3088", "started": "2026-12-26T11:22:15Z"}
---

# FIX.1841 — Accept only round-trippable piece store JSON

## Goal and scope

User, 2026-12-26

> Go ahead with the next stage, skipping performance. Verify the findings, open tickets for the confirmed ones, fix them at the root cause and add regression tests. Use workers and pick the models yourself.

Accept only round-trippable piece store JSON. Preserve normal operation. No performance changes or bake.

## Acceptance

- Handle nested tuple set members without corrupting existing JSON or set data. (Refusing nonfinite values moved to FIX.2021 on 2026-12-27.)
- Exercise the failure and the successful path without a live game.

## Validation

tests/test_piece_store.py and Exercise failure and recovery in local fixtures and run the combined landing gate.

## Decisions and evidence

AGY remaining audit checked against 1806083aea. See storage/agy-stage-e/world.md for the trace and proof.

## Independent review 2026-12-26 · 29505615b4e4 · Codex second_e and refresh_high

- reviewer: Codex second_e and refresh_high
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 29505615b4e4
- verdict: land
- check: test_piece_store.py
- source: Stage E review and subsequent corrections in <storage>/agy-stage-e/second-e.md following <storage>/agy-stage-e/review-e.md. See ticket-specific regression checks and the combined landing gate.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Note 2026-12-27

2026-12-27: the merge of fix/agy-e-batch (513ec0d150) keeps only the nested set and tuple half. 'Reject nonfinite values' was dropped from the branch, because the landed store holds Infinity and the next bake would stop; that half of the acceptance moved to FIX.2021. The review at 29505615b4 judged the state before that.
