---
id: "PERF.102"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/102-props-steps-1231"
worktree: "mume3d-under-body"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-under-body", "branch": "perf/102-props-steps-1231", "started": "2026-12-31T08:50:05Z"}
---

# PERF.102 — Room props placed one item per ladder piece: no build piece outlasts the fill's slice
## Goal and scope

MapProps.build() runs whole in the first props piece (RoomLadder._props_of, piece 0): 28 ms a room on average, up to 152 ms in the Dwarven Halls, so the fill overruns its slice 3x and frames run long. Make the props rung resumable item by item: each ladder piece lays one item (or one arranged set) and returns, so the fill can stop between items. Owned: src/runtime/rooms/map_props.gd, src/runtime/world/room_ladder.gd, map_window.props_piece.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- No single props piece over the slice cap (FrameBudget.SLICE_CAP_USEC) on the Halls (room 85) in the real loop; the Built line's run-vs-allowed ratio near 1.
- The same props in the same places as before (records equal on a room sample).
- One path: the whole-room MapProps.build() is gone, not kept beside the piecewise one.

## Validation

Halls loop at 60 fps (the recipe in docs/plan/room-build-track.md), props smoke tests, quick_gate.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

Updated: 2026-12-12 (Europe/Riga)
Commit: none
Implemented: nothing yet
Validation: none
Next action: wait for the bake split to finish, then take it in the track's order
Blockers / unverified: the bake split (docs/plan/bake-track.md)

## Refresh 2026-12-22

The bake split no longer blocks this. FEAT.664 (the world prepared at start) has landed, and its switch `prepare_props`, on by default, makes each prop's meshes in Loading. The numbers here are from before that. Next: measure the Halls loop again with all six switches on, then keep or close.

## Note 2026-12-31

Measured again, with everything prepared at start (probe/room-pieces-1231 @ 39c1b08bf5, main 2081f0838b, headless on the rented machine, 49 places, 8,333 rooms): room.props takes 27.3 s in all, 3.3 ms a room, but 724 rooms take over 8 ms and 349 over 15 ms. Without the first three places: 303 over 15 ms, 57 over 30, 14 over 60; the longest 153 ms (room 18600), then 103 (9268), 98 (120093), 90 (8), 87 (104031), 86 (112063), 83 (6900). Rooms built twice are slow both times, so it is not first loading. The ticket is still needed.

## Note 2026-12-31

Built on perf/102-props-steps-1231: PropLaying lays a room's furniture an item, an arranged set or a hung piece at a time; the view holds the half-laid state and shows the furniture when all of it stands. Decision of the Performance session: MapProps.build() keeps its name as a loop over the same steps, because about 50 tests and tools call it; there is no second copy of the placing. Pieces of room.props over 8, 15, 30 and 60 ms, about 8,300 rooms headless: 719, 348, 67, 18 before; 304, 122, 27, 9 after; in all 13.4 s before, 5.4 s after, counted over the pieces above 8 ms. Fingerprints of 1,115 rooms are the same but for one cached entry in room 8 that nothing depends on. Review at b65b0e5e95: ACCEPT WITH FIXES; the duplicate nearest_side and the docs are fixed in 9c64f2e3e4. Merged with integration/bake-1231 @ 9499e40e27 as 1958719521. Not shown yet: the Halls (room 85) in the real loop; headless it had no piece over 8 ms before or after. Single steps over 12 ms are a ticket of their own.

## Note 2026-12-31

Handed over 2026-12-31: perf/102-props-steps-1231 @ 19587195210c5f73a70417ed78c80bb69e6b3f18, merged with the bake branch @ 9499e40e27, lands after the bake. Review ACCEPT WITH FIXES, fixes in 9c64f2e3e4, gate PASSED 5/5 there. Merged code 13 of 15 tests: props_smoke red with the base's own lines, architecture_smoke red from the bake branch's stair_pocket.gd:11 (height_source, FIX.2419). Pieces over 15 ms 348 to 122 (repeat run 101). Still owed: a real laptop log and the Halls (room 85) in the real loop. Single steps over 12 ms: PERF.321.
