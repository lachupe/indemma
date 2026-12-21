# 0495 — A footprint's level is decided once by the bake, laid into the land where it is seated, and read by the game
Status: accepted
Date: 2026-12-21; decisions of 2026-12-07 to 2026-12-18   Decided by: the Bake reshaping coordinator (0286, 0288), the Stabilize session (0423, a technical order)
Tags: bake, land, spaces   Tickets: FIX.976, FIX.971, FIX.366

Note: Accepted (merges accepted decisions; no new decision). The one-pass order and the stamp are not built yet: see State.

## Evidence
FIX.971 (levels), FIX.976 (order), the reds of bake1217zk and its reviews.

## Context
A space standing in the world used to stand on the mean of the land under its cells, worked out by the game. Across a cliff that
mean covered the cliff. Laying the level into the land makes the order matter: the level changes the land the side letters are
measured on.

## Decision
**Level**
- The bake gives every world space its level (heights.json `spaces` {id: {"level", "meets"}}). `LayoutLand.space_level()` is the one reader.
  A space with no level is a bake defect: the report lists it and a test of the baked world counts it. (from 0286)
- A miniature takes its FIX.366 level. A space by its front room takes that room's floor. Any other footprint takes the first of:
  1. the front room's floor, where that room is a storey-0 room beside the footprint and its side toward it is open (neither C nor L);
  2. the open rooms' median, where they agree within a step;
  3. the floor of the open room nearest the front room's floor, or with no front floor nearest the front Portal's spot;
  4. with no room open toward it, the far end of the face across a beside room's side (`closed_sides.face_ends()`): the front room's, else
     the faces' median within a step, else the face of the room nearest the front Portal's spot;
  5. with no room beside, the land at the front Portal's spot. (from 0286)
- The rule used goes in the bake's report, never in the game's file. (from 0286)
- `room_planes.solve()` keeps hand height statements when miniature levels are pinned. Where a pin and a statement conflict, the statement
  wins and the level follows the solved front. No room-specific case. A storey `above` is not a floor gap. (from 0423)

**Order**
- The planes stage decides each level once, on the side letters, floors and land as they stand after the floor cuts and before the contract.
  It then lays the level into the land. closed_sides and the exits rule measure that land and their letters are final. One pass: no loop, no
  clamp. No level moves afterwards; the final letters are read only for `meets` and `left_off`. (from 0423, replacing the orders of 0286 and
  0288)

**Laying**
- One decider and one stamp. The land stage lays no footprint level; until the stamp the land there is the rooms' blended land. (from 0423)
- A footprint is laid only when seated: its level is within `SEAT_LIMIT` (4.6) of the mean land under its free cells before the stamp, and
  no point of that land stands more than `SEAT_LIMIT` above it. An unseated footprint keeps its land; its level still stands in heights.json
  and the report gives its offset. (from 0423)
- The stamp leaves alone: rooms' blocks, whole door thresholds (held at their room's floor), water, laid cave mouths and the held beds of
  gems standing away from their rooms. (from 0423)
- A miniature's footprint follows the same rule. A land space (FEAT.118) keeps its level and is never stamped. (from 0423)

**Meeting**
- `meets` lists the storey-0 rooms beside the footprint whose final side toward it is open and whose floor is within a step of the level.
  Never a realised room of a miniature; a miniature's footprint meets none. (from 0286)
- `GroundEdges.room_meets_foot()` reads that list only: no gap and no side letter of its own. (from 0286)
- `left_off` lists laid footprints of every rule with an open room more than a step off. An unseated one is not judged. (from 0423)

## Why
The bake owns the land, so the footprint's ground is its decision. (from 0286) One decision per footprint; a remaining open room more
than a step off is a defect of the land's own rule, not of the order. (from 0423)

## State
On 2026-12-21 main still decides the level after the final letters (0288's order) and seats footprints in the land stage
(bake/land/land_lay.py). FIX.976 is parked with branch fix/976-level-once-1217: its probe expects 41 to 51 footprints `left_off`,
so the closed_sides and `left_off` measure must change first.

## Consequences
The game's land under a laid footprint is the level. A bake is needed before levels and letters change on the map. (from 0423)

## Alternatives considered
Looping until the levels stop has no proved end. Closing sides by the level without a stamp shows a face on flat land. (from 0423)

## Replaces
- 0286: all of the rule carried. Dropped: the order "solved before closed_sides" (replaced by 0288, then 0423); the 2026-12-07 counts.
- 0288: its finding (no level read from a letter that a later step changes) is met by the one-pass order. Its order "the level reads the
  final side letters" is replaced by 0423 and kept under State, because main still runs it.
- 0423: carried with its three revisions. Dropped: bake1217zk's measurements, probe history and function-by-function notes.

## Sources
FIX.976, FIX.971, FIX.366; bake/planes/footprint_levels.py, bake/planes/planes_faces_stage.py, bake/planes/room_planes.py; tests/test_footprint_levels.py; fact row
`space.level`.
