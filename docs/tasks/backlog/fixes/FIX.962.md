---
id: "FIX.962"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "fix/962-bree-hollow"
---

# FIX.962 — Bree: an open stepped hollow with a dark blue floor north of Old East Road 117089, by the Prancing Pony (roofed rooms of space:bree drawn without lid or walls)
## Goal and scope

The user, 2026-12-06 (verbatim): "Erm, on a screenshot, there is a cave like north west from the pony inn in bree, wtf is that? In open, kind of?"
Picture: <storage>/guide-final/laptop/views/p1-bree.png (laptop capture, main + feat/guide-shell-442, view p1-bree: 117089 orbit, pitch 0.8, size 21). At the top middle, inside a hedge, grey stepped terraces go down to a flat dark blue floor, open to the sky, west of the Prancing Pony's half-timbered front.

Fact and owner: to look up first (tools/facts.py who): a roofed room's lid (house.model_stands / MapBuildings.key_of()) or the space's floor (space:bree, family "patch", floor_by "cells").

## Acceptance

- No roofed room of space:bree stands open to the sky: each has its lid or building, and its floor its own material (no dark blue sheet).
- The cause removed for every room of its kind, not this pair alone.

## Validation

A probe of the window at 117089: which nodes draw the hollow (their builder) and the rooms they belong to; the same capture after the fix.

## Decisions and evidence

- Rooms under the hollow (edges.json.gz, the baked world of nb1206r): 117612 Game Room [242.5, -109.5, w 0.4, h 1.0, storey 0, floor 0.0, scale 0.667, roofed, INDOORS] directly north of 117089 (242, -110), and 117692 A Hillside Burrow [241.5, -108.5, floor 4.8, roofed, INDOORS] beside it. Both are in space:bree (hand space, display portal, family patch, floor_by cells, front 117063 west).
- Neighbours: the inn's rooms 117079, 117610, 117611 (243-244, -109..-108), Hill Road 117663-117666 (west), Bree-hill 117672.
- Not yet known: which builder draws the terraces and the blue sheet. Leading guesses, to check in this order: (1) 117612, narrow (0.4) and scaled 0.667 against the inn's rooms, falls out of the Pony's building group (MapBuildings.key_of(): HEIGHT_TOLERANCE or the frame test) and so gets no lid, its floor sunk below the road with the land stepping down to it; (2) 117692 is a smial (Settlements.is_smial) whose hill is not drawn in a patch space.

### The cause: hobbit homes drawn as natural caves (laptop, 2026-12-06)

The user, 2026-12-06, on the first finding below: "It used to be a town house, just placed here. The actual thing i complained
about was one more NORTH of this vacant place - it was a cave lookin gthing". That room is 117692 A Hillside Burrow
(MMapper 242 -108, floor 4.8, INDOORS, no wall kit; its words: "Halfway formed as a hobbit hole, with one and a half wall built
from leftover planks and timber").

The cave shell draws it (SideDraw/CaveShellDraw/Shell_0 over its row, y 4.1..8.7; Bree's frame land holds SHELL points there, so no
land covers it), carved as natural rock in the open hillside. The owner of that choice is MasonryRule.drawer()
(src/shared/map/masonry_rule.gd, fact `room.masonry`; the bake reads its record, found.json `facts.masonry`, through
bake/masonry.py): an INDOORS room with no kit is the shell's where its name matches `masonry_rule.INDOOR_CAVE`
(data/vocab/room_words.json), and that list holds `burrows?` and `hole`. So every hobbit's hole or burrow is carved as a cave.
117697 Cosy Hobbit Hole, two cells north, is the same (natural); 117696, 117699 and the rest of the hill's homes are built.

The class, counted on found.json: 16 INDOORS rooms named hole or burrow whose words say hobbit are drawn by the cave shell,
12 in the Shire (2205-2207, 2262, 2430, 2546, 2625, 2777-2780, 3305), 3 in Bree (117659, 117692, 117697), 1 other (103074). A hobbit's
hole is a dwelling dug into a hill (a smial: SmialModel, Settlements), not rock nobody cut. The fix is MasonryRule's: a hobbit's
home goes to its builder (the smial path), whatever its name's cave word, with a check that no room whose words say hobbit is
the shell's. Then a found refresh and a bake (the shell's record and the frame land's SHELL points change).

### First probe of the window at 117089: the vacant cell south of it (not the complaint)

Both first guesses were wrong. 117612 is in the Pony's building (MapBuildings.key_of() = 117079, with 117610, 117611, 117079,
117080) and stands under the inn's shell model (Space_space_the-prancing-pony/Shell, Prancing_Pony_Inn.glb, window x 8..40,
z -26..-8).

