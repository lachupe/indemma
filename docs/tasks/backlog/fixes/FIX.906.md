---
id: "FIX.906"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "ways leaned on a wall of a stretched room and their distance from it, before and after"}
topic_plan: "self"
fast_check: "test_way_lean"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
landed: "679192e39489 2026-12-25"
landed_work: "64ea2aefd7d8"
review: {"reviewer": "fresh Opus reviewer, 24 Dec", "day": "2026-12-24", "sha": "64ea2aefd7d8", "verdict": "land", "check": ["test_way_stretched_checks.py"], "remaining": "after the bake: look at 37839 37443 3932 3191 109516; read ways_stand, ways_on_ground, ways_lean and the lid note", "source": "storage/topics/bugfixing-1223/review-906.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "679192e39489 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## State 2026-12-17 (old bugs batch 19)

Still open in today's code: the rules moved to Python with the ways port (W6b, 2026-12-11) and kept the class. bake/ways/room_slots.py
place_in_corner() and place_against() and bake/ways/way_lean.py side_support() / moved_against() lay `at` as
GRID_SIZE/2 - wall depth - shape size/2 in the room's frame, with no room dims or drawn scale (rg stretch|dims|scale|RoomFrame in
those files: none), while the game draws `at` stretched by the room's dims and the shape at its own size times the room's scale
(FIX.905 notes: plan spot = centre + dims*at, shape = scale*off). Back on the wall in plan wants
at = half - (wall depth in plan + scale*size/2) / dims per axis; how the wall's depth is drawn in a stretched room (stretched with
the view or turned back like a prop) is the one fact still to measure, then fits()/stairwell_rect() take the same frame.
Not fixed in batch 19: a multi-file change of the bake's way placement that moves ways in every stretched room (needs a bake and a
look); one fresh worker: measure one stretched room's leaned way and its wall (tools/room_nodes_probe.gd on a census room, e.g.
104839 or 118326), then give place_against/place_in_corner/side_support the bake's RoomFrame (bake/way_records.py) and a contract
test on synthetic 2x1 and 1x2 rooms; then the sides rows' window `at`.

## Independent review 2026-12-24 · 64ea2aefd7d8 · fresh Opus reviewer, 24 Dec

- reviewer: fresh Opus reviewer, 24 Dec
- day: 2026-12-24
- sha: 64ea2aefd7d8
- verdict: land
- check: test_way_stretched_checks.py
- remaining: after the bake: look at 37839 37443 3932 3191 109516; read ways_stand, ways_on_ground, ways_lean and the lid note
- source: storage/topics/bugfixing-1223/review-906.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

96 of 281 ways in 255 rooms larger or smaller than one cell move by more than 0.1 m, all to their wall as drawn; most in 37443 A Long Stair (down 17.28 m, up 14.71 m), 118907 Luminous Cave 12.86, 14 and 119445 Felak-Azan 10.28, 115782 Broken Stairs 8.62. No new stand or lean fault. Eleven ways now count as overlapping a person's spot, seven of them did before too, four came out of the wall. List: storage/topics/bugfixing-1223/b6-906-findings.md.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
