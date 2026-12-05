---
id: "FIX.931"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "wide7/caves-arrow"
---

# FIX.931 — A way's arrow stands under a cave shell's top (the closed shell raised it over 6 arrows)
## Goal and scope

A way's arrow (0.35 over its floor, the record's `arrow_off`) stands under the cave shell's floor or rock cap: the census class
arrow_buried (tools/vertical_ways_census.py; MAPEDIT.1260 118893, MAPEDIT.1262 118904: arrows in the stone). The closed shell of
wide5bake (bake/cave_shell/mesh.py, Caves) raised it from 100 to 104 rooms (6 new, 2 gone). A different class from FIX.930's
pieces in a neighbour room (the Coordinator, 2026-12-05).

Fact and owner: the shell's floor and caps are bake/cave_shell/mesh.py's (fact shell.hollow_closed); the arrow's spot is the way
records' (way_records.arrow_spot()). Find which writer moved: the shell's top over a way's mouth, or the spot.

## Acceptance

- No way's arrow under a shell top in made caves (a rule test on made rooms); the map's arrow_buried count falls.

## Validation

Rule test; tools/vertical_ways_census.py on the baked world; quick_gate.

## Decisions and evidence

- New since the census of 2026-12-04 21:41 (storage/caves/wide5/vw.json) on the stored world of dab6a89ba: 105888 (tunnel below the
  jagged boulders, hole, clearance -1.91), 115686, 115782, 115842 (Dol Guldur: slope -2.23, stairs -1.33, stairs -2.21), 14554 (natural
  entryway, slope -2.15), 60833 (Dunland, hole -0.68). Notes in storage/caves/wide6/FIX930.md.

- Cause (2026-12-05): all 6 are ways down whose arrow stands 0.18 to 0.25 units past the way's opening (hole_box()); 5 of them lie
  under the rock's rim (rim_cap), and 60833 under the floor. The shaft's cut (ways.cut_shafts() over shaft_boxes()) opens only the
  opening's box, so the closed shell's rim stood over the arrow. Fix: ways.arrow_boxes() cuts the rim and cap (ARROW_PARTS) within
  ARROW_CLEAR round each shown way down's arrow, and leaves the ground under it; the boxes are declared openings to the hole check.
- Dry run of the shell step, Dol Guldur alone (storage/caves/wide6/dry-dg): 0 holes, 2 folds as before; the census over it gives
  arrow_buried 0 for 115686, 115782 and 115842 (3 before).

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: wide7/caves-arrow
Implemented: ways.arrow_boxes() and the cut in step.built_parts(); rule test in tests/test_cave_shell_ways.py.
Validation: tests/test_cave_shell_ways.py 25 passed; the Dol Guldur dry run as above. 60833 (under the floor, not the rim) is not covered
by this cut: see after the bake.
Next action: gate, hand over; after the bake, the census's arrow_buried and 60833.
Blockers / unverified: none.
