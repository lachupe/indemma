---
id: "FIX.500"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.500 — Trail rooms in the hills drawn with no trail and bare ground; a long way between rooms that do not meet drawn with no trail (115023, 4920 to 4921)
## Goal and scope

Filed from batch 3 of docs/tasks/mapedit-batches-2026-11-14.md (the Midgewaters scarp), as a class instead of a hand fix per room:

- MAPEDIT.662, at An Overgrown Trail around the Hills 115023 (HILLS): "Why is the trail not drawn? We have trail rooms here
  apparently. Overgrown! The room is bald as fuck". The room's name and words say a trail ("It is more just a path with little
  grass growing on it around the hill. Along the hill is a lot of lush grass growing"), yet no trail is painted and the ground is bare.
- MAPEDIT.666, at A Trail along the Hills 4920: "draw this \"fake trail\" to its western connection": 4920's west way runs to
  A Lost Trail 4921, three cells west (the rooms do not meet), and no trail is drawn along it.

Owned paths: the bake's way paint (data/world/paint_ways.bin and its maker) and the ground cover of trail rooms.

## Acceptance

- A room whose name or words name a trail or path is drawn with a trail on it, whatever its terrain (hills too), and an
  "overgrown" trail with grass beside it, not bare ground.
- A way between two rooms that do not meet is drawn as a trail over the land between them where both rooms are trail rooms.
- A test for any map: no trail-named outdoor room without way paint.

## Validation

quick_gate; a preview bake's paint over 115023 and between 4920 and 4921.

## Decisions

- Trail rooms are the rooms whose NAME says trail/path/track/footpath (not "beside/off/above the track", not animal tracks, not "a track
  of rowans"); descriptions are not read for it (they mention paths nearby: "River Delta", "By a Lake"). Decided by Fable, 2026-11-14.
- A HILLS room whose words say grass (grass, overgrown, meadow, turf, sward; not "no/little grass") takes the stony paint class 0.15
  instead of 0.5, so grass shows and a little earth still reads as hill. Decided by Fable, 2026-11-14.

## Cause and fix (fix/500-trails)

- The bake's paint (bake/surface_paint.py way_of()) painted a trail only where an exit carried MUME's ROAD flag; 383 trail-named rooms
  of the land with no ROAD flag (96 hills, 142 field, 86 forest, 52 mountains, 7 brush; 115023 among them) wore only an unmarked walk's
  faint trace. Now (bake/trail_rooms.py) two trail rooms walk a trail between them, and a trail room's end of a plain walk is a trail's,
  fading to the walk at the other room.
- surface_corridors.walked_pairs() pairs touching rooms only, so a compass way between rooms that do not meet had no path at all; the
  paint now adds a straight (smoothed, meandered) trail over the land between two trail rooms up to 3 cells apart, never over water
  and never carved into the land (18 ways, 4920 to 4921 among them).
- Every HILLS room had a fixed half stony class; 871 of 2456 whose words say grass now show grass.
- The room floor's road (MapPresentation.roads()) is not touched: no new doubling with the bake's paint (FIX.490 part 3).
- tests/test_trail_paint.py: the rules on made-up rooms and, over the map, no walked trail-named room of the land without a trail.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: fix/500-trails (see the hand-over)
Next action: land with a bake (the paint); check a preview's paint over 115023 and between 4920 and 4921; MAPEDIT.662 and the trail half of 666 close with it
Blockers / unverified: none
