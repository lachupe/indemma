---
id: "FIX.920"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.920 — The bug-report window opens behind other dialogs (and tell and other windows will too): one rule for which window comes to the front
## Goal and scope

The user, 2026-12-03, from their install on a second Windows machine (a development build; request a91b3a24, room Cockfighting Grounds (3930)):
"bug report is hidden behind other dialogs, same will happen with tell and others"

A newly opened window (the bug report, a tell, any dialog the player asked for) can open behind windows already open. Remove the class: one owner decides the stacking order; a window the player opens or that needs an answer comes to the front.

Picture: keep/finds/request-pictures/a91b3a242ac250945b630ab0becf7036.webp

## Acceptance

- Opening the bug report, a tell or any dialog while others are open puts it in front.
- A rule test opens each window kind over the others and checks it is on top.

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
