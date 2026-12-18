---
id: "FIX.946"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bake reshaping"
---

# FIX.946 — A hand lift pins a room before the step clamps; apply it after them
## Goal and scope

Area: bake, room heights (bake/room_heights.py: hand lifts, clamp_steps, stand_faces).

A hand lift makes its room "held" in the step clamps: the room keeps its pre-clamp height plus the lift, and the clamps
push its neighbours up to it instead of letting the slope settle. So "+1" today means "pin here before the clamps".

Measured (worker C, `<storage>/bake-model/R2-C.md` section 6): room 118647 without the lift goes 67.4 -> 40.1 and its
neighbour 118646 54.8 -> 37.7. With +1, 118647 stays 68.3, 118646 ends 26.3 higher, and 283 rooms change.

Fix at the root, no special case: apply hand lifts after the clamps, so +1 is one higher than where the room would
otherwise end.

Fact and owner: room heights, owner bake/room_heights.py (`tools/facts.py who bake/room_heights.py`).

Depends on: the bake reshaping round-2 merge (the solve stage in regions, feat/r2-C).

## Acceptance

- +1 on 118647 moves it by 1, and its neighbours only by what the step rule needs.
- A one-time baseline lists every room with a hand lift and its height change, with pictures of the biggest movers
  before landing.

## Validation

A rule test on a made map: a lifted room ends exactly its lift above its unlifted solve; neighbours move only by the
step rule. quick_gate; the baseline list and pictures above.

Named checks: a new test: test_hand_lift_after_clamps.py (to be written by the fix: a lifted room ends exactly its lift above its unlifted solve, and neighbours move only by the step rule).

## Decisions and evidence

The user approved the fix, 2026-12-05 (verbatim): "Sounds good for the handlift".
Evidence: `<storage>/bake-model/R2-C.md` section 6.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after the round-2 merge, move the hand-lift application after clamp_steps in bake/room_heights.py
Blockers / unverified: depends on feat/r2-C

## Capture

Capture rooms: 118647, 118646
Look from the south at the lifted room and its neighbour.
