---
id: "FIX.411"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-09"
---

# FIX.411 — Tree rooms the bake does not know: 194 land sides still drawn by the client as aloft; S3.3 C's scratch census differed from main's
## Goal and scope

The side census on main (822cf06d7, storage/p22-s33/c-main/census.json) counts 437 closed sides under the client's `aloft`
drawer (land 194, local 224, small 19), unchanged since FIX.393; found.json `bake.aloft` lists 72 rooms and does not hold
e.g. 762 (census example 762:west/north/east/south). So the client takes ~50 land rooms for rooms up a tree that the bake
does not, and their sides stay client-drawn. S3.3 C's scratch census (storage/tmp/s33c/census-after.json) gave land aloft 33
and a share of 0.520 where main measured 0.5314 after the bake: its scratch inputs differed from the release's, so that
prediction was not a measure. Owned: the one rule "is this room up a tree" (bake_answer.gd's aloft export vs the client's
drawer_of() aloft test); FEAT.67.

## Acceptance

- One rule decides a room up a tree, read by the bake's export and the client; census land aloft -> 0 after a found refresh
  and bake; the tree rooms' canopy comes from the bake.
- A scratch census for a slice is built from the release's own inputs (found.json, edges) or is labelled a guess.

## Validation

Census before/after; captures of 762 and two more of the census's examples; side_one_drawer_smoke.

## Decisions and evidence

- Found by the arch P2.2 developer, 2026-11-08, comparing the S3.3 C scratch and main censuses.
- Cause (2026-11-08): "up a tree" was already one rule (RoomFacts.stands_aloft()); the place was decided twice. The export kept
  rooms whose space is the world (`space_of()`), the client draws by frame (`frame_of()`). A realised miniature room is held by a
  space and drawn on the land, so 22 tree rooms (17 land, 5 small: 762 In a Tree-top, 17190 Top of the Tree, 98309 Crown of an
  Ancient Oak, 118101 Top of an Enormous Yew, 21922 Small Flet, 3165 Natural Terrace...) were up a tree for the client only.
  All 22 are said up a tree by the readings and have floors in heights.json: the client was right.
- Rule: RoomFacts.canopy_of() (tools/found_gd/rooms/room_facts.gd): CANOPY_NONE / CANOPY_BAKE (up a tree, drawn in the world's frame:
  found.json bake.aloft) / CANOPY_FRAME (a local frame's tree room: the client's leaves). BakeAnswer and SidePieces.drawer_of()
  read it; tests/test_one_canopy_rule.py forbids a second place test for a tree room.
- Scratch check (storage/tmp/fix411, `found bake-input --out`, release map and shipped layers): bake.aloft 72 -> 94, equal to the
  client's world-frame tree rooms; none removed.

- Cause 2 (2026-11-08, the release keep of 489fc8be1: land/sides.json): main still laid nothing for 762 and for 57 of the 94 aloft rooms, every
  side `local_space`. The land's side passes took "on the land" from a second rule, bake/spaces.py land_floors(height, in_spaces, realised):
  the rooms with a floor in the SOLVE's `height` at the coarse pass, which holds only rooms of MMapper storey 0 off every space (and not
  realised ones off storey 0, nor the knowledge layer's absent rooms). 762 (MMapper z 1), 1119, 17190, the caves 16155/17874/99388/107351/111042
  (z -1) and 130 rooms in all that the client draws in the world's frame were off the land; and a world room drawn off its MMapper cell (762
  realised two cells east, onto storey 0; 1301 rooms the game moves) had its sides laid at the MMapper cell, where the land was 6-18 units over
  its platform, so stand() dropped every canopy piece.
- Rule 2: land_floors(floors, frames): a room with a floor that no local frame of the edge bake's `frames` (FrameGeometry.of(): frame_of() not
  WORLD) holds; the floors are the fine grid's (heights.json's), so side_compose runs after the fine grid (world_bake fine_field_stage) and the
  scratch path (side_pieces.main, side_compose.main) composes on the same land_world(). The edge bake writes `world`
  (FrameGeometry.world_moved(): the world rooms drawn off their MMapper cell, [west, south, width, height, storey]); load_world() stands
  each full-size one there (coarse_bodies.drawn_at(); a room smaller than its cell keeps its MMapper cell). Tests: test_side_frames LandOrFrame.

