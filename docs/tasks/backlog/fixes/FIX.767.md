---
id: "FIX.767"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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

