---
id: "PERF.222"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
worker_size: "small"
verification: {"measurement": "laptop tiles elapsed_ms lower than 252 s at the same settings, with fill_facts_wait_smoke green"}
topic_plan: "self"
fast_check: "fill_facts_wait_smoke"
deep_check: "laptop cold and warm start, startup.jsonl tiles row"
implementers: ["713a2c1a-fa7f-4d03-a90e-99cd2f4cff27", "Performance", "Performance worker A", "Tile preparation after Loading (PERF.131)", "ed1e9ec8-f2bc-44b0-bf56-9871be2bb1d8"]
landed: "a61ecb9f8dbd 2026-12-27"
landed_work: "67915b5f884f"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# PERF.222 — Loading: the walls' facts are made beside the fill's other stages, not after them
## Goal and scope

Request: the user, 2026-12-25 (Performance session): "Why filling room tiles takes so long during loading? How may this be improved?"
Outcome: the walls' facts batches run while the fill makes looks, pieces and props, once the rooms around the player are made, so their span overlaps the rest of the `tiles` stage and takes nothing from what the player sees first. Excluded: batch size, worker count, frame budget, what is drawn, how a fact is made (baked facts are BAKE.207).
Depends on: none
Constraints: ADR 0469 (everything ready before Play); ADR 0464 (who owns the wall facts); FIX.1609 (a step never waits for the workers).

Fact and owner: `room_shell.facts`, unchanged (ShellFacts); only when it is made.

## Acceptance

- No batch of facts starts while the rooms around the player are still being made; after that a batch is out while pieces, looks and props are still to make.
- The `rooms` stage is not longer than on the base.
- Every drawn room's facts are made at Loading and equal the ones made on demand, also after a new knowledge setting in the middle of the fill.
- No step waits for the workers.
- Measured on the laptop: `tiles` elapsed_ms from startup.jsonl, base against branch, two starts each (251.6 / 261.9 s at 7f443584cd). `facts_ms` now spans overlapped work and proves nothing.

## Validation

Fast: `fill_facts_wait_smoke`, `room_tiles_smoke`. Deeper: the laptop's cold and warm start; `elapsed_ms` is the proof, with `main_usec_by_stage`, `slices`, `kit_waits`, frames over 100 ms and settled time read beside it.

## Decisions and evidence

- Before: `close_some` was the last stage of `RoomFill.step`, reached only after looks, pieces and props. One step a frame; frames 140 to 200 ms on the laptop, the fill's own main-thread work 84 to 87 s of 252 to 262 s.
- The gain is not proved. Laptop, four warm runs off screen (`storage/topics/performance-check-1226/measure-1248/RESULTS.md`), first version (b142aea813): tiles 298.5 / 309.1 s base, 282.0 / 251.9 s new, but the rooms stage 31.7 / 33.8 s base, 87.1 / 61.0 s new. Not to land as it was.
- Cause: the facts workers ran on every thread while the rooms around the player were built; the same floor work took 6.0 / 2.8 s against 0.8 / 0.7 s and frames were longer. The keep order in the slice is not the cause (14-16 s of collecting in the whole run). Worker contention and the earlier memory use are not separated by the logs.
- Fix (935f6afe41): no batch while the window is not drawn whole; the early collect after floors and shells; the facts a low priority worker group. Expected, not measured: rooms stage as the base, tiles about 230-270 s.
- Review: `storage/topics/performance-check-1226/review-222.md`, nothing that must be fixed; older unlocked catalogue metadata and `renew_house_ground` noted there.
- Notes: `storage/topics/performance-check-1226/tiles-worker.md`.

## Handoff / resume

Updated: 2026-12-26
Commit: claude/perf-tiles-after-loading-1226-99274a @ 935f6afe41
Implemented: facts wait for the rooms around the player, then run beside looks, pieces and props on low priority workers; re-queue on a new setting
Validation: on the test machine at 935f6afe41, fill_facts_wait_smoke (422 checks) and room_tiles_smoke (585 checks) ok; with room_fill.gd of b142aea813 (plus the bare `rooms_waiting` variable) the new case fails (2 checks). Logs: <storage>/perf/perf222/. No gate, no bake, no laptop run of this version
Next action: the Performance session repeats the four laptop runs
Blockers / unverified: the gain; the rooms stage time; thread safety beyond reading

## Note 2026-12-27

Laptop, warm, two starts each (<storage>/topics/performance-check-1226/measure-0315): tiles 296.8 / 292.4 s to 225.2 / 235.5 s, all settled 349 / 333 s to 293 / 292 s, rooms stage 43.3 / 42.5 s to 44.7 / 38.1 s. Time to Play 42.6 / 33.6 against 55.2 / 46.7 s comes from the boot stage, before changed code runs (reviewer agrees). Second review review-222b.md: LAND; changelog line corrected, same code now on perf/222-tiles-1227 @ 5c9ec5ae7bf2dd5af1dff734b1b25f32ca730281. Open from the review: cold start and machines with 6 threads or fewer not measured (low priority work gets one worker there); no test covers the line in map_window.gd that sets rooms_waiting.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
