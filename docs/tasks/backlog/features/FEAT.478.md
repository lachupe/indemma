---
id: "FEAT.478"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.478 — Press and release bindings (+cmd / -cmd), combos that fire on the second key, held and switching effects

## Goal and scope

The user, 2026-12-03 (exact words):
"I guess we in general need counter strike like bindings system - on button press and on button up.
I actually requested support for button combinations like W+E.
I mean press W and hold, press E then either it already firest or waits for button release of both -> wield pounding weapons (analogue to my we alias, but since W is taken, i make it W+E binding)

But we should have som econtinuous effects possible or some switching commands possible on button press and button release"

Two-key combos exist (FEAT.45, done: the binding fires when both keys are released). New:
- a binding may have a press command and a release command (Counter-Strike's `+cmd` / `-cmd`), for held effects (show while
  held) and switches (one command down, another up);
- a combo may fire on the second key's press instead of on release (per binding), so W+E can wield the pounding weapons at once
  while W alone keeps its own binding (the user's `we` alias as W+E);
- repeat is never sent while held unless the binding asks.
One owner: InputBindings (FEAT.365's resolver); the keys window and `#bind` show and set press/release and fire-on.

## Acceptance

- `#bind` and the keys window take a press and a release command, and a combo's fire-on (press of the last key, or release of all).
- W held then E pressed fires W+E's command at once when so bound, and W's own binding does not fire.
- A press/release pair always sends its release, also when focus is lost while held.

## Validation

input smokes: press/release order, focus loss, combos both ways, the keys window lists them.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: a client worker after the UI package lands (FEAT.479 builds on it)
Blockers / unverified: none
