---
id: "FIX.376"
kind: "fix"
status: "superseded"
priority: "P1"
area: "map"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.798"
superseded_by: "FIX.798"
closed: "2026-12-12"
---

# FIX.376 — Rooms named as hills drawn on flat land (Greenway hills, Small Hill by the Greyflood; MAPEDIT.350, 355, 366, 373, 415)
## Goal and scope

Rooms whose names or words say hill (Boulder-covered Hilltops 120256 E, Before a Wide Fissure 120483 N, Sloping Hill 120791 and the area round it, Rolling Hills 120978, Small Hill 11781) stand on flat land. Check why the relief reading gives no height here (the relief reading is the height prior everywhere).

From the in-game requests MAPEDIT.350, MAPEDIT.355, MAPEDIT.366, MAPEDIT.373, MAPEDIT.415 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- Hill rooms in these areas stand on visible rises; the fix is in the relief reading or its inputs, not hand heights.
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

## Covered by FIX.798 (2026-12-02)

This defect is one case of root-cause ticket FIX.798, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.798's proof must cover: when FIX.798 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.798

The hill rooms drawn flat are carried by land that follows the room's words; recheck the named hill rooms when FIX.798 lands. Closed 2026-12-11 in the Track C triage: duplicate of FIX.798.
