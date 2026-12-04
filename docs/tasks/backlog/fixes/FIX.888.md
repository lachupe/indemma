---
id: "FIX.888"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "39221c39696c 2026-12-04"
stage: "shots"
branch: "fix/climb-clip-race"
stage_note: "landed 2026-12-04, test-only: python3 tools/verify_tickets.py prove FIX.888 (no pictures)"
prove_by: "animation_people_smoke,riding_smoke,spammed_moves_gait_smoke,stairs_smoke"
---

# FIX.888 — stairs_smoke ladder climb read a frame late: a long headless frame outlasts the 0.13 s climb
## Goal and scope

tests/stairs_smoke.gd figure_checks() failed 1 run in 3 on the test machine ("ladder: climbing out plays the climbing
clip, not Walk"; it paused the coordinator's package bake1204). Owned path: tests/stairs_smoke.gd.

Fact and owner: figure.gait (EntityView.move_path()/stop_moving()); the climb clip is RoomWaysBuilder.climb(). No code
writer changes.

## Acceptance

- stairs_smoke passes run after run on the full map, headless.
- The test still fails if the walker stops starting the climb clip out of a ladder.

## Validation

stairs_smoke alone 5+ times, then quick_gate with stairs_smoke, riding_smoke, spammed_moves_gait_smoke,
animation_people_smoke and standard.

## Decisions and evidence

Instrumented runs (2026-12-04): the body was never missing ClimbUp_1m (the animator had all 297 clips and
clips["climb"] = ClimbUp_1m in failing runs too). No rebody happened either. The climb out of the ladder 103076 -> 103075 lasts 0.126 s
(RoomWays.way_seconds() share), and the frame before it on the loaded headless map lasted 0.131 s. Godot steps a
SceneTreeTimer (Later.after) and a Tween made during a frame by that whole frame's delta, so the climb's end fired in
the same frame and played Walk before the test read the clip one frame later. The walk's tween and the climb's timer
get the same deltas, so the game stays consistent (the figure is past the climb when Walk shows); only the test's
"one frame later" assumed a frame shorter than the climb. Fix: the test reads the clip in the frame confirm_room()
starts the walk and the climb.

Seen on the way, not fixed (a new finding): a fidget under way when a walk starts is not cut; when the walk ends,
stop_moving() -> BodyActions.resume() returns because `acting` is "fidget", so Walk keeps looping on the spot until
the fidget's timer ends ("then Walk" in the smoke's line). Bounded by the fidget's length; FIX.867's class.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: fix/climb-clip-race
Implemented: stairs_smoke reads the clip in the frame the climb starts.
Validation: see the branch's gate.
Next action: land.
Blockers / unverified: none.
