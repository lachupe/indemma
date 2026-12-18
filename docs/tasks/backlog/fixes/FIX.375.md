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

Named checks: a new test: test_closed_sides_look.py (to be written by the fix: every side without an exit draws a closed side, as a rule over all rooms).

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

## State 2026-12-17 (old-bugs pass, batch 4): open, skipped

Not a small fix: the bug class (a side with no exit reads as open ground) is the closed-side look across land stages, owned by
FEAT.226 (landform field: "every closed side gets a face or a slope that reads closed"; it names this ticket as one it closes) and
FIX.1193 (an exit opens its side, a side with no exit shows a blocker, never a bare gap; depends on this ticket). Rules: ADR 0035
(a closed side is natural land), 0052 (exits alone decide passage), 0053 (a closed side between different land is abrupt; inside one
body of connected rooms the land stays smooth). The same-land case (the Greyflood field line, field against field with no exit)
is not settled by 0053 rule 6 ("the side follows the words"). Next: FEAT.226's hills phase with a bake; no second system here.

## Capture

Capture rooms: 117097, 120267, 120799, 11482
Look from the south at the north side of 117097, then from the north at the south side of 120799.
