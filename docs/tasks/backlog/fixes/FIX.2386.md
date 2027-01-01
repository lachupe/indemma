---
id: "FIX.2386"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "3145 is one plank building under one plain roof and nothing stands behind it"}
worker_size: "small"
topic_plan: "self"
fast_check: "smial word tests, overlay_check, place_by_hand"
deep_check: "next planned bake, then stills of 3144 and 3145 from low and high"
track: "House kit track"
---

# FIX.2386 — Maggot's farm: the kennel wears a hobbit hole over its walls, and one storey is drawn at the wrong height
## Goal and scope

Request: seen by the House kit session in its pictures of the landed bake, 2026-12-30.
Outcome: the kennel 3145 is a plank building under one plain roof; storeys stand at their measured heights.
Depends on: none
Constraints: needs the next planned bake, none of its own.

Fact and owner: none new

## Acceptance

- 3145 shows one building with one plain roof, no hobbit hole.
- Nothing stands behind the kennel, seen low and high from 3144 and 3145.
- Every way of the farm still leads where the map says.

## Validation

smial word test, tests/test_place_by_hand.py, tests/test_overlay_check.py; pictures 3144 and 3145 after the bake.

## Decisions and evidence

Cause: <storage>/topics/after-bake2-1230/FAULTS.md section 3.

## Handoff / resume

Updated: 2026-12-30. Being built on fix/seen-after-bake2-1230.

## Note 2026-12-30

Capture rooms: 3144 3145. Kennel word rule and the storey line built on fix/seen-after-bake2-1230 (House kit); in review, goes with the next bake.

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: the kennel is right (test_edges_houses.py). Missing: 3144 seen low to the north and 3145 from above.
