---
id: "FIX.930"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.930 — A way's piece never sticks into a neighbour room (a rule test on made rooms, held at the map's 161)
## Goal and scope

A way's piece (a ladder, stairs, its box: the way record's `footprint`, RoomLayout.stairwell_rect()) must not cross the rectangle of
another room of the same frame and storey (MAPEDIT.1211 109518: the ladder of the room north sticking through this room). The vertical
ways census (tools/vertical_ways_census.py, piece_into_neighbour) finds 161 rooms of the map that break it (2026-12-05).

The Coordinator's decision (2026-12-05, the user asleep: "don't block yourself on decisions"): a rule test on made rooms that is a
ratchet. It fails if the count of rooms that break the rule grows past 161, and the count may only go down. It is the guard of this rule
and tonight's answer to the census-gate question; the Coordinator puts that question to the user in the morning. Then fix the placement
rule (WayRules, the way records' footprint) at its source, so the count falls.

Fact and owner: the way's placed footprint is the way records' (bake/way_records.py, WayRules); look it up with `tools/facts.py who`
before starting.

## Acceptance

- A rule test: made rooms with a way beside a neighbour room, and no piece crosses it; the map's count is held at 161 or below.
- The placement rule changed so that pieces stay in their room; the count falls (target 0).

## Validation

The new rule test; tools/vertical_ways_census.py on the baked world; quick_gate.

## Decisions and evidence

- Census 2026-12-05 (wide5 bake): opening_off_plate 389, arrow_buried 100, piece_into_neighbour 161, plate_nowhere 10;
  tests/way_plate_ratchet.json.

- Census on the stored world of dab6a89ba (wide5bake): piece_into_neighbour 140 rooms, 144 ends; 141 of them with the piece inside its
  own room's rectangle and a neighbour's rectangle over it, 3 past their own room (112172 down climb, 120017 down water, 17668 up water).
- Probe over the 140 rooms (2026-12-05): 263 of 266 crossings were into a room that HOLDS the way's room's whole rectangle (a room drawn
  inside a bigger one): no neighbour, every piece stands on it. The measure is fixed in both places (WayRules.crossed_rooms(), census
  holds()); ceiling 7, and the count now FAILS above its ceiling (the ratchet's `fail`; the Coordinator's decision while the user slept).
- Slice 2 (wide7/caves-piece, landed in wide11bake dedc11603): WayRules.clear_of_rooms() steps a crossing way to the first clear slot
  (RoomLayout STEPS) that fits its room and keeps clear of its other way; with none clear the way keeps its place and records
  `into_rooms`. Hand, linked, shell, plate, well, ground and arrow-only ways never move. Rule test tests/way_piece_rooms_smoke.gd.
- After wide11bake (census over dedc11603): 6 left, 17668 21429 105221 105508 112172 120017 (no clear slot); ceiling 6.

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: wide7/caves-piece and wide7/caves-arrow (landed with wide11bake, dedc11603); ceiling 6 on wide12/ways-ratchet.
Implemented: the enclosing room is no neighbour; clear_of_rooms() steps crossing ways; the count fails above its ceiling.
Validation: tests/way_piece_rooms_smoke.gd; tests/test_vertical_ways_census.py; census over dedc11603: 6 rooms.
Next action: the 6 left have no clear slot in their room: a hand's move each, or a smaller kind (a ladder for stairs) when crossed.
Blockers / unverified: no picture of the stepped ways yet (views: 105221, 105508).

Slice 3 (2026-12-10, fix/1032-way-in-own-room): the last two rows, 21429 up into 21430 and 105221 up into 105229, are rooms a space
draws on the same storey a level up (the edge table's floor 4.6, MUME's up exit to a room drawn beside). WayRules.stacked() knew only
a room one storey up in the same cell, so the way up was placed as on a plain floor (21429's happened to stand under its own room
above; 105221's stood under 105229, a room of the floor above it does not lead to). stacked() now also takes a room of the same
frame and storey whose rectangle stands over this one a level up or down (GroundHeight.floor_gap()): the way up is seated under it
(under()), the way down over it links to its column (column_under()). The room a way rises or drops into is no neighbour of its piece
(WayRules.crossed_rooms() and clear_of_rooms() take the far room; the census's column_of() mirrors it); any other room of the floor
above still counts. Rule tests: tests/way_piece_rooms_smoke.gd raised_floor(), tests/test_vertical_ways_census.py Column. Census on
the stored world with the new measure: piece_into_neighbour 1 (105221, its placement moves on the next bake); expected 0 after it.
About 150 way ends of such pairs are placed anew by the bake.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: slices landed: ad9f0d80e3, d36d4dcf46; census 1 left, expects 0 after bake
