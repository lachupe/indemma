---
id: "FIX.954"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "38313d4a5dc6 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10, test-only: python3 tools/verify_tickets.py prove FIX.954 (no pictures)"
prove_by: "front_stairs_smoke,side_one_drawer_smoke,test_cave_shell.py,test_cave_shell_census.py,test_cave_shell_ways.py,test_way_supports.py,way_mouth_smoke,way_records_smoke"
---

# FIX.954 — Straight edges at cave ways and walls: 119854 square slope plate with loose cubes, 113650 upright board by a straight hole, 99388 rectangular window in the rock
## Goal and scope

Seen in the development pictures of wide16bake (storage `verify/new-1205c`, FIX.926/924 and FIX.942 sheets) while judging those tickets on the whole room, 2026-12-06. The Coordinator: "Fix the cause in the shell so no cut can be straight." Nothing in a cave stands on a straight line (the user's rule: no straight lines in nature).

What the pictures show, and what draws each (read from the records of bc898b161 and the code):

1. 119854 Very Steep Passage, way down (way `slope`, placed_by shell, shell_cut): a flat square dark plate on the cave floor with cube stones on and round it. The shell cuts and lines a round opening (bake/cave_shell/ways.py opening_field(), lining()); the game then lays the slope's own piece over it, the scree ramp stretched to the 2.4 x 3.4 footprint or the bare wedge (src/runtime/rooms/room_ways_builder.gd, "slope"), and WayMouth's rim stones (src/runtime/rooms/way_mouth.gd opening()). Two drawers of one opening: the shell's round hole and a square piece over it.
2. 113650 Hidden Storage Cavern, way down (way `hole`, way_door true, placed_by shell, shell_cut): an upright plain board (the way's door leaf) beside a hole with a straight edge. Same two drawers, plus a leaf hung on a hole whose words are a stream's crack.
3. 99388 Thorny Cavern (orbit 180): a rectangular window in the rock wall showing the water room south of it. 99390 (SHALLOW) is a built room of the storey; the shell's field is cut by every built room's own rectangle (bake/cave_shell/field.py cut_into(): `max(d, -rounded_rect(..., 0.01))`, and mesh.off_built()), so the rock ends on that rectangle's straight sides.

Fact and owner: way.mouth (src/runtime/rooms/way_mouth.gd) for 1 and 2; shell.way_clear / the shell's field (bake/cave_shell/field.py) for 3. Check both with `tools/facts.py who` before the change.

## Acceptance

- A way's opening in a cave the shell cut has one drawer: no square piece, plate or straight edge lies over the shell's round opening.
- Where the shell rock meets a built room, the rock's edge follows a natural line, not the built room's rectangle.
- The whole room is judged in a picture of each of the three rooms.

## Validation

Python tests of bake/cave_shell; quick_gate; a whole-map shell dry run with tools/cave_shell_census.py against main.

## Decisions and evidence

The three are not one cause; 1 and 2 are the game's way pieces over a shell opening, 3 is the shell's field against built rooms.

Facts (tools/facts.py who, 2026-12-06): way.mouth is owned by src/runtime/rooms/way_mouth.gd:opening, and room_ways_builder.gd reads it, so 1 and 2 change in its owner: one drawer per way end. The shell's clip by built rooms has no row yet; a new row goes in with the change.
99388's frame (space:thorny-cavern, edge table of bc898b161) has two rooms: 99388 CAVERN under rock, and 99390 SHALLOW, sky `open`, a lake. rooms.built_on() takes every non-shell room of the storey as built, so an open natural room is clipped as if it were a building's walls. That is the root of 3: "built" has to mean kit-built, and an open natural room beside the rock needs a natural mouth.
Taken in with this ticket (the Coordinator, 2026-12-06, from <storage>/fable-review-1206/FINDINGS.md):
- F09: tests/test_way_supports.py skips "every way stands inside its room" whenever 98609 up fails (a pinned id, a loosened check). The skip goes; the check passes or fails.
- F02: arrow_boxes() (ARROW_HOLLOW 2.0) is carved after the ribs, so ribs lose the last word. Probe over the 602 frames of bc898b161 (scratch ribprobe.py): 21 arrow boxes reach a rib, 9 open it (field < 0 on the rib's line): 13975/13976 private tomb (hidden), 8144, 7466, 115134, 60210, 6888 (hidden), 109704, 38167. Each arrow stands 1.05 to 1.95 from its rib's line, inside its room (RIB_HALF 0.8). The fix: ribs and built rooms after the arrows, the clear distance read from the rim's own reach (one constant), a rule test that a rib beside an arrow still closes, then the whole-map census for arrow_buried 0. Decided by the Coordinator, 2026-12-06 (B): every arrow is placed where the room's open floor already is (WayRules' arrow_off), and ARROW_HOLLOW and arrow_boxes() are deleted. Reason: A (no hollow round a hidden way's arrow) leaves a found hidden way's arrow in rock, the buried-arrow bug back for hidden ways, since the shell opens no patch round ways up and down (secrets.py: level exits only). B is its own slice after the three cuts; until then the order fix (ribs and built rooms after the arrows) closes the 9 ribs.
The Coordinator, 2026-12-06: take all three; branch from main after nb1206b (the new bake) lands.

## Handoff / resume

Updated: 2026-12-06
Commit: none
Implemented: nothing yet
Validation: none
Next action: after nb1206b lands, a fresh branch from main; 3 first (what built_on() takes as built), then the one drawer of a way end, F09, F02's order fix; then slice B (arrows on the open floor).
Blockers / unverified: whether 113650's door leaf is right by the map's door flag.

Read 2026-12-06 (game code, main 530f98387):
- 113650's upright board is the hatch over a way down with a door (src/runtime/rooms/room_exits.gd, the Hatch_ node): with no lid of its own (WayLid.lid_of() empty, counted WayLid.UNBAKED) the game draws two rails and a flat box leaf of the opening's rectangle (RoomWays.hatch()), hinged, standing open in the pictures (doors_open). A second, straight-edged drawer of the opening beside the shell's round one, and a code fallback beside the lid models (way.lid, owner room_ways.gd:hatch).
- 119854's plate is the slope's piece (room_ways_builder.gd shape(), "slope": the scree ramp stretched to the footprint, else the bare wedge) over the shell's round opening; WayMouth.opening() already draws no second well where the shell cut it (RoomLayout.baked()), but the kind's own piece still stands there.

### Slice 1 read (2026-12-06, Blue Mountains, main 0eea4c74d9)

3 is not the field's cut alone. In the edge table of 0eea4c74d9, 99390 is a non-shell room with a numenorean kit whose kit facts say `roofed: false`, frame letters `-k--`. Its north side faces 99388 and keeps the default letter `k`, so rooms.kit_walls() says its kit walls that side. The shell then leaves its own wall out along the whole shared side (field.openings(), mesh.OPEN_NEAR), stands no jamb (kit_closes()), and cuts cap, rim and bed off the room's rectangle (mesh.in_built()). The side stage decided something else for the same side: sides.json `99388:south|99390:north` is a `shore` enclosure with a 2.0 ford gap (low reeds), not a wall. Nothing tall stands there, so the picture shows a 16-unit window with upright cut ends.

Two deciders of what stands on a built room's side: the frame letter (side_frames KIT default) that the shell reads, and the side stage's enclosure that the game draws. The cave shell runs after side_pieces.after_planes (tools/world_bake.py planes_stage), so it can read the side stage's own answer.

Census over the frames of 0eea4c74d9 (scratch opencensus.py): non-shell rooms sharing a side with a shell room, by kit facts: 488 roofed with a kit, 98 roofed without one, 51 open (27 with a kit, 24 without), 45 with no kit facts (forest, water, hills; 102618 and 752 caverns).

### Slice 1 (2026-12-06, Blue Mountains): the shell beside open rooms, decided by Fable

Decision and reasons: <storage>/advice-2026-12-06/fix954-open-rooms.md (Fable, adviser and decider; the Coordinator: "Go with slice 1 as Fable decided"). In the cave's own frame the game draws no side piece on a way edge with a shell room (SidePieces.shell_gap()), so the kit wall the shell expected from a frame letter never stood (468 way edges map-wide); at the open lake 99390 that showed as the window.
- To the shell a room is built when the shell does not draw it, it is no void, and something is over it (Room.covered: the frame row's sky, RoomSky.sky_of()). A room under the open sky is open: rooms.end_of() answers room, open or out, the one owner (facts row shell.side_end).
- rooms.kit_walls(), field.kit_closes() and Room.sides are deleted: the shell stands its face on every way side into a built room, whatever its kit (about 320 sides). Ruined kits under the open sky get no closing.
- Toward an open room: no rectangle clip (built_on() no longer holds it); the chamber keeps its own wandering wall before the line (a rib-style keep at the bent points); a way is a round mouth reaching MOUTH_REACH (MASSIF_GROW + EDGE_OUT, now field.py's) past the side; no high wall across it inside the open room; floor and roof ease to the open room's floor over OPEN_LEVEL.
- Game: SidePieces.drawer_of() answers "shell" where shell_edge() holds in the room's frame; RoomBuild.drawn_by_bake() is true there (shell_drawn()). side_one_drawer_smoke guards it, with 99388 among its places.
- Not done here: Fable's census classes straight_edge and mouth_shut (whole-map, after the bake); the follow-up ticket for the side stage's lost built face (Fable's "Follow-up ticket").
Rule tests: tests/test_cave_shell.py test_a_room_under_the_sky_is_no_built_room_and_a_way_into_it_ends_open, test_the_rock_ends_on_its_own_edge_toward_a_room_under_the_sky_with_the_way_a_mouth, test_the_shell_closes_a_side_into_a_built_room_up_to_its_ceiling_whatever_its_kit; tests/test_cave_shell_census.py over_jamb whatever the kit.
Next action: side_one_drawer_smoke, then development pictures (99388, 112397, 7906, 7871/7870) in a trial, then the gate; then slices A (one drawer per way end) and B (ways seated, arrows on open floor), decided by Fable in the same file's Addendum.

### Slice A (2026-12-06, Blue Mountains): one drawer per way end, decided by Fable (same file, Addendum A)
- ways.cut_shafts() opens every triangle with a corner in an opening and draws each corner the new edge runs through onto the opening's outline (opening_field() = 0): the floor, rim, cap and bed round a shaft end on the opening's own round line, never the grid (119854's straight plate edge). The lining starts on the same line (LINING_OUT deleted).
- The rim's stones are the shell's: formations.rim_stones() lays a kind of its own (`rim_stones`, the stones' shape in the game) just outside each cut opening (RIM_OUT), none within MOUTH_SECTOR of the way's mouth, none for a hidden way; the game keeps them by a way (CaveFormationDraw), where it drops every other formation.
- The game at a shell-cut end (RoomWays.shell_cut(), the one predicate; RoomLayout.baked() deleted): WayMouth.opening() draws nothing (no well, kerb or stones), round_opening() is the finish alone; a natural slope lays no ramp or wedge (WayMouth.lays_piece()); a door with no baked lid gets no stand-in hatch (WayMouth.stand_in_lid(): 113650's board); RoomWays.hatch() sizes a lid to the shell's hole (the record's opening, OPENING_MARGIN past).
- Facts way.mouth, way.lid, shell.way_clear reworded.
- Not done here: the bake's door look giving a shell room's vertical door a lid of rock (Fable: closes the gap where the stand-in goes); the stand-in's deletion for every room (follow-up ticket); the census class for floor edges at a way on grid lines (the unit test test_an_openings_edge_is_its_own_round_line_never_the_grids guards it on made-up maps).
Rule tests: tests/test_cave_shell_ways.py test_an_openings_edge_is_its_own_round_line_never_the_grids, test_the_rims_stones_stand_outside_the_opening_and_off_the_ways_mouth; tests/way_mouth_smoke.gd shell_checks.

### Slice B (2026-12-06, Blue Mountains): ways seated on open floor, decided by Fable (Addendum B); replaces the F02 order fix
- ways.seat() replaces seat_ups(): every way of a shell room, up and down, hidden and seat_only too, is clear where its spot stands SEAT_CLEAR deep and its mouth (way_records.arrow_spot(), where its arrow lies) mouth_clear() deep (mesh.FOOT_LEAN, the wall's lean at its foot, plus ARROW_HALF) inside its own room; else it moves toward the deeper hollow up to SEAT_MOST, then leans back to its support. A way up with a linked way down over it is one column: the down end's mouth is read in its own storey's field, and the down end follows. step.frame_prep() builds every storey's field first and seats once.
- Deleted: ARROW_HOLLOW, arrow_boxes(), StoreyField.arrows and its cut: the field no longer answers to ways, so the nine ribs F02 found opened by arrow boxes close again (test_the_rock_does_not_answer_to_a_way). The interim order fix is not made (Fable: not worth it with B in the same branch).
- shell.way_clear reworded; its forbid takes ARROW_HOLLOW, arrow_boxes and seat_ups.
Rule tests: tests/test_cave_shell_ways.py WaysSeatedOnOpenFloor (mouth against the side, up and down, hidden, linked; the field the same with and without the way), the linked pair test.
Whole-map proof after the bake: tools/vertical_ways_census.py arrow_buried 0 (ratchet), opening_off_plate and piece_into_neighbour watched (ways down move for the first time).
- The seat searches the nearest clear point (nearest_clear(): rings SEAT_STEP apart out to SEAT_MOST, SEAT_RAYS each) instead of following the gradient, which could leave the room; a linked pair's spot is one local `at` read in each room's own frame (115782 had its mouth read in the wrong room's frame). Fresh-bake measure: 0 arrows in rock of 1232 ways; 429 ways moved (283 up, 146 down).
- Trial bake (preview, 2026-12-06): first run stopped on 3 loose edges at open-room mouths (walls_high's gap drops whole quads, its last column up to a wall step past the open room); declared() now grows an open room a mouth opens into like a cut box. Second run passed; captures 99388, 112397, 7906, 7871, 113650, 119854, 113335, 118674 judged good.

### Slice B, the package's post-bake red (2026-12-06, Blue Mountains; Fable's addenda C and D)
- nb1206r's census found arrow_buried 71 (ceiling 0); the fresh measure had counted arrows outside the hollow, not the census's rule (an upward face of the floor, rim or cap over the arrow under floor + 6). Four causes, each fixed where it was made:
  - the wall's head leans up to HEAD_LEAN (1.9) into a natural cave and the rim runs out from it: mesh.lean_off_arrows() bounds every wall point's push to its distance from the nearest arrow less ARROW_HALF (Fable, addendum C: the mesh answers, never the field; mouth_clear() stays FOOT_LEAN + ARROW_HALF);
  - a way into a hand's space keeps its spot (keep_spot) and was never seated: the seat now sets its arrow alone on the nearest clear point of its own room (ways.place_arrow(), way_records.set_arrow(); Fable, addendum D: keep_spot pins `at` only). The game reads the record's arrow point as the way's mouth (WayRecords.decode() turns `arrow_off` into the way's frame, RoomWays.mouth()). Largest arrow move 3.5 (14864 A Dark Pit); none over 4.0;
  - cut_shafts() drew the rim's and the cap's corners onto a way down's outline at the floor, dragging the wall-top band across the hollow: only the floor, bed, ceiling and dark are drawn onto it (PULLED_PARTS); a triangle any point of which reaches into an opening goes (reaches_in());
  - the ground rose toward the wall under an arrow pushed to the room's edge: stands_flat() keeps the ground level round every arrow, as under its footprint.
- Proof on rebuilt meshes, whole map (every shell frame, the census's own test): buried 0, frames with loose edges 0. Python suite of the shell and the ways green; way_records_smoke, front_stairs_smoke, way_mouth_smoke green.

### Landed (2026-12-09, Blue Mountains)

Landed in package nb1206r (release bake 2e670dae9e, 2026-12-06): caves/straight-cuts-1206b @ 62a98e8a9e with slices 1, A and B and the post-bake fixes. Measured on main 0053671c19 over the world of 2026-12-09: `python3 -m bake.tools.vertical_ways_census` arrow_buried 0, opening_off_plate 121. The three rooms' pictures (119854, 113650, 99388) are the shots' to judge. Left as follow-ups, not part of this acceptance: a rock lid over a shell room's vertical door, and removing the stand-in for every room.
Next action: shots and the picture verifier.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (38313d4a5d 2026-12-09 FIX.954 and FIX.960: landed in nb1206r, proved on today's world); not re-verified by picture.
