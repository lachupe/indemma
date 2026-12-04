---
id: "FIX.893"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Fact and owner: `land.plate_cut` (docs/contracts/facts.json): GroundHeight.plate_rect() / plate_rects() (src/shared/map/height/ground_height.gd);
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
Commit: none
Implemented: nothing
Validation: none
Next action: the one-line wiring in the land's cut owner (Caves' land-holes branch, which owns world_terrain.gd and its shader tonight):
take the land's holes from `layout.ground.plate_rects()` in place of world_terrain.gd show_owned()'s whole cells (`rooms_at(WORLD, cell)`
with a storey-0 room not land_draws()); then make tools/plate_cut_check.gd's cut_at() call that owner, run it (exit 0 expected) and put it
in a gate tier; then the laptop's views (below).
Blockers / unverified: the wiring (Caves); nothing seen drawn yet.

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
plate = a hole); RED until the wiring, so kept out of the gate's tiers (the Coordinator). No bake code.
Views for the laptop after the wiring and a bake: pony-hole-high:117079:orbit:90:0.9:30, pony-hole-street:117078:orbit:0:0.5:25 (from
<storage>/dev-1204/lane7/VIEWS2.txt) and one other shifted `local` room (see <storage>/houses-sides-1202/wide5/FIX893.md).
