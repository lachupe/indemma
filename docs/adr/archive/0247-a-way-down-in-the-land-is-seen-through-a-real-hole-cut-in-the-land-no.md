# 0247 — A way down in the land is seen through a real hole cut in the land; no painted opening
Status: superseded by 0506
Date: 2026-12-04   Decided by: the user (FIX.879, relayed by the coordinator)
Tags: ways, land, caves

## The user's words
> this exits down are still broken. Anyone fixed them?

(At the laptop's ways trial 6, 2026-12-04, of the stairs over a black pit at 12926 and 101290.) Offered "cut real holes" (recommended) or
"keep a painted dark opening, drop the fake treads", the user answered:

> Cut real holes (Recommended)

## Decision
- A way down in a room whose ground the land draws (a surfaced room) is seen through a hole the land cuts at the way's opening, as the
  cave shell's floor already cuts its holes (CaveShellDraw.cut_holes()): the real well, its lining and its stairs or ladder are seen.
- The painting that stood in for it is deleted: WayBuilder.throat()'s dark fan and flat fake treads (and the painted rails and lines
  of the other kinds). One system for every way down in the land.
- The hole is at the record's opening (way.opening, RoomWays.hole()), at the spot the game draws the way; FIX.905 (the bake read the
  spot unstretched in rooms larger than a cell) comes first.

## Why
The user's words above: the painting read as stairs floating over a black pit, and two systems (a real well under the land, a painting
on it) disagree.

## Consequences
Several days of work in the land's drawing and its shader, planned as its own slice with a package bake. Until it lands, the painting
stays.

## Sources
FIX.879 (storage/caves/wide3/FIX879.md class A: map_terrain.gd's surfaced rooms, way_builder.gd build_room() / throat()), FIX.905.
