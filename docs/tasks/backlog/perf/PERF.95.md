---
id: "PERF.95"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.95 — Arrival: the room you stand in and its near ring reach full detail before the view opens (start and relocation), within a bounded time
## Goal and scope

At the start of the game and after a relocation (portal, recall, fixed travel), the room the body stands in and its near
ring reach full detail (shell, cover, props, house models, near land textures) before the view opens, within a bounded
time; the room ladder's per-frame slicing (PERF.88) then fills the rest. Today the start takes about 10 s on the laptop
until the body's own room is drawn in detail, because start-up gets the same small per-frame slice as walking.
Owned paths: src/runtime/world/map_window.gd (settle_now, the arrival), src/runtime/world/room_ladder.gd,
src/runtime/core/frame_budget.gd, the loading curtain's owner.

Fact and owner: the arrival's readiness shape; check `tools/facts.py who` (room ladder / stream slice) before writing.

## Acceptance

- At start and after a relocation the body's room is at the full rung, with its house models and near land detail, when the
  view opens; the time until then is measured on the laptop preset (warns, never fails).
- Walking keeps PERF.88's slicing unchanged.

## Validation

The laptop's play-session logs (frames.jsonl, the start lines) before and after; a scripted relocation on the test machine;
quick gate.

## Decisions and evidence

The user, 2026-12-10, after a laptop play test of main with PERF.87/88/90 and FIX.993 (verbatim): "one thing we managed for
sure - the fps and snappiness feeling is way, way better. However when i move some 10 rooms or so. The rooms do not manage
to render in time, so i walk on a quite plain terrain. Which might be ok. What bothers me that notable rendering, like
slowly detalizing land textures, even houses at the start of the game - it takes like 10 second until the game starts
drawing the room I stand in in high detail".
Walking outrunning the building is left to PERF.36 (baked tiles). Logs of the play session: requested from the laptop
(<storage>/perf/play-1210/ there).

## Handoff / resume
### Slice 1 (2026-12-10, perf/95-own-room-first)
The user, 2026-12-10 (verbatim): "But, what wonders me - even when i am about fully zoomed in, the room I am in take like 30 seconds to be fully rendered. May it be that the queueing is not quite right? We should give first priority to my room, then to the rooms right next to it. SO, prio 0 to all properties of the room I stand in, then the rest".
Done: the ladder's queue is ordered by distance first, rung second (ADR 0317, supersedes ADR 0313's queue order); the
distant map's making runs before the ladder while it builds the body's level (PERF.88 had dropped its share: the land
stayed hidden at start; horizon_smoke's FIX.22 checks were red on main). room_ladder_smoke checks nearest first.
Left: house models and land detail at start, read from the laptop's play logs; then the bounded arrival.
### Slice 2 (2026-12-11, perf95-still-preload)
The user, 2026-12-11, approved (verbatim, "Sounds good"): "Frame budget when you stand still: raise it from 4 ms to up to 12 ms, so the view fills about 3 times faster." and "Preloading the start zone's models: load them up front, so the room you stand in draws in detail sooner." (ADR 0318).
Done: standing still (ReachPreload.standing_still) the stream slice is the 12 ms cap (FrameBudget.stream_slice, fact
frame.stream_slice); walking keeps the paced slice. The model files are read rooms first (KitWarmer, new fact
kit.read_order): the rooms' files before the whole kit's sweep, and on an arrival (start, relocation) the body's room and
its ring (the first 9 pending rooms) at the very front, asked in the arrival's frame, so their props are built with real
models instead of stand-ins that later rebuild the whole room. Measured on the test machine (laptop preset rows, a
stronger machine): <storage>/perf/p95b/NOTES.md.
Left: the bounded arrival (the body's room whole when the view opens), measured on the laptop.


Updated: 2026-12-10
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: read the play session's start log: what the 10 s are spent on (building, model loads, land textures, disk)
Blockers / unverified: the laptop's logs
