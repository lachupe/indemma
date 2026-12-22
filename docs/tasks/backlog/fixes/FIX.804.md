---
id: "FIX.804"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.804 — Remove the share and count ratchets; replace each with the rule it stands for
## Goal and scope

The user, 2026-12-02, on the Blue Mountains dressing share (relayed by the coordinator): "There should be no such strange
limits. If the rooms are read and peoven to be caves - dress them as caves, though in BM likely hewn, very straight lines,
rough but flat floor and rough ceiling. Manual overrides may correct that". The coordinator: that covers more than masonry.

A share or count ceiling stands where a rule should: it lets N wrong rooms through and fails on the N+1st, whichever room that
is, and it can only be met by fixing cases one at a time. Each ratchet below is replaced by the rule it stands for: what any
correct map satisfies, checked on every room (AGENTS.md principle 2), with the class removed at its source first where the rule
is red. A ratchet whose rule is already a check elsewhere is deleted. The dressing share (tests/dressing_ratchet.json) is done in
FIX.803. Ratchets move only by the user's word: this ticket deletes them, one per branch, each with its rule test in place.

Not for now (coordinator, 2026-12-02): after FIX.803 and the FIX.746 reds.

Fact and owner: each ratchet's fact keeps its registry row (`tools/facts.py who WORD`); none is decided here.

The ratchets on main 2026-12-02 (their own `what` line, cut):

- `tests/building_fronts_ratchet.json`: (no `what` line)
- `tests/client_door_look_ratchet.json`: tests/test_no_client_door_look.py
- `tests/doors_census_ratchet.json`: FIX.512
- `tests/dressing_ratchet.json`: tools/dressing_census.gd's other_share per complex (FIX.537, ComplexRule)
- `tests/entrance_position_ratchet.json`: (no `what` line)
- `tests/hand_lines_legacy_ratchet.json`: How many legacy hand lines (a room's `hand` line without an `anchor`, ADR 0210) the shippe
- `tests/open_sides_ratchet.json`: FIX.496
- `tests/place_walls_ratchet.json`: FIX.532
- `tests/road_looks_ratchet.json`: tests/test_road_looks_ratchet.py
- `tests/room_record_ratchet.json`: tests/test_room_record_ratchet.py
- `tests/separator_ratchet.json`: tools/separator_audit.py's shares of the sides of rooms that name a natural separator (nam
- `tests/side_bare_ratchet.json`: Edges data/world/side_pieces.bin lists with no piece that neither the raised land (header 
- `tests/side_drawer_ratchet.json`: tools/side_drawer_census.gd's client_drawn_sides as a share of every closed side (FEAT.67 
- `tests/side_unlisted_ratchet.json`: T0's listing (FEAT.67 S4 K2)
- `tests/sites_ratchet.json`: tests/test_sites.py
- `tests/walk_depth_ratchet.json`: tests/test_walk_depth_ratchet.py
- `tests/water_verdict_ratchet.json`: tests/test_water_verdict_ratchet.py

Kinds: shares of a census (separator, side_drawer, dressing) are the "strange limits" first; defect counts of a census
(doors_census, open_sides, place_walls, side_bare, sites, walk_depth, water_verdict, room_record, road_looks, building_fronts,
entrance_position) become "zero, every room" once their root-cause ticket (FIX.792-798) lands; migration counters
(client_door_look, hand_lines_legacy, side_unlisted) are forbid-the-old-way ratchets to 0 and stay as AGENTS.md principle 1 asks.

## Acceptance

- Every share ratchet is gone, each replaced by a rule test over every room.
- Every defect-count ratchet is either at 0 as a rule ("no room ...") or tied to the open root-cause ticket that brings it there.
- No ceiling is raised on the way.

## Validation

Per branch: quick_gate; the map tier for the smokes the ratchets fed.

## Decisions and evidence

- The user's words above (2026-12-02). Masonry part: FIX.803.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none
Implemented: filed with the list
Validation: none
Next action: after FIX.803 and FIX.746: one ratchet per branch, shares first
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: e3406546d8 FIX.803 removed dressing share; other ratchets remain
