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
- Measured on the laptop: `tiles` elapsed_ms from startup.jsonl, base against branch, two starts each (251.6 / 261.9 s at 7f443584cd). `facts_ms` now spans overlapped work and proves nothing.

## Validation

Fast: `fill_facts_wait_smoke`, `room_tiles_smoke`. Deeper: the laptop's cold and warm start; `elapsed_ms` is the proof, with `main_usec_by_stage`, `slices`, `kit_waits`, frames over 100 ms and settled time read beside it.

## Decisions and evidence

- Before: `close_some` was the last stage of `RoomFill.step`, reached only after looks, pieces and props. One step a frame; frames 140 to 200 ms on the laptop, the fill's own main-thread work 84 to 87 s of 252 to 262 s.
- Expected gain (inferred): about 53-56 s of `tiles` if frames cost what they did before the facts tail; only about 11 s on a warm start if the facts workers are what slowed the main thread in that tail.
- Review: `storage/topics/performance-check-1226/review-222.md`, nothing that must be fixed; older unlocked catalogue metadata and `renew_house_ground` noted there.
- Notes: `storage/topics/performance-check-1226/tiles-worker.md`.

## Handoff / resume

Updated: 2026-12-26
Commit: claude/perf-tiles-after-loading-1226-99274a @ b142aea813
Implemented: facts batches start and are collected at the start of every MAKING slice; re-queue on a new setting
Validation: on the test machine at b142aea813, fill_facts_wait_smoke (373 checks) and room_tiles_smoke (585 checks) ok; with room_fill.gd of b39b2e307a the two new cases fail (4 checks), the older cases pass. Logs: <storage>/perf/perf222/. No gate, no bake
Next action: laptop measurement, arranged by the Performance session
Blockers / unverified: the gain; thread safety beyond reading
