---
id: "FIX.931"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: none
Implemented: nothing yet (filed).
Validation: none.
Next action: after FIX.930 slice 2: read 115782 in the shell and the records, then find which writer moved.
Blockers / unverified: none.
