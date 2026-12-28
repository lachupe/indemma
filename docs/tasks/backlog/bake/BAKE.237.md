---
id: "BAKE.237"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.237 — Convert the 133 dwarf-site hand lines to the exact form and lower the legacy ceiling back to 402
## Goal and scope

Request: the user, 2026-12-28 12:25, to the Bake session: "Allow 535 for now": the dwarf halls go into the day's bake, the lines are converted from the baked world and the ceiling is lowered back.
Outcome: the 133 legacy lines that FEAT.844/849 added to data/overlays/readings.json are exact anchored lines with equal placement; tests/hand_lines_legacy_ratchet.json is 402 again.
Constraints: ADR 0210; docs/manual/curate-rooms.md.

## Acceptance

- The count of legacy hand lines is at most 402 and the placed pieces of the 50 rooms are where they were.

## Validation

tests/test_hand_lines_legacy.py; tools/props_placed_dump.gd then tools/props_freeze.py, dumped again to show equal placement.

## Handoff / resume

Updated: 2026-12-28
Next action: after nb5 is on main, dump, freeze, dump, lower the ceiling.
