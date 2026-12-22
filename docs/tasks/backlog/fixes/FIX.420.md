---
id: "FIX.420"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.420 — Rocky Crag 1618/1619: a natural city room with no wall facts draws a flat plate
## Goal and scope

Rocky Crag (rooms 1618/1619) is a natural room filed as a city room, and it has no wall facts, so its side draws a flat plate
instead of rock.

## Acceptance

- A natural room in a city's area with no wall facts draws its natural side (rock, scree), never a plate.
- A rule test: a city room with no wall facts and a natural sector gets no plate.

## Validation

Bake side tests; an off-screen picture of 1618.

Named checks: a new test: test_natural_city_room_side.py (to be written by the fix: a city-area room with no wall facts and a natural sector gets no plate).

## Decisions and evidence

Found by P2.2 during FEAT.67 S4 (storage/laptop-channel/FROM-LAPTOP.md, "PLEASE LAND feat/67-s4 2ad4ea85f", 2026-11-09); not fixed in that branch.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after the mains, with FEAT.67's side work
Blockers / unverified: none

## Capture

Capture rooms: 1618, 1619
Look from the north at the side of the Rocky Crag.
## Closed (2026-12-17)

Already fixed (old-bugs batch 5, checked on main de7b45025a and the shipped world). FEAT.67 S4 gave a natural city room the rock
kit's facts (bake/edges/kit_face.py: a face stands in rock when p.in_rock() or p.natural_city()), and a closed side of a natural city
room is `rock` (bake/room_rules/side_records/boundary.py local_boundary()). In the shipped bake Rocky Crag 1619's north and west sides
are closed rock and laid with rock pieces (side_pieces.bin), and the header's `listing` holds no `plate` reason at all (tests/test_side_listing.py reports
every reason against tests/side_unlisted_ratchet.json, plate 0). 1618 is the Fishing Pier: its north and east
are open by the hand layer, and 1618 west / 1619 east is held `hand_unlaid` (a hand line, FIX.843's class), not a plate.
