---
id: "FIX.577"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.577 — One room's build, dressing and sides take 35-500 ms on the main thread in one frame
Area: rooms (`src/runtime/world/side_draw.gd`, `src/runtime/rooms/map_terrain.gd` room.dressing, `map_room_view.gd`, `room_sides.gd`)
Depends on: none (pairs with FIX.576)

## Goal and scope

One room's build is one piece of main-thread work: frames topped by room.build average 530 ms, room.dressing 187 ms,
room.sides 227 ms, side_draw up to 1,009 ms (the user's run and the off-screen walk). In the walk the main thread ran
77 s of 127 s of long frames; owners side_draw 12.7 s, room.dressing 10.7, room.build 7.5, explorer 6.3. Part of it
blocks inside the work: on the GPU fence (room.build, room.sides, spaces), on worker locks (room.dressing, land) and on
the disk (room.build, fill.warm).

Split a room's making so no frame carries more than its budget: profile below the owners, then spread the pieces over
frames or move them to workers.

## Acceptance

- Laptop walk (long_frames_probe bree,fornost): no frame's room owner over 30 ms; frame p90 <= 100 ms (now 173).

## Validation

long_frames_probe off screen on the laptop with INDEMMA_FRAME_DETAIL=1; summarize_frames.py.

## Decisions and evidence

Evidence: sibling `storage/perf/laptop-7fps-2026-11-20.md` (raw runs in `storage/perf/laptop-7fps-2026-11-20/`), "Q3". Advised by Fable, 2026-11-20: sub-owner profile of side_draw and room.dressing first. The
fence waits inside the work are not yet explained (FIX.579).

## Handoff / resume

Updated: 2026-11-20 CET
Commit: none (filed from the laptop 7 fps investigation, branch perf/laptop-7fps)
Implemented: nothing
Validation: none yet
Next action: sub-owner timing of side_draw, room.dressing and room.build in one laptop walk
Blockers / unverified: why the work waits on the GPU fence (FIX.579)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: PERF.95 0f5c50f5a5 slow arrival detail; PERF.14/15 dressing; laptop walk not re-measured