- Cause 3 (2026-11-08, worker 2): stacked rooms. 762 In a Tree-top is drawn in 619 Majestic Trees' cell and storey at its `stand` (28.2, a
  realised room lifted 4.6 off its space's ground; LayoutLand.baked_floor()), but the side passes read heights.json `floor` (23.6, 619's) and
  kept one plan per lattice segment and storey, so 762's west and south were 619's slope and fence. Rule 3: spaces.drawn_floors() (the floor
  the game draws: `stand`, else `floor`; before the planes stage a lifted room's offset from found.json bake.levels; a bridge's deck from
  `fixed`) feeds the side passes; coarse_bodies.decks_of() splits rooms of one cell and storey whose floors stand DECK_APART (a wall's height,
  4.15) or more apart into decks, and segments, chains, runs, twins and the openings' corner joins key on (storey, deck). side_pieces lays a
  canopy at the platform heights.json gives now. 39 rooms stand on a deck over another (762, 17771, 18823...). Tests: test_side_compose Stacked.
- Cause 4: rooms drawn a storey over or under the land. Heights.json's story rows (`storey` off 0: a cave under a road, a room over a cliff)
  stand 4.6 off the land of their cell, which is not their floor; their kit walls and courses were stood on the land (99388 Thorny Cavern's
  cave wall, drawn on storey -1 under 5158 Old East Road, stood in that road's way north, so the kit laid nothing and its ford's way had no
  wall: the T8). Rule 4: spaces.off_land(rows); land_floors(..., off, keep=aloft) leaves them to the plates but a tree room (its canopy at its
  own platform), and a plate of the world's frame stands where the game draws it. The release composes after the story (story_rows(): the
  story's floors, not only the stamped rooms'), so the design check and the bake see the same land. The way through the cave wall is the kit's
  doorway (side_kits.decide() 'client' off the land), not a ford of the land.
- Cause 5: a filler stood on the course's line inside a bridge's approach beside the side (7014 A Natural Bridge over 7012, now on the land,
  beside the North Bruinen's bank 7011:south): the bridge clears it, the gap rule does not exempt an approach that does not cross the side: the
  T0. side_pieces.off_ways(): a filler moves across the band to where no way holds it. Test: test_side_pieces FillerBesideAWay.
- Cause 6: a tree room's side under a coarse wood body (17771 Up in the Canopy, 106802 Unstable Ground-level Boughs) was the wood's, not its
  canopy: side_compose keeps the canopy first. Test: test_side_compose Canopy.
- The 53 rooms that left the land were all bridges and decks (heights.json `fixed`, which the grid does not stamp): back on it at the deck's
  floor (drawn_floors(fixed)), as in the release.

## Handoff / resume

Accepted 2026-11-09: the user looked at the gallery's "Fixes to confirm" (room 762) and said "Gallery looks great".

Landed on main da4edd700 (checked 2026-11-09 by git log --grep; records pass). Needs the user's look or a verifier pass.

Updated: 2026-11-08 (Europe/Berlin), worker 2
Commit: feat/67-block3 (see git log, "FIX.411: stacked rooms"), needs the landing's bake (edge bake + land), no found refresh
Implemented: rules 2-6 above; tests
Design check (storage/tmp/landfloors, as worker 1: this branch's edge bake merged into main's edges, the side pass in Python with main's
found.json aloft; w2-final.txt): T0, T1, T3, T7, T8, T9 all 0 on the land and in frames. Land rooms with a closed side 5717 -> 6037 (320 join,
none leave). 87 of 94 tree rooms get leaves (main 37); 762's four sides are its canopy at 28.2.
Left (not this class): 1379 Up in a Tree and 18823 Atop the Dead Tree stand in a city's interface (nothing drawn beside a city, the user's
2026-11-05 rule); 9212 Rotten Branches, 17171 On a Flet, 22618 Up in a Tree are drawn smaller than their cell (kept at their MMapper cell,
FEAT.210's small rooms; their records are plate ones); 20942's one closed side is opened by closed_sides; 118070 Tree Top has no floor in
heights.json (MMapper z 2, the story holds no room for it).
Next action: land with the package's bake; the census after it (land aloft, the side ratchet).
