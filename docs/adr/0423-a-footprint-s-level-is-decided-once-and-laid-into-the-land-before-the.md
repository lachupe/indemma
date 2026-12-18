# 0423 — A footprint's level is decided once and laid into the land before the side letters
Status: accepted
Date: 2026-12-17, revised 2026-12-18   Decided by: the Stabilize session (a technical order; option 1 of FIX.976's order question, not a visible decision of the user)
Tags: bake, land, spaces   Tickets: FIX.976, FIX.971   Revises: 0288 (the order of the level and the final side letters)

## Evidence
FIX.976's old bugs check, 2026-12-17: the bake's planes_faces.json `footprint_levels.left_off` held 12 footprints (an open room more
than a step off the level, a seam with no face), because the land under a footprint was never laid at its level, so closed_sides
measured the rooms' sides against land the footprint does not stand on.

Release bake bake1217zk (2026-12-18, the kept failed run against the last release's store) went red with the first decision, which laid
every footprint's level whatever its distance from the land: the stamp cut the hill over gaping-mountain-chamber to its level 12.6
(land 12.6..27.6 before; face behind 14265 east fell to 0), dug valley-cave to 25.0 under rooms at 39-42 (a 2.6 deep hollow), cut the
summit of a-space-in-fornost-1 under its gem from 16.0 to 10.0 (LH.6) and flattened the rim of emyn-nu-fuin-2's mouth (112509 south, a
cliff); left_off rose from 12 to 81. The land stage's old seat (bake/land/land_lay.py: a footprint more than SEAT_LIMIT off the land the
rooms shape kept that land) had been removed with the early lay.

## Context
ADR 0288 decided the level after the last side letters. Laying the level into the land makes that circular: the level changes the land
the letters are measured on. FIX.976 recorded three orders: decide once then stamp (1), loop until the levels stop (2), or close sides
toward a footprint by the level without a stamp (3).

## Decision
The planes stage decides each world footprint's level once (bake/planes/footprint_levels.py:decide(), every rule of 0286 and 0288)
on the side letters, floors and land as they stand after the floor cuts and before the contract, and lays it into height_fine.bin under
the footprint's cells (stamp(), through bake/shared/land_mask.py write()), but the rooms' blocks, the doors' whole thresholds
(door_sites.whole_mask(): each threshold held at its room's floor out into the footprint), the water and the laid cave mouths. It is
the one decider of the footprint's ground: the land stage (bake/land/land_lay.py laid()) lays no footprint level of its own, and the
land under a footprint before the stamp is the rooms' blended land (the planes tiles hold it there). closed_sides and the exits rule then measure
the stamped land; their letters are final. footprint_levels reads those letters only for `meets` and `left_off` (final()) and never
moves a level. One pass: no loop, no clamp.

Revision of 2026-12-18 (the Stabilize session, after bake1217zk): the same decision also decides whether a footprint is laid. A footprint
is seated (footprint_levels.seats(), the one rule, called by stamp() inside decide()) only when its level stands within SEAT_LIMIT
(bake/land/room_heights.py, 4.6) of the mean of the land under its free cells and no point of that land stands more than SEAT_LIMIT above
it: no roof or cover the shaping built over it (a cave under its hill, a summit under a gem). That land is the land as the planes stage
shaped it before the stamp (the massifs, the hands' holds, the word cliffs and the join's mouths all run before it), so the seat reads
the shaping that builds land over caves and the stamp never cuts it. An unseated footprint keeps the land; its level still stands in
heights.json `spaces` and its offset is reported (`on_the_land`). The land stage still lays no footprint level: the seat is not an
early lay.

Revision of 2026-12-18, round 4 (the Stabilize session, HS.56): "a miniature's footprint is a footprint like any other". The one
decider decides its level (its FIX.366 level, for a space by its front room that room's floor) and the same seat rule judges whether
it is laid; stamp() lays it, no miniature exception in the decider or the stamp, and land_lay lays nothing before. A miniature's
footprint still meets no room (the game's rule, GroundEdges).

## Why
One decision per footprint; the side rule of the land decides the face or the opening on the land the footprint stands on, so an open
room more than a step off the level is a defect of the land's own rule, not of the order.

## Consequences
- 0288's order ("the level reads the final side letters") is replaced; its finding stands: no rule reads a letter after it was
  decided for the level, since the letters a level reads are those before the stamp and the stamp is what the final letters measure.
- `left_off` covers every footprint the stamp laid (seated), of every rule, a miniature's too; an unseated footprint's is not judged.
- The game's land under a footprint is the level; a bake is needed before the levels and letters change on the map.

## Alternatives considered
Option 2 (loop until fixed) has no proved end and a bound would be a clamp; option 3 (close by the level, no stamp) leaves the land
unlaid and shows a face where the land is flat.

## Sources
FIX.976; FIX.971; ADR 0286, 0288; the bake1217zk reds; bake/planes/footprint_levels.py; bake/planes/planes_faces_stage.py.
