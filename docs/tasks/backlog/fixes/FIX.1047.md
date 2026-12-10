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

## Handoff / resume

Updated: 2026-12-10 CET
Commit: none
Implemented: nothing yet
Validation: red on main: <storage>/tmp/indemma-gate-4027414/tests/stairs_smoke.log
Next action: in the next Godot window, probe per failing way: ground node y, anchor reach/floor_rise, Mesher.height, built box.
Blockers / unverified: Godot window (packages baking)
