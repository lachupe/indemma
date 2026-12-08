---
id: "FIX.905"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "733d2ecc0fc2 2026-12-04"
asked_user: "2026-12-08 733d2ecc0fc2 80fb321783071f93 the user decided 2026-12-08 to skip pictures for these tickets and take them to his acceptance page"
stage: "user"
---

# FIX.905 — Cave shell cuts a way's opening off the game's spot in rooms larger than one cell (104839: 4.1 apart; the record's at read unstretched)
## Goal and scope

The cave shell cuts a way's opening off the spot where the game draws the way, in any shell room larger than one cell. 104839 (a room two cells wide, rect 503.5..505.5): the game draws its way up at plan x 8080.2, the bake cut the ceiling opening at 8076.1, 4.1 apart; the rope rises into whole rock. Two readings of the record's `at` (offset from the room's middle): the game reads it in the room's own frame, which MapRoomView draws stretched by the room's size (RectIndex.size_basis()); the bake reads it as plain plan units (bake/cave_shell/ways.py shaft_boxes(), up_boxes(), seat_ups(): cx + x0, through bake/way_records.py placed()/hole_box()). They agree only for 1x1 rooms.

Fact and owner: way.vertical's record (`at`, ways.json.gz) read by the shell: one converter in bake/way_records.py from the room's frame to plan units

## Acceptance

- One converter (room frame -> plan units by the room's size) used by every shell reader and by seat_ups() writing the seated spot back.
- A census of the shell rooms whose cut moves; 104839's opening over its rope.

## Validation

tests/test_cave_shell_ways.py with a 2x1 room; the census; the package bake.

## Decisions and evidence

Found by the FIX.879 round-3 worker, 2026-12-04 (storage/caves/wide3/FIX879.md, class C; probes in storage/caves/wide3/).

## Handoff / resume

Updated: 2026-12-04 (Europe)
Commit: this branch (wide3/caves), the commit carrying `Fixes: FIX.905`
Implemented: bake/way_records.py RoomFrame (room frame <-> plan: spot = centre + dims * at, shape offsets = scale * off, normals by the
inverse stretch), the one reading: placed()/piece_box()/hole_box()/arrow_spot() take the room's frame; Room.way_frame (bake/cave_shell/rooms.py,
the frame row's scale r[6]); the shell's shaft_boxes()/up_boxes()/seat_ups()/lean_back() and mesh.stands_flat() read through it, seat_ups()
writes the seated spot (and the support's spot) back through its inverse; the unstretched `cx + x0` and finish()'s plan boxes (`footprint`,
`opening`, the spot plus unstretched offsets) deleted; tools/vertical_ways_census.py reads through it. facts.json way.vertical: reader
RoomFrame, forbid on the shape offset keys outside bake/way_records.py and WayRecords.
Validation: pytest tests/test_cave*.py test_way*.py test_vertical*.py test_fact*.py (188 passed); facts check clean. Census of data/world's
records (<storage>/caves/wide3/fix905_census.txt): 13 shell ends in 12 rooms move (10 cut, 3 seat only), 104839's way up 4.10 (8076.1 -> 8080.2,
over its rope), at most 14.28 (117968, 3x3).
Next action: the package bake (the coordinator); then 104839's opening over its rope.
Blockers / unverified: no bake run (workers do not bake). WayRules itself lays shapes in the room's frame unstretched (side_support(), the
against-the-wall spots): in a stretched room the rules' support spot and gaps are not plan distances (a rules-side class, not this ticket).

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): All four pictures look down on 104839 with the cave roof taken off. The rope rises at the up arrow, but no picture shows the ceiling opening, so it cannot be checked whether the hole is over the rope. The cave is also dark.
Missing view: 104839 Underground Tunnel, lit: eyes at standing height beside the up arrow and rope in the room's east part, looking up at the ceiling, so the rope and the opening it goes through show in one picture. Add a second view from the room's west end at eye height.
