---
id: "FIX.1097"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5c84a4276703 2026-12-19"
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 00", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_way_placement.py"], "source": "storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "5c84a4276703 2026-12-19", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: the builder's name, to know the review is independent (ticket_review.py attribute FIX.1097 --session=NAME)"
implementers: ["session of commit 5c84a42767, name not recorded"]
---

# FIX.1097 — Ost-in-Edhil: five ways reach into the next room (13253, 13254, 13255, 13294 slopes; 99129 stairs)
## Goal and scope

Five Ost-in-Edhil ways reached into the next room (census piece_into_neighbour). Lower the ceiling back to 3 or below once fixed
(the user, 2026-12-12). Owned path: bake/ways/room_clear.py (way.vertical, owner bake/ways/placed_ways.py:records).

Fact and owner: way.vertical (bake/ways/placed_ways.py:records); the rule is bake/ways/room_clear.py clear_of_rooms().

## Acceptance

- No way of 13253, 13254, 13255, 13294, 99129 crosses another room of its frame (census piece_into_neighbour 0 for them).
- tests/way_plate_ratchet.json piece_into_neighbour at 3 or below.

## Validation
Named checks: tests/test_way_placement.py (Clear: a slope in a half-deep room between two others stands inside its own room;
fails on main) and bake/tools/vertical_ways_census.py over the next bake.

## Decisions and evidence

- 2026-12-19 census over the stored world: 3 left (13253, 13254, 13294 up slopes; 13255 and 99129 already clear). Their rooms are
  1.0 x 0.5 cells in an instance (scale 1); the slope is 5 units long; every slot of clear_of_rooms() stands a way by a full cell's
  corners, so each crossed the room north or south and the rule kept the way over the room north (into_rooms).
- Fix: clear_of_rooms() also tries the way's own spot and each slot moved the least way inside its own room (pulled_inside()),
  kept in the north half. The GDScript copy tools/found_gd/ways/way_rules.gd is left as it is (the known copy FIX.1208 deletes).
- Ratchet piece_into_neighbour 5 -> 3 (today's stored count); a bake is needed to read 0.

## Handoff / resume

Updated: 2026-12-19 CET
Commit: fix/1097-ost-in-edhil-ways-1219 @ 5c84a42767
Implemented: room_clear.pulled_inside() and its use; test; ratchet 3.
Validation: tests/test_way_placement.py 31 passed (the new one fails on main), way Python tests 78 passed on the test machine;
quick_gate: see PLEASE LAND.
Next action: the coordinator's package bake; then run the census and lower the ceiling to its count (expected 0).
Blockers / unverified: only a bake proves the five ways clear; not baked (workers do not bake).

## Found 2026-12-12 (pkg29 gate)

bake/tools/vertical_ways_census.py over pkg29's baked world: piece_into_neighbour 5 (ceiling 3; main has 0 of these). All in frame space:ost-in-edhil, from the temple batch:
13253 up slope into 13250; 13254 up slope into 13251; 13255 up slope into 13252; 13294 up slope into 13295; 99129 up stairs into 13291.
The user (2026-12-12): raise the ceiling 3 -> 5 to land pkg29 for the release; lower it back to 3 or below when these are fixed.

## Capture

Capture rooms: 13253, 13254, 13255, 13294, 99129
Look from the south at the ways between the rooms.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 00

- reviewer: Stabilize evidence review, Sonnet worker list 00
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_way_placement.py
- source: storage/topics/stabilize-1223/verdicts-00.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
