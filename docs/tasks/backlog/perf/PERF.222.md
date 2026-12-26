---
id: "PERF.222"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Tile preparation after Loading (PERF.131)"
worker_size: "small"
verification: {"measurement": "laptop tiles elapsed_ms lower than 252 s at the same settings, with fill_facts_wait_smoke green"}
topic_plan: "self"
fast_check: "fill_facts_wait_smoke"
deep_check: "laptop cold and warm start, startup.jsonl tiles row"
implementers: ["713a2c1a-fa7f-4d03-a90e-99cd2f4cff27", "Performance worker A", "Tile preparation after Loading (PERF.131)"]
stage: "handed-over"
branch: "claude/perf-tiles-after-loading-1226-99274a@b142aea813"
worktree: "perf-tiles-after-loading-1226-99274a"
stage_note: "for Performance review; no Godot run, gain unmeasured"
assignment: {"session": "713a2c1a-fa7f-4d03-a90e-99cd2f4cff27", "name": "Tile preparation after Loading (PERF.131)", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-tiles-after-loading-1226-99274a", "branch": "claude/perf-tiles-after-loading-1226-99274a@b142aea813", "started": "2026-12-26T11:18:51Z"}
---

# PERF.222 — Loading: the walls' facts are made beside the fill's other stages, not after them
## Goal and scope

Request: the user, 2026-12-25 (Performance session): "Why filling room tiles takes so long during loading? How may this be improved?"
Outcome: the walls' facts batches run while the fill makes floors, looks, pieces and props, so their span overlaps the rest of the `tiles` stage. Excluded: batch size, worker count, frame budget, what is drawn, how a fact is made (baked facts are BAKE.207).
Depends on: none
Constraints: ADR 0469 (everything ready before Play); ADR 0464 (who owns the wall facts); FIX.1609 (a step never waits for the workers).

Fact and owner: `room_shell.facts`, unchanged (ShellFacts); only when it is made.

## Acceptance

- A batch of facts is out from the first slice of MAKING, while pieces, looks and props are still to make.
- Every drawn room's facts are made at Loading and equal the ones made on demand, also after a new knowledge setting in the middle of the fill.
- No step waits for the workers.
- Measured on the laptop: `tiles` elapsed_ms and facts_ms from startup.jsonl, against 251.6 / 261.9 s and 88 / 89 s at 7f443584cd.

## Validation

Fast: `fill_facts_wait_smoke`. Deeper: the laptop's cold and warm start, then `facts_ms`, `elapsed_ms`, `slices`, `kit_waits`, `main_usec_by_stage`.

## Decisions and evidence

- Before: `close_some` was the last stage of `RoomFill.step`, reached only after looks, pieces and props. One step a frame; frames 140 to 200 ms on the laptop, the fill's own main-thread work 84 to 87 s of 252 to 262 s.
- Notes: `storage/topics/performance-check-1226/tiles-worker.md`.

## Handoff / resume

Updated: 2026-12-26
Commit: see branch
Implemented: in progress
Validation: none
Next action: Performance session reviews, then runs the smoke
Blockers / unverified: no Godot run yet
