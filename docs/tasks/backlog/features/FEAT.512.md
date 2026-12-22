---
id: "FEAT.512"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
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

- The wimpy line on the hero's hit-point bar was already draggable (2026-10-15) and MUME's wimpy already reaches the
  client (MMapper.Char.Wimpy, .Stat, .Score through CharVitals.wimpy(); the session asks for it at login), so the bar
  marks MUME's own wimpy, not only the one set in this session. A press anywhere on the bar now takes the line there
  (VitalBar.grabs()), so a click is a drag that went nowhere: `change wimpy N`, N = round(share x max hit points).
  Like the drag, a click works once MUME has said the wimpy (no line to set before that).
- One path: the click and the drag call ModeBadges.ask_wimpy(), which `#change wimpy N` also reaches (facts row
  `char.wimpy.ask`, owner mode_badges.gd:ask_wimpy).
- The button: a small wimpy glyph (assets/ui/icons/buttons/wimpy-hp.svg) right after the hero's hit-point track,
  running the Command `#change wimpy 999` (UnitFrame.FLEE_AT_ONCE) through CommandRunner.run, as a cell or key does.
  The frame is 19 px wider for it. The same Command ships on no key; the Keys window binds it.
- MUME's help (https://mume.org/help/wimpy, read 2026-12-05) gives `change wimpy <value>` and `<value>%`, no upper
  bound; whether MUME takes 999 as is or caps it is not seen live. A wimpy over the full hit points is marked at the
  bar's right end.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: branch feat/512-wimpy
Implemented: click-to-level on the hit-point bar; the flee-at-once button and its unbound Command; tests/wimpy_bar_smoke.gd
Validation: wimpy_bar_smoke, status_line_smoke, unit_frame_smoke, badges_smoke, client_bindings_smoke pass on the laptop; quick_gate see the hand-over
Next action: coordinator: show the user the pictures (storage feat512), land
Blockers / unverified: MUME's answer to `change wimpy 999` not seen live; the button's look not yet judged by the user

## Current work 2026-12-15

The HP bar and button merged in `2d9800d027`. The live response to `change wimpy 999` and the visual check of the button remain outstanding.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (status board answer 4583334603ae, 2026-12-17 23:07):

> done
