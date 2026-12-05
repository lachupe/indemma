---
id: "FEAT.512"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.512 — Wimpy from the HP bar: a click on the bar sets wimpy to that level; a button and a binding set wimpy 999
## Goal and scope

The user, 2026-12-03, from their install on a second Windows machine (a development build; request 6467d0db, room Junction on the King's Road (3911)):
"change request. clicking on HP bar should set wimpy to this level. there also needs to be a button and bind to set wimpy to 999"

A click on the HP bar sends `change wimpy N` with N the hit points at the clicked point of the bar; a button and a key binding send `change wimpy 999` (flee at once). Both are commands of the one command and binding system.

Picture: keep/finds/request-pictures/6467d0db2b3c2411f6bc9e87328d0854.webp

## Acceptance

- A click at a point of the HP bar sends `change wimpy` with that level, and the bar marks the wimpy level.
- A button and a default-unbound action send `change wimpy 999`.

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
