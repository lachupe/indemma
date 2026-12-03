---
id: "FEAT.479"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.479 — Stat peek: a held button sends stat and turns the lower-right corner into MUME's stat text with our effect icons

## Goal and scope

The user, 2026-12-03 (exact words):
"One more smart idea:

the right lower corner panel should repeat behaviour of the room info panel

we need a button to press (stat button), which sends stat command, receives, parses and then converts the right lower corner panel into almost mume output text panel

it prints the stat output, but augments it with our icons for the effects on the left side of each effect.

Another wish. Send the command and trigger everything on button press, hide the panel on button release or a few seconds after showing it. whatever comes first, but at least X seconds (i think 3 is good)"

A Stat button (and a key, through FEAT.478's press/release binding): on press it sends `stat`, reads MUME's answer (the
character sheet's reader already parses it: one owner, no second parser) and turns the lower-right corner (StatusCorner,
from the UI package) into a panel of MUME's stat text, like the room info panel shows MUME's room text, with our effect icon
left of each effect line (the same icons the effects row uses, CharAffects). On release, or after a few seconds, the
corner goes back, whichever comes first, but it stays at least 3 s ("i think 3 is good").

## Acceptance

- Press: `stat` sent once; the corner shows the answer within a frame of it arriving, each effect line with its icon.
- Release before 3 s: it stays until 3 s; held longer: it hides on release; never held: it hides after the timeout.
- The corner's own rows come back as they were.

## Validation

A smoke feeding a recorded stat answer: lines, icons, the 3 s floor, release.

## Answer 2026-12-03 (Fable's plan, `<storage>/fable-1203-review/PLAN.md`)

Fable proposed Keypad Plus held. The user: "I had keypad enter for that". Decided: Keypad Enter held is the stat
peek (also while typing); the main Enter sends the command line; the on-screen Stat button stays; rebindable.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after the UI package and FEAT.478
Blockers / unverified: none
