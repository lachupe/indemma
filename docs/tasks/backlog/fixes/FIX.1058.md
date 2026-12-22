---
id: "FIX.1058"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-10"
---

# FIX.1058 — River bank at 8556: bank_profile gives no slope where terrain_smoke measures the land across
## Goal and scope

terrain_smoke (with --map) is red on main (2026-12-10, origin/main at the fix/796-deck-water fork):
"A river's bank takes on the slope of the floor across its side: worst 10.664 at 8556/south 8562 (2): 0.000 against 10.664" and
"and its shade: worst 30.984 at 8556/north 8557 (1): 0.000 against 30.984". The river room 8556's bank profile
(MapTerrain.bank_profile()) gives 0 slope and 0 shade on its south and north sides, while the test measures the land across
(8562, 8557) at a 10.7 slope and 31 m over the floor through layout.ground.at(). Two readers decide differently whether
the land across a bank is a grid floor: bank_profile asks GroundHeight.room_on_grid() and an edge() of GRID_SIZE, the test asks
TerrainFacts.grid_floor(). Where they part, the bank's shader is flat against a steep neighbour. A 31 m shade also says
the land across stands far off its floor: check that the neighbours' ground is right before blaming the profile.

Fact and owner: the bank's look across a river's side, MapTerrain.bank_profile() (src/runtime/rooms/map_terrain.gd; no facts row yet,
"new: terrain.bank_profile" if the fix makes it one owner for the profile and the test).

## Acceptance

- One reader decides whether the land across a river's side is a grid floor; bank_profile and terrain_smoke both call it.
- terrain_smoke's bank slope and shade checks are green with --map.

## Validation

terrain_smoke -- --map=<map> (the red reproduces on main without any branch).

## Decisions and evidence

Found by the bug fixes session while checking fix/796-deck-water: the same two reds with that branch's change reverted, so not from it.
Whether pkg23's land work (land-far, edge-land) touches it: not checked; run terrain_smoke on pkg23's merge to see.

## Handoff / resume

Updated: 2026-12-10
Commit: none
Implemented: nothing
Validation: red reproduced on main
Next action: compare TerrainFacts.grid_floor() with GroundHeight.room_on_grid() for 8562 and 8557, and see what their ground stands at
Blockers / unverified: none

- 2026-12-10 Closed as a duplicate of FIX.1023 (a river's bank reads the slope and shade of a grid floor across its side), landed in pkg23 (e3040a824a).
