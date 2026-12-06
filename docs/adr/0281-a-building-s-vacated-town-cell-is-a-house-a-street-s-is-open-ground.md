# 0281 — A building's vacated town cell is a house; a street's is open ground
Status: accepted
Date: 2026-12-06   Decided by: the user
Tags: layout, land, map-edits   Tickets: FIX.962, FIX.565

## The user's words
> It used to be a town house, just placed here

> Also find out why the house west of pony inn is not built

> Yes, town house

> Yes, that rule

(2026-12-06, on the empty cell west of the Prancing Pony in Bree, then on the rule put to them: "a cell vacated inside a town by a room
of a building stands as a closed town house, and a cell left by a street or open ground stays open ground; that brings back Bree's house
and keeps Tharbad as you asked.")

## Context
The Game Room (117612) stands on MMapper's grid at cell 242 -109, west of the Prancing Pony. A hand line (FIX.117 (a)) draws it inside
the inn, east of that cell, in Bree's own frame. Under ADR 0187, extended to every frame by FIX.565, a cell a room left for a place its own
frame draws elsewhere is the frame's open ground. So the cell stood empty between the inn, A Hillside Burrow and two streets, walled in by the
town-edge hedges its neighbours raised against it. Before ADR 0187 it stood as a closed town house.

The cases ADR 0187 and FIX.565 answered were all streets: Cobblestone Street (110560, Grey Havens), The Old Tower Street (11545) and
Outside the South Gate (11602) in Tharbad (MAPEDIT.825, 921: "remove this fake house west", "without a fake building to the east").

## Decision
- In a town, a cell left on MMapper's grid by a room of a building (terrain INDOORS) that its own frame draws elsewhere is a hole:
  a closed town house stands there (SpaceNesting.holes(), building_moved_within()), in the world and in every space alike.
- A cell left by a street or any other open room moved within its frame stays the frame's open ground (ADR 0187, FIX.565).
- Unchanged: a room taken into an instance leaves its house's closed box in a town; a house drawn as a model (FEAT.271,
  house_model()) leaves land at its rooms' cells; a hole needs a town (two flanks of town terrain or a footprint, Settlement.settled(),
  not under its frame's ground), as before.

## Why
A building's room is a house of the town wherever its inside is drawn; the cell it stood in is part of the town's built row, and open
ground there reads as a gap or a pit (FIX.962). A street moved elsewhere leaves nothing to stand for: a box there is a fake house.

## Consequences
- Refines [0187](0187-a-moved-room-leaves-no-trace-at-its-old-cell.md) and FIX.565 for rooms of buildings; neither is superseded.
- The registry row `frame.vacated_cell` names holes() as its owner. tests/moved_room_no_trace_smoke.gd and tests/local_spaces_smoke.gd
  check the rule: every hole is a cell a room of another frame left, or one a building's room its frame moved left; a moved street's never.
- A bake carries it: the edge table's sides beside such a cell (a town edge or a building's wall) and the census band
  stand_in_mass_off_floor are read on the next package's bake.

## Sources
FIX.962; FIX.565; MAPEDIT.825, 921; FIX.732; src/shared/map/space_nesting.gd (holes(), building_moved_within()); tools/place_by_hand/prancing_pony.json.
