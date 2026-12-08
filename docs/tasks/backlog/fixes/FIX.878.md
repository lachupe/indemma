---
id: "FIX.878"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "9ab8435c76a9 2026-12-04"
asked_user: "2026-12-08 9ab8435c76a9 2a486c900a4a1648 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
branch: "fix/town-core-878"
---

# FIX.878 — A built town room loses half its flat core to a neighbour's overlapping land (121320 Inside a Decaying Building: core 4x3 points peeled to 2x3)
## Goal and scope

121320 Inside a Decaying Building (city, plate kind built) has a block of 4x3 land points with no side bands (heights.json inset 0,0,0,0; core [4522,4526,2565,2568]), yet its plate came out 2x3 points (surface.json rim 0.98 east-west, 1.98 north-south). The planes stage peels a built room's core until it keeps only points the room owns itself (bake/planes_faces.py, the plates_on_shared_cores branch, core_claims.kept_box) when a neighbouring room's land claims some of them. So a room inside a town building loses half its floor plate to an overlapping neighbour, and its trapdoor down (1.6 x 1.4, even the small 1.1 x 0.95) fits nowhere: the 14th way in tests/way_plate_ratchet.json (bake1204, raised by the user's word 'go on for now').

Fact and owner: the plate (surface.json plates): bake/planes_faces.py write of round 4b; the core's owner points (core_claims)

## Acceptance

- Find the neighbour that claims 121320's core points and why (overlapping town rects, a storey, a stand ring).
- A built room's plate is never peeled by a room that does not stand on that land; or the overlap is removed at its source (the town rect).
- 121320's way down fits its plate; tests/way_plate_ratchet.json back to 13 (or lower with FIX.731).

## Validation

A planes-stage dry run on a copy (the coordinator's call), reading report plates_on_shared_cores; bake_ways plate count.

## Decisions and evidence

Caves, 2026-12-04, read from the kept release land of bake1204 (storage/release-keep/20261204-001008.hC5e/land). Separate from FIX.731 (natural rooms banded on most sides). The user asked: 'But why is there so little space?'

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: name the neighbour from the planes stage's owner array (one planes dry run), then fix at the town rect or the peel
Blockers / unverified: the neighbour is inferred from the numbers, not seen

Slice 1 (2026-12-04, branch fix/town-core-878): the neighbour is 121318 Broken Fields (natural, rect 204.5,-139.5 1x1, core
4522-4526 x 2562-2568). 121320 is a house drawn inside its cell (rect 204.78,-139.5 0.44x0.44): not a storey, not a stand ring.
Both cores cover the house's points; core_claims.takes() left overlapping cores to the raster's partition (the nearest middle),
which gave the field the house's west and east columns; round 4b's peel then cut 4x3 to 2x3. One rule now, in bake/core_claims.py
(new fact row room.stand_points): a room drawn inside another's rectangle takes every point of its stand from it
(yields_to(), planes_region stand_areas_step's `give`, the owner rule of 12-03); rooms on one rectangle (a building's storeys)
stand on one land and never peel each other's plate (same_land(), own_points() in round 4b). Other overlaps (quarter-cell town
rooms whose two-point cores share a point) keep the raster's partition.
Measure, replaying round 4b's peel on the kept planes tiles of bake1204 (an estimate: the new owner simulated on the final owner
grid): built rooms with a peeled plate 159 -> 48 (59+11 storeys on one rect and 56 houses inside a room healed; left: 25
quarter-cell town rooms, 10 rooms peeled by a house inside them, which is the rule, and a few by a non-core plate); natural and
cultivated rooms peeled 46 -> 54, all by the house drawn inside them (they give the house's points up). Ways down with
`plate_fit` nowhere whose plate changes: 121320 and 103414 Ruins on a Cliff both regain their core (estimate 14 -> 12); no room
with a plate-fitted way loses plate. Planes dry run of the block 204,238,-153,-119 on a copy (before/after): 121320's plate
0.98x1.98 -> 2.98x1.98 (4x3 points), 121318's 2.98x1.98 -> 2.98x0.98; the house's land now level at 5.20 over its whole rect
(before 5.12-5.24, the field's slope inside its walls); 34 points moved in the block, at most 0.07.
NEEDS BAKE: bake_ways' plate_nowhere count (tests/way_plate_ratchet.json left at 14; lower it when the bake shows 12 or 13);
the whole map's peel count read from the bake's planes report (plates_on_shared_cores).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): unclear: the close view shows one flat floor but grass tufts show inside the west half and the play views are too dark to read
Missing view: 121320 in daylight: close and play views over the floor, to see that no grass or ground shows through inside the Decaying Building and the trapdoor sits on one flat floor

## Retake 2026-12-08

The verifier could not answer from the pictures (tools/verify_tickets.py apply): too dark to read, not daylight: all four 121320 pictures came out dusk-dim (mean brightness about 40 against about 100 for the noon pictures of 3185 in the same run, although '#hour 12.5' was sent). Only brightened does 121320-close read: one floor inside the four walls with the trapdoor (orange square) by the player, but grass blades and mottled field ground still show inside the west half and along the south wall, the place the last verifier named; at this light it cannot be told whether that is the field's land through the floor or grass on the plate. If a lit picture shows it again it is a fail
Missing view: 121320 Inside a Decaying Building, really lit (check the picture is noon-bright; this room rendered dusk-dim at '#hour 12.5'): close view steep from above over the whole floor inside the walls, plus an eye-height view inside from the east wall looking west across the west half and the trapdoor, to see whether grass or field ground shows inside the west and south parts and whether the trapdoor sits on one flat floor
