---
id: "PERF.89"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.89 — Props ahead of the room: placement on the workers, plain pieces as rendering-server instances, meshes made off the main thread, no whole-room rebuild when a model arrives
## Goal and scope

The user, 2026-12-10 (ADR 0313): "I'd like to go for this proposal of yours. This solves my issue with the network being pulled and transcript lagging behind, possibly. This make sure we have a heartbeat and none of the graphics slowness completely freezes the UI, log & transcript and input/output."
And: "We do know which props will come up - we have the zone data, so a background job pre-loading and caching props could
help? Is it placing the props? Can we do something additionaly?"

The answer from the code: the file reads are already threaded and asked ahead (KitLoad, KitWarmer scans the props of the
pending rooms and the next 32 of the reach). The worst `room.props` frames of the 2026-12-10 tour (36.7, 21.7, 19.2 ms)
did no loading. `room.props` is node making and placement on the main thread. Rooms built before their models arrived
are also built a second time, whole (`StandInRenew` → `renew_stand_ins`). This ticket is the props rung (2c) of PERF.88:
1. `MapProps.build`'s decisions (items, amounts, wall art, fates, slots, arrange, ground via `Placement.frozen_ground`)
   run as a PlanJob on the workers. The result is a list of laid pieces: mesh key, material key, transform, extent, and
   whether the piece behaves.
2. Plain pieces (no fire, door, bob, script or pick target) are RenderingServer instances, or one MultiMesh per
   (mesh, material) in the room where they repeat. Nodes stay only for what behaves (with PERF.20).
3. The props rung waits for its pieces: the ladder hands each queued room's piece list to KitWarmer, and 2c starts when
   `KitLoad.has` is true for all of them or a wait limit runs out. A late model swaps its own instances, never the room.
4. Mesh making after the threaded load (`NatureKit.from_scene`, `merged_mesh`, `FarLevels.with_levels`, and
   `Palette.mean_colour` for gems) runs on a worker, as BarrierPreload already does, and the memo (`ModelMeshes`) takes
   the result.
Order of gain: 1+2 most, then 3, then 4. More file preloading gains about nothing (kit.load ~0.3 ms).

Owned paths: src/runtime/rooms/map_props.gd, prop_slots.gd, src/runtime/world/gem_stand.gd, src/runtime/rooms/zone_dressing.gd,
src/runtime/world/kit_warmer.gd, stand_in_renew.gd, src/runtime/render/model_meshes.gd, src/runtime/rooms/nature_kit.gd
(mesh making), room_plans.gd (the new job).

Fact and owner: the props' placement keeps its present owner (`tools/facts.py who map_props.gd`); new: `room.props_plan`,
owner the new PlanJob, if facts.py shows no row for where a prop stands. A forbid row stops `renew_stand_ins` from
re-queueing a room for props.

## Acceptance

- The worker's list and the main thread's laying give the same props as today (same pieces, transforms within float
  noise) on the props smokes' rooms.
- Plain pieces are not nodes; nodes are counted by room before and after (nodes_a_room, PERF.43's probe).
- No room is rebuilt because a model arrived (tour field `rebuilt_for_stand_ins` 0).
- Tour: `room.props` falls well under 4 ms a room; a room over 4 ms warns by name.

## Validation

First step: one tour with two sub-scopes, `props.place` and `props.nodes`, to split today's time. tests/props_plan_smoke.gd
(list = laid; late model swaps instances, not the room); the existing props and gem smokes; quick gate; perf_tour
before/after.

## Decisions and evidence

- ADR 0313. Design: storage `perf/room-build-1210/DESIGN.md` (study `STUDY.md` beside it), section 1 (what takes time, per piece) and section 2 (what exists, what to add).
- Session 3 of 3, after PERF.88 (needs its rung 2c); 12-14 Opus hours.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none (design only)
Implemented: nothing yet
Validation: none
Next action: after PERF.88 lands, the sub-scope tour, then the placement PlanJob
Blockers / unverified: the placement vs node split is unmeasured; which props behave (fire, doors, afloat, pick) must be listed from the code

### Slice (2026-12-11, PERF.36 session 4, branch perf/36-props)

- The first step of Validation: room.props split by the sub-scope `props.nodes` (MapProps.place(); what room.props keeps is the
  decisions). Headless warm on the test machine: about 60 % decisions, 40 % nodes; the laptop tour splits it for real.
- Item 1's list is now PropRows (the I rows the bake stores, facts row `room.prop_rows`); placement itself still runs on the main
  thread. Item 2 by per-room MultiMesh was tried and does not pay (one instance a batch); RenderingServer instances remain.
- Notes: storage perf/tiles-1210/SESSION4.md.
