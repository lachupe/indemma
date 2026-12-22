---
id: "MAPEDIT.92"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.92"
owner: "unassigned"
closed: "2026-10-24"
---

# MAPEDIT.92 — Room 7658 A Washed-out Trail: arrival position ends in the river

## Request

Request (the user, 2026-10-24, with a screenshot; room 7658 "A Washed-out Trail", exits east and south): "Somehow this room got
cut so hard, that player position on arrival from eastern room ends up in the river. How could rooms core become this small? Or is it
players position?" The room's words: "The trail has been partly washed away. It's still passable, but don't get too close to the edge.
The trail goes east and south and the northwest edge has been completely washed down into the river far below." The screenshot: the room
is mostly river water; a straight-edged rock wall (an L, two sides) cuts the land; the player stands at the wall's foot in the water; the
trail and land are east of it.
Rooms / stable keys: 7658 `mume:7418484` (terrain SHALLOW, MMapper (424,-55,0)); east 7657 `mume:16470713` Trail to the Misty Mountains
(FIELD), south 7659.
Expected result: the trail above the river, the north-west edge a natural washed-out bank, not a straight wall; the player on the trail.

## Answer (evidence; fine grid of `storage/bake-runs/20261023-221933-release-world` and the shipped `data/world`)

Both, in the sense that the room is cut and the position is only where it should be: the player stands at the room's own middle
(plate centre (424.06, -55.06)), which is the bad place.
- The core is small by rule, not by a hand: `heights.json` 7658 `sides` CSFC (north and west cliffs), `inset` [3,2,2,3], `core`
  [6275,6278,1891,1894]: a cell is 8 points; a cliff side takes a band of 3, a slope 2, so the flat core is 3 x 3 points (6 x 6 units of
  the 16 x 16 cell). The words ("the northwest edge washed down") really make the north and west cliffs.
- The room is a room of water: its terrain SHALLOW is in `WATER_TERRAINS` (`tools/water_bake.py:45`, plated at water_bake.py:232;
  `bake/surface_recipe.py:11` class water), though the words say a trail (ROAD exits). `water.json` reach 2614, kind shallow, one room,
  9 points (the core), level 71.5 = the room's story floor.
- The land under it was let down and the sheet was not: the fine grid at the core is 71.5 at `04-fine_field.stamped`, 66.1 after
  `05-fine_field`, 64.2 after `07-planes.tiles` and to the end (shipped fine grid 63-65); the reach stays at 71.5
  (`tools/planes_faces_stage.py:416-421` writes the plate's `water` from the reach level; `bake/planes_region.py:315` holds a
  water room at that level). So a 3 x 3 point sheet hangs 7 units over the land at the trail's old floor, and its north and west sides are
  the planes stage's cliff faces on the cell's line: the straight L wall. Standing at the middle is standing in 7 units of water.
- Which stage lowers the land: the fine-field surface (-5.4) then the planes tiles (-1.9); I did not isolate the line (the river
  below is 62-64 at 6256-6270, 10 points west). The check that exists runs the other way
  (`planes_faces_stage.py:478-490` `water_rooms_bed_over_their_water`: bed over the water, which is empty here); nothing checks a bed far
  under its sheet.
- Same class as MAPEDIT.91's 8343 (see "Cause of the terrain break" there): the room's number (floor/level) from the graph, the
  land solved separately, a drop between them with a rock face. 8343 is a held floor plate over a valley, 7658 a held water level over a canyon.
  Also listed with sheet over land of 7 units (a bbox mean, unchecked): reaches of 8197 River (7.2) and 8198 River (4.4).

## Proposed fix at the source (not applied; bake and src are not edited on this branch)

One rule in `tools/planes_faces_stage.py` after the tiles (where `plates[rid]["water"]` and `dry_over` are made): a room of water
whose bed at its middle lies more than its kind's depth (SHALLOW about 1 unit) under its reach's level takes the reach down to bed + depth
(or, for a reach that is only that room and whose words say trail/road, is not a room of water: the land keeps the floor as a trail); the
same check goes into `height_invariants` as the converse of `water_rooms_bed_over_their_water`. Together with MAPEDIT.91's rule (a), a
contract "no room's flat stands over a drop of more than N units on two sides" would catch both classes.

## Edit and acceptance

Batch / shared handoff: with MAPEDIT.91 (branch mapedit/91-animal-pen).
Map identity: adra-2026-09-20-9c10a6c6.xml
Edit / owned layer entries: none. Not fixed by hand: it is not a layout fix (the room stands where it should, the trail's cell is
right; the broken parts are the land and the water level the bake solves), and a hand statement of the water's level or of the
room as land would be a per-room patch of a source bug.
Undo: nothing to undo.
Dependencies / unresolved choices: the source fix above (the mountain session owns bake); the coordinator's go.

## Result and handoff

Geometry acceptance: not fixed; the cause is found.
Focused checks / batch quick gate: none for this ticket (no edit).
Found refresh: not needed.
Visual acceptance: not inspected (no capture taken).
Status / next action / blockers: needs the bake-side fix; then a bake and the user's look at 7658 from 7657.

Fix at the source: FIX.267 (a step between two water bodies is a fall; --verify fails on a room drawn a storey under its level by another body's water), branch fix/bake-plates-reaches.

The straight L wall: FIX.268 (branch fix/cliff-lines): the river's closing no longer joins the strip between 7658's pool and the river below it;
the pool keeps a bank falling to the river over 3-4 points.

**2026-10-24 audit:** fixed by FIX.267 (release fc60ff994); the straight bank is FIX.268's.

**2026-10-24:** done, closed without a look (the user, 2026-10-24: "If the 20 closed are really simple moves - just close them"); a plain move/instance/squeeze/size, built and on main. The arrival on the trail is FIX.267's (release fc60ff994); the straight bank's look goes with FIX.268's review (docs/tasks/review/REVIEW-LIST.md).
