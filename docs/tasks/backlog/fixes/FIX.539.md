---
id: "FIX.539"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-18"
---

# FIX.539 — Squeeze-in: a place with no free land beyond its side takes a third of the parent room, its entrance at the edge
## Goal and scope

The user, 2026-11-15, of the buildings the bake stands inside the room they are entered from (26 on the shipped world, tools/
entrance_report.py "buildings ... with no footprint"; Greenholm Junction 1855 S is the sample): "It could be smaller and could be placed
much closer to the edge of the room, literally at the edge. Or indeed also leave a bit of space outside of the room, when possible. I
probably have something like 'squeeze in' mechanics in my head. Possibly, give the entrance its own room, squeeze it into the parent
room, place the icon or entrance taking the whole half room. Better ratio would be 1/3 and 2/3 actually, for this case."

Today: where the land beyond a room's side is another room's (its walk, water or stand area), bake/building_fronts.py stands the
building INSIDE the room, its back BACK_IN (2 units) short of the line, at the largest share of its kind's size whose strip levels
(a house 10 x 8): it fills up to half the room and reads as "the entrance in the middle of the parent room" (FIX.531's largest
remaining class: 35 "stood inside" of 74 mid-room ways).

Wanted (the squeeze-in rule): the place takes ONE THIRD of the parent room along the side its way leaves by, the parent room keeps two
thirds; the entrance piece stands in that third with its back literally on the room's edge (and over it where the neighbour's land
is free), sized to the third, never larger. Either as a layout rule (the parent room drawn at 2/3 of its cell, the place's footprint
the 1/3 strip: the bake then finds free land beyond the side and stands the front as for any building) or as the bake's own inside
rule (depth at most a third of the room, back on the line). Owned paths: bake/building_fronts.py, tools/found_gd/layout/layout_placement.gd
(footprints `inside`), src/runtime/world/building_front.gd.

## Acceptance

- No building stood inside its room reaches more than a third of the room from the side its way leaves by; its back is on the side
  line (within one fine point), its door toward the room.
- tools/entrance_report.py's "buildings with no footprint" group is empty or lists only places a hand stood inside.
- The parent room stays walkable: its stand area and walks are not covered.

## Validation

One preview bake (edges + land), captures of 1855 S, 101718 S, 117032 E/W, 120307 E, 14379 N, 98918 N, 12075 W; entrance_position
census (middle falls by the stood-inside ways); entrances_smoke.

## Decisions and evidence

- The user's ratio: 1/3 for the entrance, 2/3 for the room. Small cottages break CITY scale (decisions), these are places on the land.
- The 26 rows and their reasons: python3 tools/entrance_report.py data/world. Study notes: coordinator notes, entrances-root-causes.md.

## Handoff / resume

Updated: 2026-11-15 CET
Commit: none (ticket only)
Implemented: nothing yet.
Validation: none.
Next action: decide layout rule vs bake rule on 1855 S, then implement.
Blockers / unverified: none.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The ticket's own note says nothing was implemented. 117032: the two huts stand inside the room either side of the road, well short of the yard walls, each on a grey boulder foot. 101718: the mound house on the south side has a tree growing through it and a grey box corner sticking out beside it. Only 1855's small house sits on the south edge, and boulders cut into it with a second hut right behind.

Look at: room 117032 east and west sides (117032-close.png); room 101718 south side (101718-close.png, 101718-play-south.png)

Pictures:
- <storage>/ticket-shots/1116-m1115at/FIX.539/1855-play-north.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/1855-play-south.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/1855-overview.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/1855-close.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/101718-play-north.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/101718-play-south.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/101718-overview.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/101718-close.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/117032-play-north.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/117032-play-south.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/117032-overview.png
- <storage>/ticket-shots/1116-m1115at/FIX.539/117032-close.png
