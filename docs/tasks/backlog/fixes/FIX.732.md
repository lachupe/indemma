---
id: "FIX.732"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.732 — Dark grey boxes float over 110560's yard: leftover hole boxes (MapWindow.build_mass) of rooms the world draws off their cell
## Goal and scope

Laptop pictures on main 22a7bda06 (workspace file storage/tmp/no-model-fronts/sheets/nm-110560.png): over room 110560 (Cobblestone Street, a
miniature cell of the Grey Havens drawn in the world at 52.25,-88, a sandy yard by the river bridge) five dark grey blocks float in the sky in
the eyes and side views (the orbit view does not reach them), two low grey slabs on the ground. Block B5/B11 detector job.

Findings (read-only, baked world on main):
- Not baked pieces. side_pieces.bin holds nothing high over 110560: its kit walls stand at z -0.05..-0.27 (miniature scale, h 1.0), the rest of the
  window is stone/fence/reed on the ground; the highest pieces within 60 units are a tree room's crowns (110653, z 12, aloft by design).
- The cause class is a client stand-in, not the bake: the closed "hole" boxes of MapWindow.build_mass() (VacatedMass_x_y_z: walls to the
  eaves under a lid, a dark grey Palette.DETAIL_ROCK box, no door), drawn for every cell a room left when the world draws it off its MMapper
  cell (SpaceNesting.holes(): layout.places.moved and the claimed rooms of spaces in the world). 110560 and its street (110559/60/61, 110562,
  110566, 110630, 110638, a Grey Havens miniature) are drawn at y -88..-87 but stand on MMapper cells y -96..-94, 7 cells south, on land 4.2..5.2
  while their yard is at 0.0. The boxes stand at the old cell on the land there (position y = z*LEVEL_HEIGHT + ground.at_cell(cell)) and read, from
  the yard, as blocks in the air. Four of the five in the picture match the cells (52,-95) 110560, (51,-95) 110561, (51,-94) 110566, (52,-94)
  110630. Not run in the engine (a package held the slots): the height of the boxes over the eye is not measured, only the rise below.
- Cause class: leftover stand-in boxes at MMapper cells of rooms that were moved by hand/rule or taken into a miniature realised in the world;
  the box rule assumes the cell is still where the town is (a town of closed houses); it is wrong for a miniature moved off its land.
  A related class, not this picture: world-frame pieces hanging over land and floor (below).

Detector: `python3 tools/side_closers_census.py --floating` (report-only bands floating_piece_edges, stand_in_mass_off_floor):
- stand_in_mass_off_floor 444 rooms (hole boxes standing a face step (3.0) or more over/under the floor of the room that left the cell; an
  upper bound: the client draws only holes with two drawn flanks and near the body). 110560, 110561, 110566, 110630 flagged. Per room: rise
  4.28, 4.39, 5.27, 4.59.
- floating_piece_edges 59 edges, 301 world pieces over a storey (4.6) above both the land round them and their rooms' floor (e.g. 115314:west 37,
  2164:south 25, 8499:north|8559:south 20, 115284:north 14, 12620:south|12724:north 12, 6791:east/north 12 each, 115319:south 11, 8710:north,
  7972:north/west, 8196:south ...). Not 110560; a second class (walls laid at a frame storey's height in the world).

Proposed fix (the user's choice: not coded): the box rule must not stand a box where the room that left it is drawn at another height. Either
(a) no box for a hole whose leaving room is drawn off its cell by a miniature/realised move (build_mass skips cells of `places.moved` and of
realised miniatures: they are land, as FEAT.271 already does for house models in SpaceNesting.holes()), or (b) the box stands at the floor of
its flank rooms, not on ground.at_cell(cell). (a) is one rule in SpaceNesting.holes(); it touches the town look of moved city rooms, so it is a
design choice. The no-model design choice (land edge or model for open-world building rooms like 110560) stays the user's.

## Acceptance

- No dark grey box stands over a yard 4 or more units above the floor of the rooms around it (the detector's stand_in_mass_off_floor falls to
  the rooms where a town is meant to be boxed); 110560's eyes view shows none.
- floating_piece_edges explained: each edge is a real wall in the air (fix the laying) or on a cliff/ledge the land check misses (refine).

## Validation

python3 tools/side_closers_census.py --floating; tests/test_side_closers_census.py (Floating); tests/test_count_bands.py. Picture check by the
coordinator after a fix (client capture of 110560 eyes 180).

## Decisions and evidence

Decision (the user, 2026-11-30, ADR 0187): "The room was moved, why should there be anything at all? The room should have no
trace of the previous content. No box, no effects on terrain or anything." Option (a), wider: no box at any cell a room the
world draws elsewhere left.

Fix (client, one rule at the source): SpaceNesting.holes() in the world counts a world space's claimed room only where
`drawn_frame(space_of(room))` is not the world (a room taken into an instance keeps its house's box in a town); the
`places.moved` path (hand and rule moves) is deleted. MapWindow.build_mass(), LocalSpaceRoot and MapMeasures all read
holes(), so no other path stands such a box.

Terrain (bake, read-only check on the baked world of main, 2026-11-30): no trace. Of 1,277 `world` rows of edges.json.gz,
1,100 stand off their MMapper cell; at their old cell: 0 plates (1,017 plates stand at the drawn rect; 8536's one hit is
its own 1x2 rect still covering the cell), 0 `vacated` cells of their own (2 hits, 108326 and 745, are storey-1 rooms whose
x,y another space room left on storey 0; bake/spaces.py vacated_cells() takes only rooms of spaces not realised), cores at
the drawn place (110560's core is at y -88, its drawn cell). Hand floors (61 on moved rooms) pin the room, where it is
drawn. The one deliberate reader of MMapper cells is the Arda warp fit (bake/spaces.py mmapper_cells(), FIX.303: the map's
georeference), which shapes no room's land. No bake change.

Detector: stand_in_mass_off_floor 444 -> 0 (the census applies the rule: a `world` row leaves no box); band base 0, fail 0.
floating_piece_edges (59) is the second class, untouched here.

## Handoff / resume

Updated: 2026-11-30
Commit: branch caves/b5-floating-pieces
Implemented: the hole rule (src/shared/map/space_nesting.gd), census rule and band, ADR 0187
Validation: tests/moved_room_no_trace_smoke.gd (fails on the old rule, passes now); tests/test_side_closers_census.py
(Floating.test_a_room_drawn_elsewhere_leaves_no_box); census --floating 0 boxes; quick_gate
Next action: coordinator picture check of 110560 eyes 180 after landing (no bake needed: client only); floating_piece_edges
is a separate class (walls laid at a frame storey's height), to be ticketed or taken next
Blockers / unverified: no engine picture taken (client change only)
Closed/marked by the wide round 2026-12-03: landed b37be4c27 (2026-11-30, ADR 0187); tests/moved_room_no_trace_smoke.gd and tests/test_side_closers_census.py on main; picture of 110560 still to see. Status needs-verification.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: b37be4c27 (2026-11-30) names it; nothing reopened it (ticket cleanup 2026-12-01)
