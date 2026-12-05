---
id: "FIX.921"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.921 — Inventory does not work, or not when the character wears no equipment
## Goal and scope

The user, 2026-12-03, from their install on a second Windows machine (a development build; request bd3d7347, room Cockfighting Grounds (3930)):
"inventory either does not work at all or does not work wher i have no equ"

The inventory window shows nothing or does not respond, possibly only when the character wears no equipment. Reproduce with an empty equipment list (a naked character) and with items carried; check FIX.818 (the crash in EquipmentDoll.place_cells after looting) as a likely relative.

Picture: keep/finds/request-pictures/bd3d7347b78ad9bb518f8a4c93211a02.webp

## Acceptance

- With no equipment worn, the inventory opens, lists the carried items and every action on them works.
- A smoke covers the empty-equipment case.

## Validation

quick_gate; the related smoke.

## Decisions and evidence

Filed 2026-12-05 by hand from the Worker request (not a map edit, so not through finds.py accept).

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: look at the picture and reproduce
Blockers / unverified: none
