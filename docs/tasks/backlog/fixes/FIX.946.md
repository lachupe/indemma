---
id: "FIX.946"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "26aacfad8089 2026-12-18"
implementers: ["the session of 2026-12-17"]
review: {"reviewer": "fresh reviewer 2026-12-24", "day": "2026-12-24", "sha": "26aacfad8089", "verdict": "land", "check": ["test_world_bake.py"], "source": "<storage>/topics/bugfixing-1223/review-946.md", "landed": "26aacfad8089 2026-12-18", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
closed: "2026-12-24"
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

Updated: 2026-12-17 Europe/Berlin
Commit: fix/946-hand-lift-after-clamps-1217
Implemented: bake/land/room_heights.py adds a hand lift (heights.lifts) after the step clamps and the hills' faces, not
before them: the room is solved and clamped as if unlifted, then raised by its lift and held while one more clamp lets
the walked rooms round it take a step's excess. The lifts stay in `named` for the readings, the area solves and the silent
rooms as before. The dependency (feat/r2-C, the solve in regions) is on main.
Validation: tests/test_world_bake.py HandLifts (a made field with a spike at the lifted room: +1 ends the room exactly 1
over its unlifted end, no other room moves more than the lift, and every moved room stands a step's limit under a
neighbour; on main's code the room ended 6.86 higher and 36 rooms moved); the old hand-lift test passes; test_world_bake,
test_floor_guarantees, test_landform_field pass.
Baseline: data/world/bake.json heights.lifts is empty on main (2026-12-17), so no room of today's map moves; the list of
lifted rooms and their changes is empty and no pictures are wanted. 118647's +1 was worker C's experiment, never landed.
Next action: none beyond landing. A bake input changed (bake/land/room_heights.py), but the result is the same while no
hand lift is listed.
Blockers / unverified: none

## Capture

Capture rooms: 118647, 118646
Look from the south at the lifted room and its neighbour.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: unchanged room. 118647 and 118646 (rock terraces, stairs and the grassy hollow in all eight pictures) show no lifted room; the fix's own note says no hand lift is listed on main, so nothing the words describe can be seen in the game.

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118647-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118647-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118647-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118647-close.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118646-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118646-play-south.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118646-overview.png
- <storage>/ticket-shots/2026-12-18-164613/FIX.946/118646-close.png

## Refresh 2026-12-22

Landed 2026-12-17: 26aacfad80. No hand lift is listed on main, so nothing on the map shows the change and pictures cannot judge it. Reviewed before landing (the record did not say so): LAND (<storage>/ticket-analysis-1216/review-950-946.md). Open: the named check (tests/test_world_bake.py, HandLifts).

## Independent review 2026-12-24 · 26aacfad8089 · fresh reviewer 2026-12-24

- reviewer: fresh reviewer 2026-12-24
- day: 2026-12-24
- sha: 26aacfad8089
- verdict: land
- check: test_world_bake.py
- source: <storage>/topics/bugfixing-1223/review-946.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
