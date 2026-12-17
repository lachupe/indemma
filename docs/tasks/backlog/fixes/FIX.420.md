---
id: "FIX.420"
kind: "fix"
status: "open"
priority: "P2"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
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
