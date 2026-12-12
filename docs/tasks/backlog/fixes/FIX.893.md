---
id: "FIX.893"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0acae4ae31d2 2026-12-05"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.893 — A flat blue hole in the land beside the Prancing Pony (117079): the inn's shifted local frame leaves its cell uncovered
## Goal and scope

The laptop's lane 7 pictures on main 570a0b780 (<storage>/dev-1204/lane7/lane7-inn-117079.png and lane7-inn-wide-117079.png) show a flat,
uniform blue rectangle a cell wide beside the Prancing Pony Inn 117079 (11103264, Bree), on the side of the Towering Stable 117613, with a
paler square in one corner. It is no water: no room round 117079 is a water room, deck, dock or marsh (data/world/water.json), and the hand
layers give its neighbours nothing but elevation. The inn's door room stands in its own local frame, shifted (data/overlays/layout_hand.json
mume:11103264 `local` at 243.1, FIX.117 (a): "in the inn's own frame from the east column to the middle, a cell wide, so that it stands under
the porch and round door of the inn's model"). Likely the cell the frame moved off is left with no ground drawn over it, and the backdrop
(or the land cut for the frame) shows its colour. To be found from the drawn nodes, not guessed.

Fact and owner: `land.plate_cut` (docs/contracts/facts.json): GroundHeight.plate_rect() / plate_rects() (bake/ground/ground_height.gd);
the land's cut reads it (Caves' land-cut owner, wiring pending).

## Acceptance

- No cell of the world beside a room drawn in a shifted local frame shows the backdrop: the land or the frame's floor covers it.
- A drawn check over every `local` room of the hand layer (no hole in the land the frame leaves).

## Validation

The views pony-hole-high and pony-hole-street (<storage>/dev-1204/lane7/VIEWS2.txt); the drawn check; quick_gate.

## Decisions and evidence

- The retake (<storage>/dev-1204/lane7/retake/, main 570a0b780): pony-hole-high shows the flat uniform blue plate filling the cell north of
  the Pony's room against the stone wall, its paler square in one corner; 806-pony-lounge shows the same blue on the lounge 117610's east
  side and at the picture's left edge: not one cell, likely every cell Bree's shifted inn frames leave.

