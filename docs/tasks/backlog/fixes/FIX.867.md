---
id: "FIX.867"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.867 — Moves spammed on a mount: the figure reaches the last room in ~300 ms, then the horse keeps running on the spot
## Goal and scope

The user, 2026-12-04, live, riding in a city: "If i spam east, east, east the char moves to the last room within some
300ms in the city and then stands in the last room "running" on the same spot (on the horsie)". The mount's run
outlasts its move: the gait clip keeps looping after the figure has arrived.

Fact and owner: the figure's gait while it moves: src/runtime/bodies/entity_view.gd:move_path() and _stopped() (the
mount walks for its rider: move_path() hands the rider's path to saddle.mount).

## Acceptance

- However fast moves come, a figure (a mount with its rider too) that has arrived shows no gait; the gait ends with the
  last move, by one rule: every way a move ends or is cut (finished, killed by the next move, a snap, a zero-length
  move, a fall) goes through one stop that clears the gait and resumes the pose.
- A test feeds several moves in a few frames to a mounted figure and checks it stands (or rides) still at the last spot.

## Validation

A smoke (rooms/walker or bodies), then the user's look live.

## Decisions and evidence

- Read so far (2026-12-04, not reproduced): motion.kill() at five sites (entity_view.gd move_path twice, snap, the
  fall in set_pose; body_saddle.gd set_mounted) ends a move without _stopped(), leaving _gait and gait_scale set;
  set_hurry() and set_water() replay _gait while moving(). Walker.size_at_door() runs a tween of its own per step.
  Which path leaves the clip looping is open: reproduce first (several move_path() calls on a mount within ~0.3 s,
  also with the hurry flag and a door-size tween in between).

## Handoff / resume

Updated: 2026-12-04 CET
