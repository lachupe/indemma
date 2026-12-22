---
id: "FIX.767"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.767 — Map tier: content and layout reds outside the blocks (hand table:feast, orc chest, figures in stairwells, first person, region, rectangles beside)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: the coordinator (outside the blocks).

- hand_edits_hold_smoke: "the hand placed table:feast, the room's props are [...]" in The Great Hall (97411), Durin's Hall
  (102665), A Hall Fit for Feasts (113426): the hand's feast table is not among the room's props.
- orcish_set_smoke: "An orc hold's chest is orc_junk_heap" fails.
- figures_ground_smoke: "an elf in 8264 (behind) stands stairwell".
- first_person_smoke: "32 is inside the room", "33 is inside the room", "a click picks the figure under the crosshair: -1".
- region_smoke: "Areas with no region: somewhere else (1 rooms)", "Every room that has an area has a region".
- rectangles_smoke: "real: beside(16085, east) is [], not [16173]" (16085/16173/16172 halves of cell (375, -112, 0)).
- chasm_smoke ("the turn below across the void (60842) is seen: 7%") belongs with FIX.639 (the chasm's shaft, cave shell);
  dressing_ratchet_smoke (Blue Mountains share 0.1304 over the ratchet 0.105) with FIX.537 (one wall dressing per complex).

## Acceptance

- each named smoke green or on its own ticket. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
  principle 2), not re-recorded.

## Validation

`tests/run_all.sh --no-cache NAME_smoke ...` for the smokes named above.

## Decisions and evidence

Logs: `stab/map-main/` and `stab/map-main2/` in the scratch folder (SCRATCH, machine.conf) (NAME.log), main 8aab442da, 2026-12-01, found by FIX.746.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing
Validation: the reds above on main 8aab442da
Next action: read the first named smoke's log and find the cause
Blockers / unverified: whether a red needs a bake to show its fix

2026-12-01 22:40, the Release build session (the Coordinator: "Refactor the cause, not per room"), branch
fix/hand-positions-lost: hand_edits_hold_smoke passes on main's map (11223 checks). Two causes, each fixed at its source:
- The 23 "the hand placed X" (the feast tables, the Troll Warrens' cauldron/shelf/bed, the Blue Mountains' counters,
  thrones, fountains, smithies, library shelves): a curator pass suppresses a kind (`table`) and places its own
  `table:feast` by hand in the same entry; MapOverlay._shown_items dropped the hand's own items with the suppressed
  kind. Fixed by FIX.774 (fix/hand-items-exact, ADR 0210: a hand item always draws; suppress and remove take only the
  words' items), which this branch is rebased onto; the same fix was found here independently.
- The 15 "newly lost" (Top of Lighthouse 1781, Hidden Perch 8193, Moria's Vestibule 38074 and 13 more): known lost
  places all along. data/lost_places_known.json holds 321 stable keys and 34 bare map ids from before the stable keys;
  the check compared stable keys only. OpsWhere.known_lost_rooms() reads each stored key as the layout does (server
  id, fingerprint or map id) and the test and tools/geo_tool.gd lost compare room ids through it. 7 places answered
  since were taken off the list (the test now names them).
Validation: hand_edits_hold_smoke passed on fix/hand-positions-lost (before: 24 failed checks; rerun on FIX.774's base); quick gate.

2026-12-01 23:45, the Release build session, branch fix/map-reds-767:
- orcish_set_smoke: green. The test kept its own copy of the orcish chest's models with "chest", a piece that went
  with FEAT.399's kit retirement; the rule names chest_wooden. The test now reads each kind's orcish models from the
  rule (rules.json kinds.<kind>.appearances.orcish: piece, then any).
- figures_ground_smoke: still red, cause not found. "an elf in 8264 (behind) stands stairwell" is AT REST (the test now
  says rest/walking and the height), steady at the same spot (feet y 100.8969) in every run. Ruled out by trials, each
  still red: (1) clear_floor()'s point in the crowd node's space passed to view.to_local() as world (now via
  world_of()); (2) a kept place not re-checked for wells in lay_floor()'s "keeps its place" path; (3) ground_view
  unset when place_people() runs (a lazy view_of() lookup); (4) the overflow rows (a warning there never fired). A
  push_warning() in the probe's fault branch printed nothing in the test run (warnings filtered?): use print() next
  time to dump occ.ground_view, in_well, _spot_of/_fight_at/_party_at for the elf. Suspects left: the fight or party
  places (RoomOccupantsFight.fight_places, RoomOccupantsParty.party_places) and nearest_free()'s source list.


2026-12-02 00:30, the Release build session, branch fix/map-reds-767:
- figures_ground_smoke: green. Printed from the probe: the elf had no floor place (_spot_of, _fight_at, _party_at
  empty) and stood in the overflow rows (row 0, 1 of 3). Dangerous Climb's ladder route keeps most of its floor clear
  (14 kept-clear rectangles), the crowd of 31 ran out of free places, and ordered_point() laid the rows with no well
  check; trial (4) above was wrong only because its push_warning() never showed. Fix at the source:
  RoomOccupantsFloor.in_well() is the one well test (clear_floor() uses it), and out_of_wells() moves any place given
  outside the floor's free places (the rows ahead, the rings round a hand's spot) to the nearest lattice place out of
  every well; ordered_point() and place_point() go through it.

2026-12-02 ~02:35, the Release build session, branch fix/region-767:
- region_smoke: green. The map's one room of MUME's area "somewhere else" is Inside the Battle Coach (123191), at Bree
  (its door east into the Chief of Bree's Office, 117700, area Bree); the area had no row in
  data/overlays/regions.json. It now has region bree (decided here: the coach stands at Bree; a later room of that
  area elsewhere takes a per-room row under `rooms`).
2026-12-02 ~02:10, the Release build session, branch fix/first-person-767:
- first_person_smoke: green, both faults in the test. (1) "32/33 inside the room" held the crowd within a fixed 7 units
  of the middle; they stood 7.04 off in a room whose floor reaches further. Now the room's own floor
  (walker.floor_rect()). (2) "a click picks ... -1": the click reached #select and picked the scholar (41), but
  #select sets the selection (TargetState.show(), the card's figure) and leaves the fight's target as it is; the test
  still read targets.selected. Now shown_id().
2026-12-02 ~04:00, the Release build session, branch fix/rectangles-767:
- rectangles_smoke: green. Its 7 reds were a list of named room pairs a hand squashed into halves of a cell, gone
  stale with later map edits (10140 now stands alone in its cell). Replaced by a rule over every room off whole cells
  (119 on today's map): on each side beside() names exactly the rooms whose rectangles stand across it, found over
  the whole storey (476 checks). check() now prints its failure (push_error does not reach a test's log).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 7576af9018 rectangles block, hand-positions block fixed; other smokes per record, unrechecked
