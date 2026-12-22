---
id: "PERF.88"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "97e3f33c669c 2026-12-10"
closed: "2026-12-10"
---

# PERF.88 — Rooms build on a readiness ladder: shell, cover, props, full; one queue, an adaptive frame slice, built detached, no forced room a frame
## Goal and scope

The user, 2026-12-10 (ADR 0313): "I'd like to go for this proposal of yours. This solves my issue with the network being pulled and transcript lagging behind, possibly. This make sure we have a heartbeat and none of the graphics slowness completely freezes the UI, log & transcript and input/output."
Earlier: "So, yes, building should be split in tine slits and if frames are slow, this will spread it out into frames." and
"we should have different \"readiness\" shapes probably. We already have actuallly with the far ring and closer rings."

A room near the body is built in rungs, each a job in one queue, and each job's main-thread part is small:
2a shell (ground, sides, walls, doors, exit marks, collision), 2b cover (own trees, rocks, undergrowth as MultiMesh
buffers), 2c props (PERF.89), 2d full (dial extras, feature dressing, labels; counts from the per-preset detail curve,
perf/detail-curve, never set here). Priority is rung first, then the walk's distance. The body's room is at 2a before
arrival. Every streaming owner takes from one adaptive slice, `FrameBudget.stream_slice() = clamp(target_held −
base_held_ema, FLOOR, CAP)`, so slow frames spread the work out. A view is built detached and attached once.
Nothing is forced ("one room a frame always" goes).

Owned paths: src/runtime/world/room_ladder.gd (new), src/runtime/core/frame_budget.gd, src/runtime/world/map_window.gd,
room_plans.gd, resting_pool.gd, reach_preload.gd, stand_in_renew.gd, src/runtime/rooms/map_room_view.gd,
terrain_dressing.gd, src/runtime/render/kit_load.gd (its swap asks the slice).

Fact and owner: new: `room.readiness` ("how finished a room near the body is drawn: shell, cover, props, full; by distance,
the walk and the frame time"), owner `src/runtime/world/room_ladder.gd:rung_of`; readers map_window, reach_preload,
resting_pool, map_horizon:sync_rooms. The `room.level` row is amended: level 2 begins at 2a. New: `frame.stream_slice`,
owner `src/runtime/core/frame_budget.gd:stream_slice`. Forbid rows: `CAP_USEC`, `*_SLICE_USEC`, `WAKE_PER_FRAME`,
`REST_ROOMS`, `forced_due` outside the ladder and the budget; `build_map_room(` called only from room_ladder.gd.

## Acceptance

- One queue of (room, rung) jobs; no other per-frame room loop or count cap remains (the deletions list in the design).
- The body's room is at 2a when the body arrives on a walk within reach (tour field `shell_on_arrival` near 1).
- At every frame of a scripted walk, every room in the window is at level 1 or ≥2a, never both, never neither.
- The stream slice shrinks as frames slow down and is one sum over every streaming owner.
- Tour (gpu, laptop preset, warm): held_median and held_over33 down against the last landing.log line. A rung piece over
  4 ms warns by room and rung, and never fails.

## Validation

tests/room_ladder_smoke.gd (order, demotion, cancel), frame_budget_smoke extended, far_ring_smoke extended (per frame),
forbid rows at 0; tools/quick_gate.sh; perf_tour before/after, plus one tour with INDEMMA_FRAME_DETAIL=1 first.

## Decisions and evidence

- ADR 0313 (the user's choice of the ladder, 2026-12-10). Design: storage `perf/room-build-1210/DESIGN.md` (study `STUDY.md` beside it).
- Deletions: `CAP_USEC` fixed modes, `_room_cost_high`/`_step_cost_high` and `GRADE_*`, `forced_due()`,
  `REST_ROOMS(_IN_STEPS)`, `WAKE_PER_FRAME`, `RETIRE_PER_FRAME`, `StandInRenew.SLICE_USEC`, `SURROUND_SLICE_USEC`,
  `REACH_SLICE_USEC`, `SKIRT_SLICE_USEC`, `KitLoad.SWAP_USEC`, the `plans = null` main-thread plan path in `make_room`,
  and `build_all_pending`'s second build path.
- Takes over the room-building half of PERF.14. Session 2 of 3 (after PERF.90, before PERF.89); 14-16 Opus hours.

## Accepted

The user, 2026-12-10, after a laptop play test of main 8b9d7b63ce (verbatim): "one thing we managed for sure - the fps and snappiness feeling is way, way better." and "Well, i guess you can mark quite some tickets as finishjed". Closed on that word; the slow arrival detail at start is PERF.95, walking outrunning the building is PERF.36.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: branch perf/88-room-ladder
Implemented: RoomLadder (rung_of owns room.readiness; window work first in the frame, background preloads last in
RoomLadder.Tail); rooms built in pieces (MapRoomView.begin_build + build_next_piece; RoomPlans collects per view);
shell (2a, with the plans' floor and cover laid) then props (2c, three pieces); the body's room leads the queue, its
plans urgent on the workers, never built in the step frame; adaptive slice with a 4 ms floor; deletions (fixed caps,
forced room, counts, plans_enabled, the main-thread plan path, LATE_PER_FRAME as a count).
Validation: tools/quick_gate.sh passed (storage tmp/indemma-gate-542804); room_ladder_smoke, far_ring_smoke (per frame, scripted walk), frame_budget_smoke, reach_preload_smoke,
plans_late_smoke; tour laptop gpu warm: arrive_s 8.8 vs main 9.6, walk_fps 28.9 vs 12.3, held_median 22.1 vs 58.1.
Next action: none for PERF.88's shell/props rungs. Left to PERF.89: 2b laid apart from 2a (BandSite lay order shares
`shifted` with borders and skirt), 2d split, detached build (views are still add_child'ed at make, hidden until they
wake), demotion (drop 2d then 2c), props placement on workers.
Blockers / unverified: the step frame itself (owner "step", ~70 ms a refresh) is untouched; settle_s and step_worst
are a little worse than main (slower fill at the slice's floor, by design: ADR 0313's "spread out into frames").
