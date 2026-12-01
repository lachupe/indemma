---
id: "FIX.375"
kind: "fix"
status: "open"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
---

# FIX.375 — Sides without an exit look open and walkable (Greenway hills, the Greyflood fields; MAPEDIT.345, 349, 369, 382, 403, 406, 407, 410, 411)
## Goal and scope

Sides of rooms with no exit read as open, walkable ground (Old East Road 117097 N/S, Rolling Hillocks 120267 N, Deep Valley 120799 S, Uneven Hillside 122636 S, the Greyflood field line 11482/11425/11426/11435/11432 S and W). A side without an exit must look closed (border, slope, brush) per FEAT.141/FEAT.155's exit and opening rules.

From the in-game requests MAPEDIT.345, MAPEDIT.349, MAPEDIT.369, MAPEDIT.382, MAPEDIT.403, MAPEDIT.406, MAPEDIT.407, MAPEDIT.410, MAPEDIT.411 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- Every listed side without an exit shows a closed side; the rule holds map-wide (side-look check), not per room.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none
