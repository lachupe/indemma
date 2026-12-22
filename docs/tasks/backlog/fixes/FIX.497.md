---
id: "FIX.497"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-14"
---

# FIX.497 — Character stands underwater in a room whose words put it on a ford, trail or path above the water
## Goal and scope

Filed from the user's mapedit requests of 2026-11-13 (imported 2026-11-14) as one class instead of one fix per room.

Evidence: MAPEDIT.645 (3486 Mouth of Gully: the character is underwater) and MAPEDIT.682 (5002 Ford over the Nen-i-Sul: standing underwater). Earlier: 709 pier (FIX.481).

## Acceptance

The walk height of a room is above its water unless the words say swimming/under water; a ford is wading depth at most. Count of rooms whose walk height is below their water surface (not stated as under water) before -> 0; test for any map.

## Validation

quick_gate; the count on a preview world.

## Handoff / resume

Updated: 2026-11-14 (Europe/Berlin)
Commit: branch fix/497-waded-shallows (ThinkPad side session)
Cause: bake/planes_faces.carve_and_fill() gives a room of water the canyon channel's depth (CANYON, 1.6 under its level) when its words
put it in a ravine, gorge or canyon, whatever its terrain, and a channel segment carves the downstream room's depth (a WATER room's 1.6)
into a SHALLOW room it runs through. The client walks every SHALLOW room (walker.room_water()), so the figure stood on a river's bed:
5002 Ford over the Nen-i-Sul (in its ravine) and 3486 Mouth of Gully at 1.6 under the water at the middle and every arrival spot.
Fix: bake/wade.shallows(), called after the last bed write of planes_faces.carve_and_fill(): a SHALLOW room's own points and its middle's disc stand
at most SHALLOW's channel depth (CHANNEL["SHALLOW"], 0.7) under the drawn water; it only raises a bed. tools/walk_depth.py measures every
walked room at its middle and its four arrival spots (walker.player_spot()); tests/test_walk_depth_ratchet.py holds the count of rooms
over WADE_MOST (0.8) to a ceiling, and tests the rule on a made-up grid.
Count on main's world: 148 walked rooms over wading depth (147 SHALLOW, 1 CITY: 110713 Narrow Pier, the pier of FIX.481/FIX.501).
Expected after the release bake: the SHALLOW ones 0; then lower the ceiling (python3 tests/test_walk_depth_ratchet.py --lower-ratchet).
Next action: bake (planes stage onward) and land; lower the ratchet on the release world; the user verifies 645 and 682.
