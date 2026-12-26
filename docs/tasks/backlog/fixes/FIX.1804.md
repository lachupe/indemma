---
id: "FIX.1804"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "AGY Stage C"
verification: {"test": "watchdog_smoke"}
worker_size: "medium"
topic_plan: "self"
fast_check: "watchdog_smoke"
deep_check: "watchdog_child.gd"
review: {"reviewer": "Codex second_runtime_c", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "6549aaec62ae", "verdict": "land", "check": ["watchdog_smoke"], "source": "storage/agy-stage-c/second-runtime.md after review-runtime.md. Reviewed in the combined Stage C branch.", "topic": {}, "recorded_by": "01a2af9d-7834-72a1-b37a-bdfb61c122b3"}
implementers: ["01a2af9d-7834-72a1-b37a-bdfb61c122b3", "AGY Stage C"]
stage: "handed-over"
branch: "fix/agy-stage-c@6549aaec62ae65a3dfb9f21a2391e60fa9bf6557"
worktree: "mume3d-agy-stage-c"
stage_note: "Both reviews passed. Landing gate at 6549aaec62 passed uncached, 28 Godot checks and 31 Python modules. Coordinator to bake 8g and 8t and verify on main. Evidence in storage/agy-stage-c/INDEX.md."
assignment: {"session": "01a2af9d-7834-72a1-b37a-bdfb61c122b3", "name": "AGY Stage C", "machine": "archalpha", "worktree": "mume3d-agy-stage-c", "branch": "fix/agy-stage-c@6549aaec62ae65a3dfb9f21a2391e60fa9bf6557", "started": "2026-12-26T09:17:35Z"}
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

## Independent review 2026-12-26 · 0c0c8ebdcd22 · Codex second_runtime_c

- reviewer: Codex second_runtime_c
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 0c0c8ebdcd22
- verdict: land
- check: watchdog_smoke
- source: storage/agy-stage-c/second-runtime.md after review-runtime.md. Reviewed in the combined Stage C branch.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Independent review 2026-12-26 · 625ed82978d4 · Codex second_runtime_c

- reviewer: Codex second_runtime_c
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 625ed82978d4
- verdict: land
- check: watchdog_smoke
- source: storage/agy-stage-c/second-runtime.md after review-runtime.md. Reviewed in the combined Stage C branch.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3

## Independent review 2026-12-26 · 6549aaec62ae · Codex second_runtime_c

- reviewer: Codex second_runtime_c
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 6549aaec62ae
- verdict: land
- check: watchdog_smoke
- source: storage/agy-stage-c/second-runtime.md after review-runtime.md. Reviewed in the combined Stage C branch.
- recorded_by: 01a2af9d-7834-72a1-b37a-bdfb61c122b3
