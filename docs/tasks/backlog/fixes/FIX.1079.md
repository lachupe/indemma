---
id: "FIX.1079"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5e1b1ffa359a 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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

Cause (2026-12-11): rider and mount were already one motion (a rider's moves go to its mount, whose steps seat the
rider, EntityView._carry() -> BodySaddle.follow_mount()). The split was the first-person eye: FirstPersonView eased
the camera towards the rider's eyes (FOLLOW = 18, an exponential follow) and read the rider in its own _process,
before the SceneTree steps the move tweens. At a step's pace the eye trailed the rider by up to 2.86 units; the rider's
body is hidden in first person and the horse is drawn, so the horse ran ahead. Notes: riding1079-notes.md among the storage scratch hunt notes.

Fix: EntityView signals `placed` from _carry() and a rider from follow_mount(); FirstPersonView.follow() sets the
eye at eye_of(target) on that signal and each frame. The eased follow (FOLLOW, SNAP_DISTANCE) is deleted. Facts rows
figure.saddle_seat and view.first_person_eye.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: this branch (fix/fps-riding)
Implemented: eye set with the rider, no easing; facts rows; tests/riding_eye_smoke.gd (fast tier)
Validation: riding_eye_smoke red on main (eye 2.861 off, saddle 2.861 ahead), green on the branch (eye 0.000,
saddle 0.007, seat 0.011); eye_height, exit_lines, bed_stingers, spammed_moves_gait smokes green; quick_gate on the last commit
Next action: land; look in first person while riding
Blockers / unverified: not seen live; the eye now jumps with a snap across a door (it eased before)

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (5e1b1ffa35 2026-12-11 First-person riding: the eye rides with the rider, the horse no longer); not re-verified by picture.
