---
id: "FIX.255"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.255"
owner: "unassigned"
closed: "2026-10-22"
---

# FIX.255 — Runtime: door seat on the drawn land, camera keep-out between samples, no stones for an up/down way in one water body
## Goal and scope

Three runtime causes mume-00's mountain fix round found (2026-10-22, terrain/mountain-fix1 hand-over); all in src/:

1. **Door seat on the drawn land.** `RoomSides.door_seat()` reads `layout.ground.at()` at ±0.65 across
   (DOOR_SEAT_REACH), but the land drawn under a door leaf is LandHeight's mesh over the leaf's 3.0×2.2 footprint. Where
   a side falls steeply past the line (15257's way north, Redhorn pass: the boulder's foot +0.30 over the lowest ground,
   limit 0.2) the seat is off. Seat on the drawn land (LandHeight) over the leaf's whole footprint: one read, the same
   one the drawing uses. redhorn_pass_smoke.
2. **Camera keep-out between samples.** At 7645 (zoom 42, pitch 0.25, yaw 0.52) the line from camera to body grazes
   7828's plateau corner at its 13-unit cut about 82 units out; OrbitRig.kept() samples about 2.2 apart and steps over
   it (camera_rig.gd documents the limit). The cliff is legitimate. kept() takes each step's height as the max of the
   grid's points between two samples (or refines where the land rises fast). camera_keep_out_smoke.
3. **No stones for an up/down way inside one water body.** 3157 → 3166 (a pond, both UNDERWATER, water body 2810,
   floors 7.83, bed 6.23): the up way is drawn as a "path" at floor level with land=false and floats about 1.6 over the
   bed. Decided (coordinator): an up/down way whose two rooms are in the same water body draws no path or steps (one
   swims). Then ways_ends needs no "over the land" exception for it.

## Acceptance

- redhorn_pass_smoke and camera_keep_out_smoke green on the current bake (after the next release bake for the SKIRT fix
  too); ways_ends green; no new test asserts map state.

## Validation

`tools/quick_gate.sh redhorn_pass_smoke camera_keep_out_smoke ways_ends_smoke` plus the smokes near each change.

## Handoff / resume

Updated: 2026-10-22 (branch fix/255-runtime)
Next action: integrator review and landing; after the next release bake (SKIRT, 6d755dd44) run redhorn_pass_smoke again.

Done, one read path each:

1. **Door seat.** `RoomSides.door_seat()` reads `RoomGroundFrame.foot_ground()` (the land as drawn, GroundHeight.at(), which ring 0
   is laid on and LandHeight.drawn_at() reads; the room across past the line) over the leaf's whole footprint, corners included:
   `RoomDoors.BOULDER_WIDTH` x the new `BOULDER_DEPTH` (3.0 x 2.2), replacing DOOR_SEAT_REACH (1.3 x 0.65). The real cause at 15257
   was a second read: `RoomDoors.hang_boulder_leaf()` stood the boulder on the ground under its middle again (minus its sink),
   undoing the seat; it now never stands over the frame's foot (`minf(middle - sink, 0)`). Measured: foot +0.35 over the lowest
   -> under it; the check passes.
2. **Camera keep-out.** At 7645 the skipped point was between two coarse points (94.2, 95.2) more than KEEP_NEAR under the line,
   beside a fast rise; the lip (102) stood over the line. `OrbitRig.kept()` now reads the points between two coarse ones wherever
   the land rises fast (KEEP_FAST 1.5 per unit) in that span or either neighbour and the line passes within KEEP_LIP (12) of them
   (`OrbitRig.rises_fast()`). 7645 x2 pitch 0.25 yaw 0.52: line least -0.78 -> +0.78 (lift 0.030). A made-up cliff-lip check
   added to camera_keep_out_smoke. Reading cost at 8223 about 3.1 ms on a lightly loaded machine (limit 4).
3. **Up/down way in one water body.** `GroundHeight.reach_of(id)` (water.json `rooms`; water_sheet() reads through it) and
   `GroundWays.plan()`: two rooms of one reach, no hand's kind -> piece "arrow" (chosen_by "water"): no path or steps, one swims.
   ways_ends gains the rule SWUM (no such way draws a piece). Its "over the land" filter on the float sample stays: without it the
   off-land path at 21362 (not water) floats 4.5 over GroundHeight.at(), which is not the ground under a room the land does not hold.

Validation: see the commit body (quick_gate line). redhorn_pass_smoke on the current bake: every check passes but "Nothing of 15257
and the eight rooms round it hangs" (15256 MeshInstance3D 0.61, 0.82), which waits for the release bake of the SKIRT fix.
