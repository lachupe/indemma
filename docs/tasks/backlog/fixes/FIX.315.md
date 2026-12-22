---
id: "FIX.315"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.315"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.315 — Threshold of Moria (16350): the marble stair to the Great Gates' terrace is drawn skewed, not straight up to the gate

## Accepted 2026-10-29

The user: "merge labels, signs and fixes". All of it was already on main (round-2 signs ef466bd35, the floor labels 9b32c84cd, the batch with FIX.312/313/315); accepted without a further look, closed.

## Goal and scope

The user, 2026-10-28, on a top-down screenshot of the Threshold of Moria
(storage/captures/user-2026-10-28/threshold-16350-stair-skew.webp): "Why is the stair not straight?"

The marble stair (the Threshold's `way_models`, laid by GroundWays as a "model" way from the Threshold's ground to the
terrace's edge, gate:hand:great-gates) runs at an angle to the gate and its terrace. It should run straight up to the
gate: its axis square to the terrace's edge, centred on the gate's door.

Suspects, not verified:
- The way is laid between the two rooms' points, not along the gate's axis, so any offset between the Threshold's
  middle and the terrace's edge point skews it.
- `ground_ways.gd` MODEL_GRADE: a pair closer than 31 degrees "steps the lower end back into its room". That step
  moves the foot toward the room's middle, off the axis.

## Acceptance

- A laid stair model between a pair in one frame runs along one axis, the upper room's edge normal (or the hand's
  stated facing). Its foot moves along that axis, never sideways.
- great_gates_smoke checks the stair's axis against the gate's facing (within a degree), as a rule on the model way,
  not a pin of this room.

## Validation

`tools/quick_gate.sh great_gates_smoke` plus a rule test on a synthetic offset pair. Captures off screen before and
after.

## Decisions and evidence

Related: FIX.313 (the batch's great_gates failures at the same stair: "head x 5805.19 (edge 5806.01)", width 10 not
9), and MAPEDIT.13 ("the marble stair climbs the whole storey to the terrace's edge"). Do both in one round.

- 2026-10-29: the second suspect, in a different form: not MODEL_GRADE's step itself, but its line. The flight ran from the
  head (the terrace's edge point) to the Threshold's own end (end_of() walked toward the room's middle by meet_floor()),
  so the step back followed that skewed line. Fixed with FIX.313 (details and validation there): model_ends() takes
  GroundWays.model_axis() (the upper room's edge normal) and moves the foot only along it; great_gates_smoke's
  square_to_edge() checks the plan and the drawn model within a degree and the foot not aside. On the combined trial
  the stair went from 10.66 degrees off to 0. A hand's stated facing is not read (no hand states one today).

## Handoff / resume

Updated: 2026-10-29 CET
Commit: fix/batch-2026-10-28 ef3b8314f
Implemented: the rule in GroundWays.model_ends(); the check in great_gates_smoke
Validation: great_gates_smoke red before (10.66 deg), green after, on storage/tmp/batch-1028/trial
Next action: lands with the batch (FIX.313); the user's look at the Threshold after the release
Blockers / unverified: no synthetic offset-pair test; no captures taken (off screen only on request)
