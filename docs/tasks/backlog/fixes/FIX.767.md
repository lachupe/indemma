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

2026-12-02 ~02:10, the Release build session, branch fix/first-person-767:
- first_person_smoke: green, both faults in the test. (1) "32/33 inside the room" held the crowd within a fixed 7 units
  of the middle; they stood 7.04 off in a room whose floor reaches further. Now the room's own floor
  (walker.floor_rect()). (2) "a click picks ... -1": the click reached #select and picked the scholar (41), but
  #select sets the selection (TargetState.show(), the card's figure) and leaves the fight's target as it is; the test
  still read targets.selected. Now shown_id().
