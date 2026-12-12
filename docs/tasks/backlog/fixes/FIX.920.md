---
id: "FIX.920"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e33d75ce0a4f 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

Updated: 2026-12-11 CET
Commit: branch fix/920-window-front
Implemented: DialogStack.front() is the one owner of window stacking (popup layer child order = opening order, same as Escape's order); WindowPlace.take, the sheet, the prompt (raise) and the room details window (now on the popup layer, its own layer 5 deleted) use it; fact row window.front; forbid test for move_to_front and a window layer of its own; tests/window_front_smoke.gd.
Validation: window_front_smoke, room_window_interaction_smoke, window_escape_smoke, test_hud_window_rules, facts check (see the commit report); no quick_gate (the coordinator gates).
Next action: coordinator gate and landing
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (e33d75ce0a 2026-12-11 FIX.920: one owner stacks the windows, the newest opened is in front); not re-verified by picture.
