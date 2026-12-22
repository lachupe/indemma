---
id: "FIX.653"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.653 — A house's miniature draws walls only for the room the character stands in
## Goal and scope

The user, 2026-11-25, in A Dusty Hallway 6165 (mume:12365694, INDOORS, the Old East Road, space:a-musty-old-room: a found house of 6 rooms, front mume:6986401 south): "Miniature draws rooms only for the room the char is standing in. So if i go west, it draws walls for the western room, etc." The screenshot shows the current room with its walls and door; the house's other rooms (west, beside it) have no walls, only the floor and the roof slab.

Every room of a miniature is drawn whole (floor, walls, doors) whichever room the character stands in. If the camera hides walls to see inside, it does so by one rule for the whole miniature (a cutaway or fade), never by drawing only the current room. Find which code ties the walls to the current room (houses step 1 inside drawing, miniature layer culling, or the room-focus look) and fix it there.

## Acceptance

- In space:a-musty-old-room every room's walls are drawn from each of its rooms; the same in two other house miniatures and one non-house miniature.
- A rule test or smoke forbids drawing a miniature's walls by the current room.

## Validation

Pictures (CAPTURE_VIEWS=play,wide) at 6165 and at its west room 6164, before and after: the walls of both rooms in both pictures.

## Decisions and evidence

User screenshot 2026-11-25 on main d7ecbc633 (houses step 1 landed in s1125p). In the same picture the user also queued map-edit requests (gravel floor, the cottage south as one house hanging in a 2x2 room, a room to join the western instance); those stay in the map-edit inbox.

## Handoff / resume

Owner: Special Objects, after FIX.652. Code only on a branch from main; hand branch+SHA to the Coordinator.

2026-11-26 (worker, fix/batch-a; needs the bake's side pass): the house's walls are its kit walls under its building model, which the bake
lists in side_pieces.bin's header `inside_only` with the rooms they show from (MAPEDIT.971: from outside the model is the house). The bake
listed each wall with its side's own room alone (bake/side_small.py under_model(): the side's a/b rooms), so the client
(InsideOnly.shows()) drew a wall only while the body stood in that room: the user's "walls only for the room the char is standing in".
Fix at the source: each list is the whole building's rooms (side_small.whole_buildings(): the model rooms joined by any side between
two of them, side_pieces.run(); side_frames.inside_only() joins them across storeys and frames, side_small.union_rooms()). Rule tests:
tests/test_side_small.py InsideOnly (whole building, across storeys). Preview (--steps=sides on the shipped edge table):
storage/tmp/batcha-653a, 6165, 6164 and 6166 play+wide: every room's walls stand from each room. Seen and left open: 6168 (the
room with the hatch down) wears stone kit walls while the rest of the house is timber (one dressing per house, not this ticket).

