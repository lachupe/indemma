---
id: "FIX.1019"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "103cc03a870b 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1019 — Ceilings on the new bake: a read rise is not drawn under the room above's cap, and ceilings hang over openings onto nothing (34285, 37246)
## Goal and scope

A room whose reading gives its ceiling a rise is drawn flat when the room over it caps it at or near its own floor, and in two cave rounds a ceiling hangs over an open side onto nothing and one room shows no ceiling when the player looks up.

Found by ceilings_smoke on the first bake after the edges port (the new bake). State of the test: parked on hunt/integ for the huntbake landing (the user, 2026-12-09: "Disable, land"); `# tier: parked`, run by name.

Failing checks (verbatim from the sources):

- `Room 18858's ceiling rises 4.0 as said (the reading, cap -0.0): lift 0.55 and rise 0.0  (14 rooms, caps -0.0, 2.45, 2.95)`
- `Round 34285 no ceiling hangs over an opening onto nothing: 34314 side 1`
- `Round 37246 no ceiling hangs over an opening onto nothing: 38941 side 2, 37217 side 1`
- `Round 37246 looking up always shows a ceiling: 37349`

17 checks red on the new bake (solo run, the map opened as the game opens it).

Real fault or stale test: A real fault on the new bake. The test's own part (made-up maps, the real loader) is already fixed on hunt/integ.

Suspected cause (from the sources, not proven): a room's ceiling is capped by the room over it at or near its own floor (cap -0.0), so the read rise loses to the cap; cave rooms round 37246/37367 have floors that differ across an open side (the same rooms are red in sloping_runs on the older trial bake). Caves or heights lane.

Related: FIX.787 (hall crowns and shell rounds of the same test, round 37246), FIX.426 (open neighbours' ceilings), FIX.974 (the cave shell's edge heights).

Capture rooms: 18858, 34285, 34314, 37246, 38941, 37217, 37349

Fact and owner: not looked up (filed from the test triage); the fixing branch names it with `tools/facts.py who`.

## Acceptance

- ceilings_smoke is green on the current bake and back in its tier in tests/tiers.txt (un-parked; no check removed to get there without a reason in this record).
- The rooms of the `Capture rooms:` line look right in the game.

## Validation

Run ceilings_smoke by name on the current bake (map tier); the quick gate of the fixing branch.

## Decisions and evidence

- Sources: `<storage>/tmp/hunt/integ/after-bake/PARKED.md` and `TRIAGE.md` (2026-12-09, the huntbake landing; solo logs in `after-bake/solo/*.map.log`).
- Filed 2026-12-09 by the Bug Fixes session from the after-bake triage; nothing was run for this record.

## Diagnosis (2026-12-09, the after-bake worker)

- Class C for the 14 "a ceiling rises as its lift says" lines: the test took the cap minus the LIFTED edge, counting the lift twice (tests/ceilings_smoke.gd, the limit line). Done: the limit is cap - (edge - lift). The test has not been run again after the change (parked tier).
- Left, not looked at: the hanging and void lines of rooms 34285 (side 1 of 34314), 37246 (side 2 of 38941, side 1 of 37217; void 37349). 34285 is the room over 38943, whose way down stands outside its room on this bake (FIX.1032), which may be the same fault.

## Fix (2026-12-11, fix/1019-ceilings; no bake input: src/runtime and tests only)

Run solo on the current bake (main 9e61949508) before the fix: the 14 rise lines were already green (the after-bake test fix,
cap - (edge - lift)); the hanging and void lines stood, and two more were red: "Round 37246 / 37815 every wall reaches its risen
ceiling" (walls 0.00 under 8.33 and 6.63).

- Hanging, 34314 and 37217 (Durin's Chimney): the room is a bridge, so its rock sides are open (`none`) and the ceiling has mouths
  there; it is out of sight, and the flat dark (RoomCeiling.mesh_for()'s unseen branch) faced no mouth. It now faces every mouth as
  the rock and the vault do (face_side(), up FACE_OVER under the cap).
- Hanging, 38941 side 2 (The Endless Stair, a spiral, every side open): face_side() kept or dropped a whole course of the face by its
  middle against the way's opening, so the part of a course beside the shaft stood unfaced. It now clips each piece of the face to
  the side's spans outside the opening.
- Void, 37349 (Dark Tunnel): the floor falls 9 m to the north side and the ceiling follows the floor lift, 3.7 m over it; the
  test looked up from 1 m under the room's level, above the ceiling there. height_over() now looks up from the floor under the
  point (DrawnGround.in_room()), and meets a triangle with its edges counted in (straight_over()): a vertical probe on the seam of
  two triangles missed both (116484 at (0, 3.5) once the probe started elsewhere).
- Risen walls, 37253 / 37245 / 37815 / 37818 (Moria): SidePieces.wall_top() (FIX.1054) compared a piece's base, stored over its
  tile's storey level (bake/side_frames.py), with the room's floor in the frame: in a place's storeys off 0 every piece stood
  "above" the floor and no wall was read (top 0), so the risen ceiling's skirt was not lowered to the wall. The piece's storey is
  now kept from its tile row (kit_storeys) and its base read in the frame.
- Facts: rows ceiling.room_form (owner RoomCeiling.plan_for) and side.wall_top (owner SidePieces.wall_top) added.
- Side effect, not this ticket: town_sides_smoke's "Every town lid sits on its walls" was red on main with 4 squeezed houses
  (3898, 3917, 11532, 113256: walls 2.93 at x0.71 under a lid at 6.66); 114395 (Rivendell, storey -2) read no wall before and now
  reads its 2.93 and joins them: FIX.710's class (a squeezed house's lid keeps the row's eave height).

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: fix/1019-ceilings (this branch)
Implemented: mouth faces on the flat dark and clipped at a way's opening (room_ceiling.gd), wall_top in the piece's storey (side_pieces.gd), ceilings_smoke looks up from the floor, un-parked to `map own`
Validation: ceilings_smoke solo on the current bake green (4427 checks); upper_storey_town_smoke and place_envelope_smoke green; town_sides_smoke red as on main plus 114395 (FIX.710's class, see Fix)
Next action: the Coordinator's gate and landing; no bake needed
Blockers / unverified: the capture rooms not looked at in the game

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (103cc03a87 2026-12-11 Ceilings face every mouth and walls read their storey: ceilings_smoke ); not re-verified by picture.
