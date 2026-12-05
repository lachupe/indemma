---
id: "FIX.949"
kind: "fix"
status: "open"
priority: "P3"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-05 CET
Commit: none (filed with wide16/miniature-seat-922)
Implemented: nothing yet
Validation: none
Next action: find why a neighbour side's dressing (2661 S, role small with the closing bit) is laid inside another way's opening, and keep every
closing piece out of a leaf way's opening where the side pass lays it.
Blockers / unverified: none
