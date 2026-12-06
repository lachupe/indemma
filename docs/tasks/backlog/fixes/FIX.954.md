---
id: "FIX.954"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Blue Mountains"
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
