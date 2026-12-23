# 0495 — A footprint's level is decided once by the bake from the final sides, and read by the game
Status: accepted
Date: 2026-12-21, revised 2026-12-23; decisions of 2026-12-07 to 2026-12-18   Decided by: the Bake reshaping coordinator (0286, 0288), the Stabilize session (0423, a technical order), the House kit session (the revision, a technical decision)
Tags: bake, land, spaces   Tickets: FIX.976, FIX.971, FIX.366, MAPEDIT.1463

Note: The revision of 2026-12-23 (FIX.976) drops the stamp of the planes stage and its one-pass order, which never reached main.

## Evidence
FIX.971 (levels), FIX.976 (order, and the trial of the stamp on 2026-12-23), the reds of bake1217zk and its reviews.

## Context
A space standing in the world used to stand on the mean of the land under its cells, worked out by the game. Across a cliff that
mean covered the cliff.

## Decision
**Level**
- The bake gives every world space its level (heights.json `spaces` {id: {"level", "meets"}}). `LayoutLand.space_level()` is the one reader.
  A space with no level is a bake defect: the report lists it and a test of the baked world counts it. (from 0286)
- A miniature takes its FIX.366 level. A space by its front room takes that room's floor. A footprint with a hand's ground room
  (a Portal other than the front that `stands` "room", MAPEDIT.1463) takes that room's floor. Any other footprint takes the first of:
  1. the front room's floor, where that storey-0 room stands on one of the footprint's cells, or is beside it and open toward it (neither C
     nor L; standing on it: FIX.976, 2026-12-23);
  2. the open rooms' median, where they agree within a step;
  3. the floor of the open room nearest the front room's floor, or with no front floor nearest the front Portal's spot;
  4. with no room open toward it, the far end of the face across a beside room's side (`closed_sides.face_ends()`): the front room's, else
     the faces' median within a step, else the face of the room nearest the front Portal's spot;
  5. with no room beside, the land at the front Portal's spot. (from 0286)
- The rule used goes in the bake's report, never in the game's file. (from 0286)
- A storey `above` is not a floor gap. (from 0423)

**Order**
- The planes stage decides each level once, at its end, from the final side letters, after closed_sides and the exits rule. No level is
  laid into the land afterwards, so no letter changes behind a level. (0288's order, kept by FIX.976, 2026-12-23)

**Laying**
- The land stage lays the footprints, and it alone (`bake/land/land_lay.py`): the ground room's height where a hand names one
  (MAPEDIT.1463), the front room's where the space stands on its front, else the mean of the rooms round it, or the
  land those rooms shape where that mean stands more than `SEAT_LIMIT` (4.6) off it. A land space (FEAT.118) is never laid. The planes stage lays nothing under a footprint. (FIX.976, 2026-12-23)

**Meeting**
- `meets` lists the storey-0 rooms beside the footprint whose final side toward it is open and whose floor is within a step of the level.
  Never a realised room of a miniature; a miniature's footprint meets none. (from 0286)
- `GroundEdges.room_meets_foot()` reads that list only: no gap and no side letter of its own. (from 0286)
- `left_off` lists the footprints of every rule except a miniature's that an open storey-0 room meets more than a step off the level, only
  across cells no storey-0 room stands on. It is a report; no check fails on it. (FIX.976, 2026-12-23)

## Why
The bake owns the land, so the footprint's ground is its decision. (from 0286) One decision per footprint. A room more than a step off a
level is mostly an even slope past the place, not a fault of the order.

## State
On 2026-12-23 main decides the level after the final letters and lays footprints in the land stage, as decided here. The front room standing
on the footprint and the wider `left_off` are on branch fix/976-on-house-kit-1223, not landed. Offline on the release land `left_off` then
holds 88 footprints and 153 sides.
Open, not built: a hand height statement wins over a miniature's pinned level in `room_planes.solve()` (0423, built only on the dropped branch
fix/976-level-once-1217). On the release map one `above` statement touches a miniature's room, and it is met.

## Consequences
The game's land under a footprint is what the land stage laid, and the level may differ from it. A bake is needed before levels change on the
map.

## Alternatives considered
- The planes stage stamps the level into the land before closed_sides, where it is seated within `SEAT_LIMIT` (0423's decision). Dropped on
  2026-12-23: a flat stamp to the cell edge with no blend makes a step at the edge wherever level and land differ, at whichever stage. An
  offline trial is only indicative, since it stamped finished land that land_lay had already laid: old `left_off` sides fell from 96 to 82; 25
  of the 96 touch only cells rooms cover, where no stamp can act, and the rest fell from 71 to 56. One walked way closed (106628 E). Five
  stayed open with a land step of 3.0 to 6.1 across their full width (7268 N, 100806 S, 13716 E, 17757 E, 17396 E; the third and fourth had
  it on part of their width before).
- Looping until the levels stop has no proved end. Closing sides by the level without a stamp shows a face on flat land. (from 0423)

## Replaces
- 0286: all of the rule carried. Dropped: the order "solved before closed_sides"; the 2026-12-07 counts.
- 0288: carried: the level reads the final side letters.
- 0423: carried: one decision per footprint, no loop, no clamp. Dropped on 2026-12-23: the stamp, its seat rule and the order before
  closed_sides. Open: the statement over a miniature's pin (State).

## Sources
FIX.976, FIX.971, FIX.366; bake/planes/footprint_levels.py, bake/planes/planes_faces_stage.py, bake/planes/room_planes.py, bake/land/land_lay.py;
tests/test_footprint_levels.py; fact rows `space.level`, `space.ground_level`.