The vacant cell is x 241.5..242.5, y -109.5..-108.5 of space:bree (window x -8..8, z -24..-8), which holds no room: it is
the Game Room's own MMapper cell (data/map/rooms/117.txt: 117612 `coord 242 -109 0`). The hand line FIX.117 (a)
(layout_hand.json, mume:15949170, tools/place_by_hand/prancing_pony.json) moved the Game Room into the inn's frame at 0.6 of a
cell, east of it, so the cell was vacated. By ADR 0187 (frame.vacated_cell, SpaceNesting.left_for_another_frame()) a cell a
room left for a place its frame draws elsewhere is the frame's open ground. So nothing builds a house there, and what stands
in it is:
- the frame's land (InstanceSurround/Body/FrameLand/Land, bake/frame_land.py `frame.land_height`): the floors of the rooms
  around it spread into the cell point by point (8 a cell), 1.2 from Hill Road 117663 and 0.3/0.2 from the road, meeting on a
  diagonal staircase of 0.9 drops. FrameLand draws each point as a flat top in the soil's colour with a clay riser
  (FAMILY_DEFAULT) at every step over STEP_MIN: the grey terraces with brown risers in the picture;
- walls on every side: the town-edge hedge on 117089's north side and on 117663's east side (both `town_edge: true`, since the
  cell beyond them is empty), 117692's rock face on the north, the inn's model on the east. Together they make an open pit;
- a bank side piece over the cell (SideDraw/Tile_247_0_60_-28/Side_bank, y -0.8..1.7).

Not settled: which material gives the flat 0.2..0.3 part its dark blue. The world's land and water draw nothing there (no node
of the world's crosses the cell). The candidates are the frame land's ground material over its flat points and the inn
space's ShellGround (y 0.03, x 8..40). A GPU capture with those two tinted would tell; none was run, to keep the laptop's
slots free for the bake coordinator's gates.

The user, on this cell: "It used to be a town house, just placed here", then: "Also find out why the house west of pony inn is not
built". Why: SpaceNesting.holes() draws a closed building only at a cell whose room left for a frame drawn elsewhere
(left_for_another_frame()). The Game Room is a room of space:the-prancing-pony, whose parent is space:bree, so the inn is drawn
inside Bree's own frame, and ADR 0187 (the user, 2026-11-30: "The room was moved, why should there be anything at all?") makes the
cell the frame's open ground. Before ADR 0187 the cell stood as a closed town house. A house there again needs the user's rule for a
cell vacated inside a town and walled by buildings and streets (a new ADR over 0187's town case), not a hand patch.

## Handoff / resume

Updated: 2026-12-06 (laptop)
Commit: none (worktree mume3d-lap-bree, branch fix/962-bree-hollow)
Implemented: (1) MasonryRule.indoor_cave(): a kitless indoor room named a cave is the shell's only where its words do not make it a
hobbit's home (smial.HOME_WORDS); tools/world_caves_spec.py reads the same two word lists. (2) ADR 0281 (the user: "Yes, town house",
"Yes, that rule"): SpaceNesting.building_moved_within(): a building's (INDOORS) room its own frame draws off its MMapper cell leaves a
town house there (holes()), a moved street still leaves open ground; registry row frame.vacated_cell owned by holes().
Validation: tests/masonry_rule_smoke.gd ok (57 checks), tests/moved_room_no_trace_smoke.gd ok (14), python tests
test_world_caves_spec, test_open_land_cave_kits, test_masonry_drawn ok. Not run: quick_gate, tests/local_spaces_smoke.gd (map tier).
Next action: commit, quick_gate, handover_check, PLEASE LAND into a package with a found refresh and a bake (the shell's record, the
frame land's SHELL points and the edge table's sides beside the Bree cell change); then pictures of 117692, 117697 and the cell
242 -109, and the census band stand_in_mass_off_floor
Blockers / unverified: no picture after the fix; how many new town houses ADR 0281 adds across the map is unmeasured until the bake
