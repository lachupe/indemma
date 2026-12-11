---
id: "FIX.1079"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1079 — First-person riding: the horse runs ahead of the rider; rider and mount do not move as one
## Goal and scope

The user, 2026-12-11: "A fix is needed for riding in fps - the horse sort of runs in front of you, you others i guess do not move as a unit"

In first person, while riding, the mount moves ahead of the camera/rider instead of carrying them; the rider (player and,
the user guesses, other riders too) and the mount are moved by separate motions. Owned paths: src/runtime/bodies
(body_saddle.gd and the mount/rider motion), src/runtime/app/camera_controller.gd (first-person eye). Related:
FIX.608 (saddle seat on Tripo steeds).

Fact and owner: to be named (`tools/facts.py who src/runtime/bodies/body_saddle.gd`): one owner moves rider and
mount as a unit.

## Acceptance

- A rider and their mount move as one body: one motion drives the mount, the rider sits in its saddle every frame,
  for the player in first and third person and for other riders.
- In first person the eye sits at the rider's head on the mount; the horse never runs ahead of the camera.
- A smoke walks a mounted figure along a way and checks the saddle-to-rider offset stays fixed every frame.

## Validation

New smoke; quick_gate.

## Decisions and evidence

Filed from the user's report above.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: find the cause
Blockers / unverified: none