2026-11-26 (worker, fix/batch-b2, second pass after the verifier): the house was drawn by two room-by-room rules, read from the
room words first (data/world/readings/places/a-musty-old-room-6986401.json: one forsaken building, oak-panelled front room,
timbered hallway, an oak-panelled caravanserai with antechamber and bedroom, a trapdoor to a storage cellar).
- Floors (the "green lid" east of 6164 and the grey middle rooms): PlaceFloor.terrain_of() drew an INDOORS room as a natural place
  unless its NAME was a built word, so A Dusty Hallway 6165 lay on FIELD (green) and At a Caravanserai 6167 / An Antechamber 6166 on
  MOUNTAINS (grey rock) while A Musty Old Room and A Cozy Bedroom were paved. Fix (decided by Fable, 2026-11-26, rule A' after the
  census below): a room of a space of a building family (house, tower, keep: PlaceFloor.BUILT_FAMILIES) is built when any room of the
  same space is built by the room rule; a house space none of whose rooms is built by name (Rotting Stump, Mossy Den, Under the Mound,
  a hornets' nest) keeps every room natural; caves and patches keep the room rule. The bake reads the same function
  (bake/steps/bake_facts.gd natural_places() now asks PlaceFloor.natural_terrain() per room). Words cot, grange, butchery added to
  place_floor.BUILT_NAME (Fable: Hunter's Cot, The Old Grange, Butchery are buildings).
- Walls (6168's stone kit against the timber rest): the materials layer gives a room with no wall words the nearest stated walls of its
  building, but only within one MMapper area; the bedroom and cellar are found rooms with an empty area, so they took the culture's
  stone kit. Fix (decided by Fable, 2026-11-26): an area-less room is of the first named area its walk meets, never a bridge between
  two named areas (tools/readings_materials.py). Layer: only this rule's delta applied (116 rooms; walls reached only through an area-less room stay off a room whose place reading states its masonry, so readings_places keeps its four rock rooms); NOTE the committed layer is 982
  rooms behind its own tool on main (drift from the 11-25 map rekey): a separate regeneration, not done here.
Census, main before -> branch after:
- floors: rooms of built-family spaces drawn natural 224 (82 spaces) -> 42 (35 spaces, all wholly natural shelters); spaces mixing built
  and natural floors 44 -> 0.
- walls: dressing changes from the materials delta 116 rooms; this house's built faces one dressing (timber) after.
The spaces A' paves whole (review list; a wrong one gets a hand exception, not a new rule): a-dirty-livingroom, a-dusty-entrance-hall,
a-musty-old-room, an-ancient-cellar, an-old-farmhouse, back-corridor, bag-end, black-stone-corridor, butchery, dark-entryway,
elysian-sanctum, filthy-entrance, freebooters-society, grand-hall-of-eriador, ground-floor-of-a-tower, guard-house, hall-of-heroes-2,
hidden-orkish-outpost, hidden-passage, inside-a-run-down-rejected-barn, inside-a-woodman-s-hut, inside-the-mindon,
inside-the-old-lodge, inside-the-shanty, mustering-grounds, northern-entrance-of-the-last-homely-home, old-pantry,
on-a-descending-staircase, passage, river-inn, root-cellar, ruined-crypt, ruins-of-a-keep, stone-guard-house, stone-hallway,
stone-walled-corridor-2, the-catacombs, the-circular-temple, the-dungeons-of-tharbad, the-entrance-hall-3, the-living-room,
the-main-room, the-prancing-pony, trapper-s-lodge, wooden-barn.
Guards: tests/place_floor_smoke.gd (house space built whole, den space natural, cave by room), tests/test_readings_materials.py
test_building_fill_without_an_area.
Left open (own class, not fixed here): the south-west cell (344,-85) is no room (the cellar 6169 was moved under the bedroom); a
miniature with a cellar keeps its own flat ground plate over its whole footprint box (LayoutLand.miniature_on_land() false,
LocalSpaceRoot.build_ground()), so the empty cell is a green slab without walls. The found footprint is the rooms' bounding box;
fix belongs to the footprint (only the cells its ground-storey rooms take) or to the plate. Side note from Fable: found-rule family
"house" on stumps, nests, graves and Under the Wagon is its own fault.
Pictures judged (preview --steps=edges,sides, storage/tmp/b2-653-p1/capture, before in storage/tmp/b2-653-base/capture): 6164, 6165,
6166, 6168 play+wide: every room paved (6165 planks), every built face timber, 6168 timber against the rest; the SW slab remains (above).
17922 (An Old Farmhouse) and 18106 (River Inn): paved floors, one dressing.
Gate (quick_gate plain, b806c633e): red on two tests that are red on the branch without this commit (checked by running them on the
branch head alone): architecture_smoke (upward_edge in room_exits.gd from FIX.659) and rules_build_smoke (portal models of
house-109988, house-1152, house-973 floating or on water); python: test_props_layer_fresh waits for the bake (room_words.json,
layout_hand.json inputs).

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Standing in 6164, the other rooms' walls now stand (the reported fault is gone). But the house is not drawn by one rule: the room east of 6164 shows a flat green lid while the middle rooms show floors, the south-west cell is a green slab with no walls on its outer sides, and 6168 wears stone walls against the timber rest.

Look at: 6164 overview and play-south: the green walled-off lid east of 6164, the wall-less green cell at the house's south-west corner, 6168's stone walls

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.653/6164-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.653/6164-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.653/6164-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.653/6164-close.png
