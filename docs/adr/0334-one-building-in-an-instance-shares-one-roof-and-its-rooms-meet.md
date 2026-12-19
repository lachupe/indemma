# 0334 — One building in an instance shares one roof, and its rooms meet
Status: accepted, revised in part by 0434
Date: 2026-12-11   Decided by: the user (requests at the east priest's temple; rules drawn by the coordinator from their words)
Tags: rooms, roofs, instances, layout   Tickets: MAPEDIT.1427, MAPEDIT.1437, MAPEDIT.1438, MAPEDIT.1428

## The user's words
> why is this an extra room? It should be in the same space as rooms north

> if we make this room smaller, there is no need to leave the gap to the room to the east

> and PLEASE remove the archway standing at the side. It is either an archweay in the WALL to the south as the doorway or it is gone

> this image on the ceiling is twisted

> that everything looks like a house? Do we need roof kits or something? Domes?

## Context
Inside the portal instance of the Last Bridge Fortress and the east priest's temple the rooms were drawn as a village of
separate hipped roofs on a flat plain: rooms with no hand scale got a height of the square root of their area (half-cell
rooms became lower houses), buildings were joined only by exits (5704, its back "choked by debris", stood apart), a room
drawn narrower than its cell kept a gap to its neighbour, and an arch in that gap stood free. Ceiling pictures were laid
as one tile per world cell, so a dome sat off its room.

## Decision
- Inside an instance a room stands at full height unless a hand gives its scale (MapLayout.scale_of(); the world and
  miniatures keep the square-root rule).
- Inside an instance, roofed rooms side by side are one building under one roof, with or without an exit between them
  (MapBuildings.joined()); the world keeps its party-wall rule for houses in a row.
  Revised by 0434 (2026-12-19): only in an instance whose space line a hand marks `one_roof` (this temple's); elsewhere
  touching rooms are separate buildings.
- Indoor rooms on neighbouring cells of one storey meet: the room whose side lies on the cell line grows to the narrowed
  one, never over a third room or off its cell (RoomPositions.meet_neighbours()).
- A ceiling picture that is a scene (a dome, a painting) is laid once over its room, centred and turned with it; only
  entries marked `repeat` (painted skies, tracery) tile.

## Why
The user's words: a room of the temple is "in the same space as rooms north", and a narrowed room leaves "no need to leave
the gap". A half-cell hallway was made narrow for its shape, not to be a smaller house.

## Consequences
Every instance's INDOORS rooms that a hand or Pandora drew smaller than their cell now meet their neighbours and stand at
full height; one_building_map_smoke shows how far it reaches. Open: a dome on the roof over a domed room (MAPEDIT
follow-up, job F of the temple batch).

## Sources
MAPEDIT.1427, 1437, 1438, 1428 (pictures in `<storage>/request-shots/`); the temple batch's job C notes.
