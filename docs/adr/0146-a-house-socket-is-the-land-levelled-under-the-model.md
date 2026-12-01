# 0146 — A house's socket is the land levelled under the model, in the land's own surface
Status: accepted
Date: 2026-11-27   Decided by: the user (FIX.668)
Tags: houses, models   Tickets: FIX.668, MAPEDIT.1239, FEAT.271   Refines: 0134

## The user's words
> the special object solution of flat socket does not quite work. The models are very often smaller then the socket, so this green usually square thing replaces terrain underneeth the room. The idea was that the terrain is changed, there is a flat surface, but the surface is actually the same as it otherwise would be in this area - may be grass, may be city terrain, may be something else.

> this green platform sometimes lands on a hill and the hill is then sometimes SMALLER then the green platform. so it hangs in the air, tears the terrain and in general misbehaves

## Context
A house drawn in place (a room's hand `house_model`) stood on MapRoof's turf apron: a flat green square of the rooms' size at the floor,
2.6 units past them, with the INDOORS room's floor plate of the whole cell held flat under it by the bake. A small model stood in the
middle of a cell-wide slab, which hung off small hills (west of 692) and sat as a pale square by Tharbad's north gate (11214).

## Decision
- A house's socket changes the land's HEIGHT only: under a building model a hand stands over a room of the land, the bake levels the
  land to the room's floor over the model's DRAWN footprint (MapRoof's fit: the rooms grown by a wall, the model scaled alike to cover
  them, no taller than a house, its front to its door) and a margin of a unit, rounded, eased into the slope round it as round any plate.
- Its SURFACE is the land's: the terrain most of the room's compass ways lead to (a town's street, else the land), painted as the rooms
  round it. No plate, apron or mesh of the house's own under the model; the land is the room's floor.
- On a small hill the level land is no wider than the model and its margin; the hill keeps its slope past it, and nothing hangs off it.

## Why
The user's words above: the socket is a change of the terrain, not a thing laid on it.

## Consequences
bake/house_pads.py (the pad, the footprint, the surface's terrain), MapLayout.house_floor() (the client's one rule: such a room is the
land's, GroundHeight.built_floor() false, no turf apron in MapRoof). Refines 0134's "level socket" for houses drawn in place; a house on
its own pad as an instance (bake/building_fronts.py: the land's terrace under the row's box) is not changed by this record. A
hobbit-hole's turf stays (Smial).

## Sources
FIX.668, MAPEDIT.1239; tests/test_house_pads.py.
