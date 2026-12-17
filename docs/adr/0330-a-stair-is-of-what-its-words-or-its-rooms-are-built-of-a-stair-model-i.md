# 0330 — A stair is of what its words or its rooms are built of; a stair model is the way itself
Status: accepted
Date: 2026-12-11   Decided by: the user (asked in the session, recommended options)
Tags: ways, models, bake   Tickets: MAPEDIT.1430, MAPEDIT.1433

## The user's words
> I thought we rendered a metal stair

(MAPEDIT.1430, in 5615 On a Landing; the answer to the question back: "Carved stone": the stair 5614-5615-5625 is a stone
spiral as the room text says, "carved from the bone of the hills"; the iron spiral stays in 5613/5619.)

> there is a winding stair up and also this pathway saying winding stair

(MAPEDIT.1433, in 5613 Underground Crypt; the answer: "5619 over 5613": the Narrow Winding Stair 5619 straight above
5613 so the iron spiral is the way up; one stair, no stone side passage. This reverses the "two cells off" of
MAPEDIT.1179, 2026-12-08.)

## Context
The bell-tower stair of the east temple was drawn in wood: RoomWays.material_for() made every indoor stair whose one
chosen sentence named no material wood, and never read the rooms' stated walls (hewn rock). In the crypt the way up to
5619 was a stone side passage while a floor gem stood the iron spiral model beside it: two stairs for one way.

## Decision
- A way's material is, first, the material the sentences naming its kind say (wood, stone, iron: the material word
  nearest the kind's word, from any sentence of either room naming that kind, not only the best placed one); else what
  its rooms are built of (walls of stone or rock, or a stone masonry: stone; timber: wood); only then the terrain's
  default. One derive, the same from both ends (RoomWays.derive()).
- A model that stands in for a way (an imported piece with a `way`) is drawn as that way, picked by its kind and
  material; no floor gem stands such a model as a second stair beside the way (tests/test_gems.py).
- The Narrow Winding Stair 5619 stands over the Underground Crypt 5613 (hand line east-temple-iron-stair).

## Why
The room's words are the spec: "carved from the bone of the hills", "A narrow cast-iron stair winds around an iron
pole". A stair is part of the building it climbs through.

## Consequences
Indoor stairs in rooms of stone or rock walls (stated or read) bake stone, timber rooms wood; stairs whose words say
iron bake iron and draw the iron spiral model where one is installed. 5619's way up to 5620 (its trapdoor) no longer
stands over 5619's own cell: 5620 stays where the Dark Hallway 5621 puts it, the cell over 5613 being the Domed
Chamber's; open, see MAPEDIT.1433's Handoff.

## Sources
MAPEDIT.1430, MAPEDIT.1433; tools/found_gd/ways/room_ways.gd; data/props/ways.json; tools/place_by_hand/east_temple_iron_stair.json;
`<storage>/temple-deep-1211/job-e-notes.md`.
