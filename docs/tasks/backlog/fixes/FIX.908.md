---
id: "FIX.908"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "wide5/cities"
---

# FIX.908 — Tharbad's river in its instance: one body through the water gates, no hole under the bridge, banks, a wandering course (frame land R1-R5)
## Goal and scope

Step 1 of the instance study (`<storage>/fable-1203-instances/STUDY.md`, section 2c R1-R5, section 5): in an instance's frame the river is
ONE body: not dammed by land at a water gate, not holed where a room under the water stands below it, joined to the world's river at the
frame's edge, with banks over it and a course past the rooms that wanders. Tharbad's Greyflood (11599 .. 11591) is the case the user sees;
the rule holds for every frame (bake/frame_land.py). Not here: R6 (open water shown with its banks' storey, the game side: step 2), R7 (the
look), the cave mouth under the bridge (step 3), the course's widening to the world river's width and its flow (no reader yet).

Fact and owner: new `frame.water_body` (owner bake/frame_land.py:water_members) and `frame.land_height` (owner bake/frame_land.py:make, open:
its copies side_frames.flat_ground() and the runtime surround stand until the study's option A/C).

## Acceptance

- The five rule checks (bake/frame_land.py water_faults()) hold on every frame of the baked frame_land.bin
  (tests/test_frame_water_baked.py): no two bodies joined through rooms of water; every open room of water carries its body on its points
  (stacked open waters of two levels in one cell excepted: a layout collision the room draws itself, FIX.519); no body the world's water
  enters at two members is still; no river or lake that opens on the world lies flush with the frame's base; no course edge on a cell line
  for more than two cells (the sea's fronts are lay_sea()'s and not looked at).
- Pictures (development views): Tharbad 11595, 11530, 11591, 11599; Ost-in-Edhil 13375; Lorien 21972.

## Validation

tests/test_frame_land.py RiverBodies (made frames; red under the old R1/R2); tests/test_frame_water_baked.py after the package bake (NEEDS
BAKE: skips on a frame_land.bin without `water_rules`); a measure on a copy of the world (checks.py in the tharbad scratch folder of `<storage>`).

## Decisions and evidence

- Cause: bodies_of() took only rooms of water that are not underground, so Tharbad's two water gates (11598, 11590, sky underground: "under
  the city's wide stone wall") were no footing, the street room over each owned its column (a 4.6-high block across the river) and the river
  was three bodies; "the lowest room wins" gave Below the Water Surface 11600 (UNDERWATER) the column of Under the Bridge 11595 (a dry hole
  9.2 down); the frame's base was the river's level (the plain flush with the water) and the channel past the rooms a room-wide box.
- The water gate's sides already read as a waterway (north and south its stone walls, east and west the gate's doors, "a rusted metal
  gate"): the city ring needs no water-gate piece for the dam; the pictures judge the arch.
- Lorien 21972 (a stream, storey 0) over 22531 (a stream, storey -1) in one cell is two open waters stacked, not a room under the water:
  exempt from the second check, a layout matter.

## Handoff / resume

Updated: 2026-12-04 (Europe/Berlin)
Commit: see the Slice blocks
Implemented: R1-R5 in bake/frame_land.py, the checks, the facts rows
Validation: see Slice 1
Next action: package bake, then the development views
Blockers / unverified: the look in the game (no capture made); the sea's straight fronts (3 frames) are lay_sea()'s, a follow-up

Slice 1 (2026-12-04, branch wide4/cities): R1-R5 in bake/frame_land.py (water_members, under_water, body_kind's two openings, banks with
BANK_RISE = water_bake.SHAPE_OVER, course()), water_faults() the one check, facts rows frame.water_body and frame.land_height, the baked
check tests/test_frame_water_baked.py. Measured on a copy of the world through the side stage (frame_land from side_pieces' stage): before,
Tharbad 3 bodies (joined 1), dry 2 (Tharbad 11595, Ost-in-Edhil 13375), flush 4 frames, straight 4 frames; after, every check empty on all
192 frames. 14 frames' land changed (water frames only). NEEDS BAKE; no picture taken.

Slice 2 (2026-12-04, branch wide5/cities): R6 in the game, the fact `window.storeys` (owner tools/found_gd/layout/storeys.gd:bank_rooms). Cause: from
a room of open water a storey under its banks (Under the Bridge 11595, storey -1) MapWindow drew the river's storey and those under it only
(window_rooms()), the distant map and the lids at the river's level, and the frame's land cut at the river's floor (surround_storey(),
FrameLand.cut_level()). Rule: a room of water under the open sky with a room of the next storey up under the open sky within half a cell in
plan is drawn with that storey: MapWindow.shown_storey() (the highest storey drawn) feeds window_rooms(), the horizon's level, storey_reach(),
sync_masses() and, in a frame with a land, surround_storey(); its storey is kept under the banks' key (storey_key(): no switch from the street
down to the water, one key a room). Decided once per frame and storey for a layout, never per frame. tests/bank_storey_smoke.gd (made town;
red under the old rule). On the real map 11 rooms in 3 frames take the rule (Tharbad 8, Ost-in-Edhil 13392, Lorien 21973 and 22531), no bank
missing from the window; 11595 now draws as 11530 does (storeys -1 and 0, distant map 0, land uncut). 13375 is on storey 0 already (its fault
was R2's hole, slice 1). Left to Caves: the lids over the body (the bridge deck 11530 is now drawn over 11595 from the map's camera). No
picture taken; development views from the water at 11595 and 13375.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 2b6456623d and edb53eecb9 slices 1-2 landed; cave mouth under bridge left to step 3
