# 0187 — A moved room leaves no trace at its old cell
Status: accepted
Date: 2026-11-30   Decided by: the user (via the coordinator)
Tags: layout, land, miniatures, map-edits   Tickets: FIX.732

## The user's words
> The room was moved, why should there be anything at all? The room should have no trace of the previous content. No box, no effects on terrain or anything.

(2026-11-30, on FIX.732's choice between no box (a) and a box at its flank rooms' floor (b).)

## Context
Dark grey boxes floated over the yard of 110560 (Cobblestone Street, a Grey Havens miniature drawn in the world 7 cells
from its MMapper cells). They were the client's hole boxes (MapWindow.build_mass()): SpaceNesting.holes() counted, in the
world, the MMapper cell of every room a hand or a rule moved (`places.moved`) and of every room a space of the world claimed,
miniatures' realised rooms included, and stood a closed box on the land there. The detector
(`tools/side_closers_census.py --floating`, band stand_in_mass_off_floor) counted 444 such boxes a face step or more off the
floor of the room that left.

## Decision
- A cell left by a room that the world itself draws elsewhere is plain land: no hole, no box, no other stand-in. That is a
  room a hand or a rule moved in the world, and a miniature's room realised into the world (its space's drawn frame is the
  world). SpaceNesting.holes() reads it once: a world space's claimed room counts only where `drawn_frame(space_of(room))`
  is not the world; the `places.moved` path is deleted.
- A room taken into an instance (drawn in a frame of its own) still leaves its house's closed box in a town, as before:
  the box stands for the building whose inside is the instance. A house model's cells stay land (FEAT.271).
- The bake gives a moved room's old cell nothing either. Checked on the baked world of 2026-11-30 (FIX.732): of the 1,100
  world rooms drawn off their cell, none has a plate, core or `vacated` entry at its old cell (`vacated` takes only rooms
  of spaces that are not realised; plates and cores stand at the drawn rectangle; hand floors are pinned per room, where it
  is drawn). The Arda warp's fit reads MMapper's cells on purpose (FIX.303: the map's georeference, no room's shape).

## Why
A moved room is somewhere else; anything at its old place is a leftover that reads as a fault (blocks in the air over a
yard). The user wants the old place to look as if the room never stood there.

## Consequences
- tests/moved_room_no_trace_smoke.gd guards the rule on a made-up town: every hole of the world is a cell a room of
  another frame left. The census band stand_in_mass_off_floor is 0 and fails past 0.
- Towns whose rooms a hand moved lose the boxes those cells had; the land shows there.
- Refines [0110](archive/0110-a-village-is-one-space.md)'s and FEAT.271's hole rules for the world frame; no ADR is superseded.

## Sources
FIX.732; tools/found_gd/layout/space_nesting.gd (holes()); src/runtime/world/map_window.gd (build_mass()); bake/spaces.py
(vacated_cells()); tools/side_closers_census.py.
