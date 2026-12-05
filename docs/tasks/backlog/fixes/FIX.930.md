---
id: "FIX.930"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: none
Implemented: nothing yet (filed).
Validation: none.
Next action: first ticket of Caves' next round.
Blockers / unverified: none.
