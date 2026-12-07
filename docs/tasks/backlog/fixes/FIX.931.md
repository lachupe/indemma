---
id: "FIX.931"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "ac450dc2068f 2026-12-06"
stage: "shots"
prove_by: "test_cave_shell_ways.py"
branch: "wide12/caves-wayfloor"
stage_note: "landed 2026-12-06; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

- After wide11bake (census over dedc11603): arrow_buried 93 (100 before); 105888, 115686, 115782, 115842 and 14554 clear; 60833 left.
- 60833, slice 2 (2026-12-05): the arrow lies 0.05 inside the room's west side, where 60837 (floor 1.53 higher) and 60838 (3.07) meet
  it. mesh.heights() blends the rooms' floors inside a room too, and stands_flat() only stopped the roll: the ground at the arrow was the
  blend, -3.57 against the floor -4.6. Fix: mesh.way_floors(): over a way's footprint and WAY_APRON round it the ground's base is its own
  room's floor, easing back over WAY_LEVEL. Probe on the landed world's space:dunland: -4.57 at the arrow now.

- After wide12bake (census over 6382f829c): arrow_buried 92; the floor rule cleared 60833 only. The census's measure was checked first
  (the Coordinator): no face facing down lies between any buried arrow and the top over it, so no ceiling or plate above is counted; the
  92 are real. 56 stand 0.1 to 0.9 under a rolled floor, 36 under the rock rim (2.2 to 2.9 over the floor).
- Slice 3 (2026-12-05): the ways up the shell only seats (`seat_only`: placed by another rule, way_records.shell_spots()) were left out
  of way_boxes(), so of stands_flat() and way_floors() too (since FIX.795 steps 1 and 2, no reason given): their ground rolled. Now in.
  Estimate on the landed world with the change (floor_field at each arrow, <storage>/caves/wide6/probe_estimate.py): of the 75 buried ends
  with a shell spot, 64 clear; 11 stand past the hollow in the rock (field > 0: 3160, 99388, 8595, 104828, 108048, 116782, 117166,
  117169, 119374 up; 111037, 118674 down hidden). 18 more have no shell spot (ways down another rule placed).

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: wide7/caves-arrow (landed in wide11bake); slice 2 on wide12/caves-wayfloor.
Implemented: the rim cut round a way down's arrow; a way's ground at its own room's floor (mesh.way_floors()).
Validation: tests/test_cave_shell_ways.py (the new rule fails without the change); probe of 60833 as above.
Next action: after the bake, the census (arrow_buried about 28); then the 11 arrows past the hollow (the hollow to reach a way's arrow) and the 18 with no shell spot.
Blockers / unverified: none.

### Slice 4 (2026-12-05, Blue Mountains, after wide14bake)

The census over the landed world (c55264ec7, `tools/vertical_ways_census.py --json`): arrow_buried 44 rooms, 45 ends (19821 has two),
not the estimated 28; ceiling lowered 92 -> 44 (tests/way_plate_ratchet.json). Sorted by the end record's `placed_by` and by depth
(clearance: about -2.2 is an arrow under the 2.5 rock cap, outside the hollow; -0.2 to -0.6 is an arrow under the rolled floor):

- **A. In the rock past the hollow, the hand-off's 11** (all still there): up 3160, 99388, 8595, 104828, 108048, 116782, 117166,
  117169, 119374 (`default`); down 111037, 118674 (`shell`). Slice 5: the hollow reaches a way's arrow.
- **B. Ways down placed by `linked`, 14 ends**: 786, 11612, 19821, 38112, 38116, 41092, 106309, 106513, 111727, 112181, 112193,
  112332, 116245, 119129. Deep (under the cap): 786, 19821, 106309, 106513, 111727, 112181, 112193. Shallow (under the floor's roll):
  11612, 38112, 38116, 41092, 112332, 116245, 119129. The hand-off's "ends with no shell spot": slice 6, into way_boxes() by one rule.
- **C. Placed by `default` outside group A, 12 ends**: up 101156, 111042, 111541, 123132, 7314, 12033, 122978, 19023; down 3159,
  115989 (deep); down 116557, 116468 (shallow). The same hollow-reach rule as A should take the deep ones; check after slice 5.
- **D. Placed by `shell` and still buried, 7 ends**: up 111525, 118958, 101824, 60210; down 115995, 10333, 60828; plus 19821 up
  (`well`). All deep. Slice 3 seats ways up on the shell; these sit outside it. Read one (60210 or 60828) before slice 5:
  either the shell spot lies under the cap, or the hollow is cut short of it.

Next action: slice 5 (A, C and D: the hollow reaches every way's arrow, one rule beside arrow_boxes()), then slice 6 (B).

### Slice 6 (2026-12-05, Blue Mountains, after wide16bake)

The census over the landed world (046365b4b): arrow_buried 44 rooms. Slice 5 cleared 108048, 111525, 116782, 12033, 19821 (one end)
and 7314; five ways up read newly buried (115697, 116042, 123187, 16441, 17668), all under the rock's rim. Three causes, one fact:
the rim and top over an arrow were cut for ways down only (`arrow_boxes()`), beside a second list for the hollow (`arrow_reach()`);
the shell's way list (way_records.shell_spots()) held ways up and the ways its rock's rule placed, not the ways down `linked` or
`default` placed (24 of the 44, all 11 under a raised floor); and a hidden way's arrow was left in rock for a patch that only level
exits have (secrets.py; 10333, 111037, 60828, 118674, 115995).
Change: shell_spots() holds every way up or down of a shell room (`seat_only`: not cut; `linked` also by placed_by "linked", so
seat_ups() moves it with its way up as set_shell() moves its record); one ways.arrow_boxes(place, storey) for every way, hidden too,
read by the hollow alone at ARROW_HOLLOW 2.0; the cut of the rim and top over a way down's arrow (ARROW_PARTS, ARROW_CLEAR) and
arrow_reach() deleted; facts row shell.way_clear forbids them. Measured by dry runs of the shell step over the 32 affected caves
(<storage>/caves/arrows16), against main's shell census on those caves (rim_step 155, open_edge 50, stray_shard 55):
a cut of the rim over every arrow gave arrow_buried 0 but rim_step 184 and open_edge 53 (notches); the hollow alone at 1.0 left 20
buried; the hollow alone at 2.0 gives 0 buried, rim_step 146, open_edge 50, stray_shard 54. piece_into_neighbour's ceiling lowered
to 3.

Next action: after the bake, the census over the whole world; arrow_buried to 0 and into the ratchet's `fail` list.

### Slice 7 (2026-12-06, Blue Mountains, after nb1206a)

tools/vertical_ways_census.py over the stored world of bc898b161: arrow_buried 0 of 4838 ends (44 before slice 6), piece_into_neighbour 3, opening_off_plate 390. tests/way_plate_ratchet.json: arrow_buried ceiling 0 and in `fail`, so a buried arrow fails the gate.
Next action: none; the ticket's pictures at acceptance.
