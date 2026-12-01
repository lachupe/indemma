---
id: "FIX.374"
kind: "fix"
status: "open"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
---

# FIX.374 — Durin's Chimney model drawn at farmhouses, a forge and a cottage south of Bree (MAPEDIT.386, 389, 399, 422)
## Goal and scope

A Durin's Chimney shaft/model appears at ordinary rooms with a chimney: the Forge 119485 (199,-145), Field before a House 11285, By the Neglected Cottage 12077, The Old Tower Street 11541 in Tharbad. Likely a prop or feature chosen from the word 'chimney' in room text, matching the Moria landmark. Fix at the source: the landmark is placed only at its named rooms; a house chimney is part of the house model or a plain prop.

From the in-game requests MAPEDIT.386, MAPEDIT.389, MAPEDIT.399, MAPEDIT.422 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- No Durin's Chimney shaft outside Moria's Chimney rooms; a contract test forbids the landmark outside its named rooms.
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