- Seen by the laptop's lane 7 pictures and read by the Blue Mountains session, 2026-12-04; filed at the Coordinator's word.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: d644e6838 (slice 1, the producer), slice 2 (the frame's surround) on wide5/blue-mountains
Implemented: GroundHeight.plate_rect()/plate_rects(frame, storey); InstanceSurround.footprint_cut()/standing_plates(); rule test; drawn check
Validation: tests/plate_cut_smoke.gd passed (17 checks); tools/plate_cut_check.gd --frames-only: 13 holed footprint cells by the old
whole-cell rule (--whole-cells), 0 now; --world-only: 16 cells (Caves, round 6); architecture_smoke, instance_surround_smoke (see slice 2)
Next action: the laptop's views after the next bake (below). The world's land (not this branch): Caves, round 6: show_owned()'s world_owned
and the mask (mark_rect()/GroundRaster.mark_in()) cut a plated storey-0 room by GroundHeight.plate_rects(), not its whole cell; then
plate_cut_check goes into the gate (--world-only is its drawn check). Not through set_cuts(): it only adds cuts and holds 16. The 16 world
cells it names today (room, cell): 3156 175,-93; 3174 179,-88; 9174 481,-68; 13611 319,-190; 13671 325,-193; 18760 354,-239;
22317 364,-211; 22618 499,-54; 78443 321,-239; 102650 185,-79; 107545 559,-81; 110627 62,-85; 110974 460,-131; 112940 82,-77;
117589 211,-69; 117734 214,-75 (<storage>/houses-sides-1202/wide5/FIX893-check-before.log).
Blockers / unverified: nothing seen drawn yet (no bake, no capture): whether the surround's rock in the strip between the Pony and the
Towering Stable reads well (the frame land's kind there is rock, 243.98-244.48).

Slice 1 (2026-12-04, branch wide5/blue-mountains, Worker B): the producer. The cause, from the probe (<storage>/houses-sides-1202/fix893/
probe-2026-12-04.txt): 117079 is INDOORS, so it lays its own plate (MapTerrain's TerrainSurface), drawn over its rectangle as the layout
has it (MapLayout.rect_of(): the realised rect, centre 243.1, [242.6, 243.6]); the land is cut by whole cells (world_terrain.gd
show_owned(): `world_owned` 0 for any cell a plated room's rectangle touches, the shader sinking the land `base` there), and the
rectangle touches cell 244 by 0.1: the strip from 243.6 to the Towering Stable's plate had neither (the probe's dx +8: no mesh).
One rule for every room: GroundHeight.plate_rect(id) is the rectangle a room's plate is drawn over on the land (rect_of() for a room of
the world's storey 0 that the land does not draw, empty otherwise; the plate reaches FLOOR_SKIRT past it, so cutting it leaves no gap),
plate_rects() all of them, for the land's cut owner. Facts row `land.plate_cut` (state open until the wiring). Tests:
tests/plate_cut_smoke.gd (fast; a room moved off its cell keeps its plate rectangle, not its cell; land rooms, storey 1 and unknown rooms
none). Drawn check: tools/plate_cut_check.gd (map; per plated room, 4x4 points of each owned cell its rectangle overlaps: cut and under no
plate = a hole); RED until Caves' round 6 change, so kept out of the gate's tiers (the Coordinator).
The wiring (the Coordinator): Caves, round 6: show_owned()'s world_owned and the mask (mark_rect()/GroundRaster.mark_in()) cut a plated
storey-0 room by GroundHeight.plate_rects(), not its whole cell; then plate_cut_check goes into the gate. No bake code.
Views for the laptop after the wiring and a bake: pony-hole-high:117079:orbit:90:0.9:30, pony-hole-street:117078:orbit:0:0.5:25 (from
<storage>/dev-1204/lane7/VIEWS2.txt) and one other shifted `local` room (see <storage>/houses-sides-1202/wide5/FIX893.md).

Slice 2 (2026-12-04, branch wide5/blue-mountains, Worker B): the frame's surround, the Pony's real cause. The drawn check's room detail
showed 117079 is drawn in Bree's frame (space:bree, which has a frame land), rect [243.23, 243.9] x 1, in the footprint of
space:the-prancing-pony (cells 243 and 244, -109 and -108), not in the world's land. In a frame with a land the footprint lays no ground of
its own (LocalSpaceRoot.build_ground() returns), but InstanceSurround cut every footprint cell whole (gather_end()), and the frame land's
kind east of the plate is rock (243.98-244.48), which the land does not draw: from 243.9 to the Towering Stable (244.5) nothing.
One rule: GroundHeight.plate_rect() now answers in the room's drawn frame (any room of another frame; the world's as before), and
plate_rects(frame = WORLD, storey = 0) takes the frame (the world's land keeps the default). InstanceSurround.footprint_cut(): in a frame with
a land, a footprint cell is cut only by the plates of the footprint's rooms standing in it (standing_plates(): layout.rooms_at(frame, cell),
realised, of that space); a cell no room of it stands in, or any footprint cell of a frame without a land, is cut whole as before (its own
ground or model). tools/plate_cut_check.gd: --frames-only reads footprint_cut() itself; before (--whole-cells) 13 cells with a hole in
192 frames (the Pony's 244,-109: 8 of 16 points; Bree's entrance-hall, Rivendell's northern entrance, the Grey Havens' elven village,
Antti's cottage's cafe-francais and western-zones), 0 after; 119 footprint cells no room stands in are counted, not judged.
tests/plate_cut_smoke.gd: a synthetic frame with a realised room off its cell (no point of the footprint cell cut and under no plate).
Views for the laptop (#mobs off; capture_console #view, orbit bearing degrees, pitch radians): pony-hole-high:117079:orbit:90:0.9:30,
pony-hole-street:117078:orbit:0:0.5:25, and another footprint the old rule holed, Rivendell's northern entrance:
fix893-rivendell:105220:orbit:0:0.8:30, and Bree's entrance hall (120172) fix893-bree-hall:120172:orbit:90:0.8:30.

Probe 2026-12-04 (main 48a947fe5; <storage>/houses-sides-1202/fix893/probe-2026-12-04.txt): a grid of points round the Pony's centre, every
mesh of the window whose box covers each: at dx +8, dz 0 (east of the Pony's middle, half a cell over) NO mesh at all is drawn: no land, no
room's plate, no roof. Every other point has a room's TerrainSurface. So the blue is the backdrop through a hole. Likely cause: the Pony's
door room 117079 is INDOORS, draws its own plate, and the land is cut at its grid cell; its hand `local` placement (FIX.117 (a): "from the
east column to the middle", at 243.1 against its cell 244) draws the plate over the shifted rectangle, so the east strip of its cell is
covered by neither. Next action: find the one place the land's cut for a room is decided (the room's grid cell) and make it the drawn
rectangle the room's plate covers (or the plate cover its cell): one rule for every `local` room, the drawn check from Acceptance.


## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: the flat uniform blue rectangles with stepped edges are still beside the Prancing Pony (117079). 117079-close.png: right of the inn's east wall, x 900-1280. 117079-overview.png: on both sides of the inn's floor. 117079-play-north.png: east of the inn (x 735-900) and west (x 170-340). 117079-play-south.png: on both sides. No water is drawn there; it is the blue backdrop showing through.

Pictures:
- <storage>/verify/shots-1207-arch/FIX.893/117079-play-north.png
- <storage>/verify/shots-1207-arch/FIX.893/117079-play-south.png
- <storage>/verify/shots-1207-arch/FIX.893/117079-overview.png
- <storage>/verify/shots-1207-arch/FIX.893/117079-close.png

Note 2026-12-10 (fix/terrain-under-models, FIX.998): the world's land under rooms of a house model is fixed there (the land kept
until the body is inside). The Prancing Pony's rooms carry no house model (their building's house record is empty), so the blue
round the inn in space:bree's frame land is another cause; not covered by that branch.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (0acae4ae31 2026-12-04 FIX.893 slice 2: a frame's surround gives way to a footprint's rooms b); not re-verified by picture.
