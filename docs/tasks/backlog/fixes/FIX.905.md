---
id: "FIX.905"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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
Commit: none
Implemented: nothing yet
Validation: none
Next action: write the converter and its test, then the census
Blockers / unverified: none
