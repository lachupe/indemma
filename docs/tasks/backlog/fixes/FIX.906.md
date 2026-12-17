---
id: "FIX.906"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.906 — WayRules places a way in a stretched room as if its shape units were room units (side_support, the against-the-wall spots); the sides rows' window at may be the same class
## Goal and scope

Found with FIX.905 (storage/caves/wide3/FIX905.md). The game draws a room larger than one cell (or at a scale other than 1) stretched by
its size (RectIndex.size_basis()), and a way's spot `at` is in that stretched frame, but its own shape is turned back to its true size
(LocalSpaceRoot.unstretch_by()). WayRules lays the spots in the room's frame as if a shape's units were room units: side_support() and the
against-the-wall spots (against(), moved_against(), place_against()) put a way's back on the wall in room units, so in a stretched room the
drawn way stands off its wall (or into it). The sides rows' window `at` ("in that room's own frame") may be the same class; not checked.

Fact and owner: way.vertical (WayRules), the room frame's converter (bake/way_records.py RoomFrame for the bake; the game's own in RectIndex)

## Acceptance

- In a 2x1 and a 1x2 room, a way leaned on a wall stands with its back on the wall as drawn; a contract test on synthetic stretched rooms.
- The sides rows' window `at` checked the same way, fixed if off.

## Validation

way_placement_smoke / a new smoke on synthetic stretched rooms; the FIX.905 census script for the real rooms (12 shell rooms; more outside the shell).

## Decisions and evidence

Caves, 2026-12-04; follow-up of FIX.905 (733d2ecc0).

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: none
Implemented: nothing yet
Validation: none
Next action: measure one stretched room's leaned way against its drawn wall (a probe), then give WayRules the frame's scale
Blockers / unverified: the size of the effect outside the cave shell
