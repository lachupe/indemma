---
id: "FIX.949"
kind: "fix"
status: "done"
priority: "P3"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
landed: "0593da5675dc 2026-12-11"
closed: "2026-12-16"
---

# FIX.949 — No closing piece in a door's opening: empty the door-opening ratchet
## Goal and scope

Follow-up of FIX.922 (MAPEDIT.1358, the player: "the door does not quite fit the opening"; the user: "About doors - but the door form has
to pass"). No closing piece of side_pieces.bin stands in a leaf way's opening. The check is tools/door_fit.py crossed() over every leaf way
WayObject draws: the corridor the side stage held for it (data/world/side_ways.json.gz), across its half width, within half the window's
depth of the line, T3's own exceptions (`lets`) left out. tests/door_opening_ratchet.json holds the count; it only falls.

Today's one (the wide16bake world, 046365b4b): 1919:north|18071:south, a 0.32 m reed of the neighbour's closed side 2661:south| standing
0.24 m into the 2.6 m plank door's opening. It is under side_checks.CLEAR_H (0.4), so side_pieces.clear_ways() keeps it: the clear rule
is by height and by the way's own corridor only, never by the door's opening.

Fact and owner: way.side (src/shared/rooms/way_sides.gd:rows) for the opening; side pieces by bake/side_pieces.py (the pass and clear_ways()).

## Acceptance

- tests/door_opening_ratchet.json `most.crossed` is 0 on a baked world, and the cause is removed in the laying, not by a per-room drop.
- No other ratchet rises; T3 (side_checks.corridor_hits()) unchanged for ways with no leaf.

## Validation

python3 -m pytest -q tests/test_door_fit.py on the baked world; the stretch census (tools/place_walls_census.py --stretches) not worse.

## Decisions and evidence

The Coordinator, 2026-12-05: no clear_ways() rewrite now; the rule is the ratchet, this ticket empties it. Measured on 046365b4b: of 1785
leaf-way corridors 6 held closing pieces by raw frame index; read by frame name with T3's `lets` and the window's depth, 1 (1919 N).

## Handoff / resume

Updated: 2026-12-11 CET
Commit: fix/door-opening-949 (from land/pkg28 5477ce1a96)
Implemented: a leaf way's corridor clears every piece (way_clear.LEAF_CLEAR_H 0.0), not only those over CLEAR_H: exit_way() takes
`leaf` (side_pieces.leaf_way(), the edge step's side row) from every maker of a way (run()'s corridors, flagged_ways(), side_small's own
way, city_ring.way_apart()), so clear_ways(), city_ring.clear(), T3 and the census read one height. pkg28's reds: a 0.08 tuft of the shut
side 18548:south| in 18534's door (the ground's footing shrank it under 18534's scaled clear height 0.0876 in pkg28; at 0.13 in pkg27 it
was cleared) and a 0.06 tuft of 117867:south|118166:north in 117867's field gate (there since before pkg28).
Validation: tests/test_door_fit.py Opening (two rule tests red on the old code); the shipped ratchet needs the rebake from step 7.
Next action: the Coordinator rebakes from step 7 (side pieces, planes stage); crossed should read 0, then lower door_opening_ratchet.json.
Blockers / unverified: T3 at height 0 on the full map is unproven until the bake (every low piece found in leaf corridors on pkg28's world
is laid through clear_ways()).

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
