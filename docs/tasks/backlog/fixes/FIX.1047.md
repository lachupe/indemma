---
id: "FIX.1047"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1047 — stairs_smoke on the real map: 11 ways end off a storey, outside their room or into the void (main after pkg15bake)
## Goal and scope

stairs_smoke's real-map pass fails 11 ways on main's bake since pkg15bake (seen first in the after-bake run r1 and again
in fix/baked-fixture's gate, 2026-12-10): ways whose foot goes down to no storey (112485 ladder, 2735 rope ladder,
100525 slope, 101445 and 101440 stairs, 101960, 105345 and 1055 trapdoors), one leaving its room's footprint (112485,
2735), one standing in the way down (111170) and two looking into the void from the hole (101680 climb, 100835 slope).
Not in the landing gate. Re-measure after pkg16bake (layout pieces), then find the common cause.

Fact and owner: way.* rows (tools/facts.py who way); to be named with the cause.

## Acceptance

- stairs_smoke green on the real map; the cause removed at its owner, not per way.

## Validation

stairs_smoke, way_placement_smoke (FIX.1042), test_way_supports; quick_gate.

## Decisions and evidence

2026-12-10 on main 690c73d5d4 (batch/bugfix-1210's stairs_smoke measures against WayShape.reach_of()/top_of(), not
LEVEL_HEIGHT): still 12 reds, so the built ways miss their own baked reach, not only a storey. Two groups:
- top below the floor (101680 climb top -0.53 bottom -6.75, 101445 stairs -0.66/-6.37, 112485, 2735): the way's node
  stands under RoomGroundFrame.ground_node() at point(anchor) + floor_rise; the test boxes it in the view's space, so a
  ground node lowered onto the land (or a reach measured from another height) shifts the whole way. Probe: ground
  node's y, the anchor's reach/floor_rise and Mesher.height per way.
- short or long by a fraction (1055 trapdoor up 4.01 for 4.50, 21570 rope ladder 4.60 for 4.50, 101960 -4.90 for -4.60,
  105345 -4.47): the builder's height against reach_of(); per kind in RoomWaysBuilder.shape().
Also: 100835/100525 slopes build nothing measurable (box 0); 111170 stands in the way down.

Probe 2026-12-10 (main 2f2abe0b81 + batch/bugfix-1210, stairs_smoke alone): no failing anchor carries a baked
`reach` or `floor_rise`, so WayShape.reach_of() is the plain storey (4.6 down, 4.5 up); the ground node and the way's
node stand at 0. Built box (bottom / height) against the land under the spot and layout.ground.floor_gap(far, id):
101680 stairs down -6.75/6.22, land -2.10, far 101818 gap -7.88; 112485 hole down -3.25/3.43, far 112484 gap -6.16;
2735 rope ladder down -3.25/3.54, far 2734 gap 0.0; 21570 rope ladder up 0.10/4.50, far 21951 gap -11.72;
101445 stairs down -6.37/5.71, land -1.21, far 101446 gap -13.84; 101440 stairs up 0/1.15, far 101441 gap +2.30;
101960 trapdoor down -4.90/4.90, far 102074 gap -8.04; 105345 trapdoor down -4.47/4.91, far 105347 gap -9.02;
1055 ladder up -0.50/4.51, land -0.35, far 17221 gap +1.46; 100835/100525 slopes build nothing (box 0).
Reading: the builder follows the land under the spot (101680, 101445 start below the floor plane and go deeper), the
anchor has no baked height between the two floors, and floor_gap across frames is not that height (21570 up, gap
-11.7). Design question before code: which owner gives a way its height between two rooms in different frames or on
uneven land (the bake writing `reach` on every way end, the rule "a way reaches the far room's floor as drawn"), then
the builders and stairs_smoke read that one fact. Fable-sized; not started.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing yet
Validation: red on main: <storage>/tmp/indemma-gate-4027414/tests/stairs_smoke.log
Next action: design call (one owner of a way's height between its two floors), then one branch.
Blockers / unverified: Godot window (packages baking)
