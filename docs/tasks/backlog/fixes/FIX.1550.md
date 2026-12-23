---
id: "FIX.1550"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Claude fixer PERF.206"
verification: {"scenario": "a room's face is the same mesh whether built before or after RoomFill is ready: a smoke compares prepared and live face rows of every room, red on main"}
topic_plan: "self"
fast_check: "a smoke comparing RoomFill's prepared face rows with the live ones"
deep_check: "tests/instance_cache_smoke.gd"
review: {"reviewer": "Claude reviewer FIX.1550", "model": "claude-sonnet-5-6", "day": "2026-12-23", "sha": "140b2a9ee0", "verdict": "land", "check": ["face_rows_smoke"], "source": "second look: diff ab578446b5..140b2a9ee0 adds only the .uid; landing gate on the tip as reported by the builder: 5 of 5 smokes and 9 python modules passed; deep check instance_cache_smoke left to the run on main+branch after the merge into PERF.206", "held_by": ["Claude reviewer FIX.1550"], "answers": "HOLD at ab578446b5 met: tests/face_rows_smoke.gd.uid is committed at 140b2a9ee0, the only change since", "topic": {}, "recorded_by": "worker-reviewer-FIX.1550-a4d3342c"}
implementers: ["600aa1f2-7b96-4f46-aa5f-1519bc1db401", "Claude fixer PERF.206", "worker-fixer-PERF.206-ed06f680"]
stage: "handed-over"
branch: "fix/1550-face-rows@140b2a9ee0"
worktree: "mume3d-fix1550"
assignment: {"session": "worker-fixer-PERF.206-ed06f680", "name": "Claude fixer PERF.206", "machine": "archalpha", "worktree": "mume3d-fix1550", "branch": "fix/1550-face-rows@140b2a9ee0", "started": "2026-12-23T10:14:51Z"}
---

# FIX.1550 — A room's face is drawn from rows prepared by RoomFill or worked out live, and the two disagree (room 117616, 6 mm)
## Goal and scope

Request: Performance, 2026-12-23, answer to 2a6fa75e0c53 on the board: a bug of main found by PERF.206; fix it in one place both ways use, not a tolerance; find why the two differ and which is right against the baked height; lands before PERF.206.
Outcome: a face built from rows prepared by RoomFill and one built from rows worked out as the room is built are the same. Not here: PERF.206's look-ahead.
Depends on: none; PERF.206 waits for it.
Constraints: if the cause sits in the bake's data and not in RoomFill, stop and ask Performance.

## Acceptance

- On a test red on main, every room's prepared face rows equal its live rows (or a stated sample if the whole map is too slow).
- Room 117616's side 2 face has one height however the room was built.

## Validation

A smoke comparing prepared and live face rows; tests/instance_cache_smoke.gd.

## Decisions and evidence

2026-12-23, main 53801977dd: room 117616 side 2 (`Ground/Side2/Face/Rock`) is 2.000021 m tall from live rows (map_room_view.gd face_input) and 2.006250 m from prepared rows (room_fill.gd faces_of, FaceInput.of_room), with the same step, segment and piece in the same build. Main never shows it because it builds that room after RoomFill is ready. Which input differs is not found.

## Handoff / resume

Updated: 2026-12-23
Next action: own branch from origin/main; find the differing input.
Blockers / unverified: which input differs; how many faces differ on the whole map.

## Note 2026-12-23

2026-12-23: cause found: RoomFill's FaceInput.of_room took the baked tile floor; MapTerrain draws rooms by a building on RoomFloor.produce(). Fixed on fix/1550-face-rows @ ab578446b5 (RoomTiles.ground_row). face_rows_smoke: 27/370 faces differ on main's src, 0/415 fixed. A first version of the test showed 3 more in room 60846 that were its own fault (a finished view holds no catalogue). Gate and Sonnet review running. Cause is in RoomFill, not the bake's data (bake.needs: fresh).

## Independent review 2026-12-23 · ab578446b5 · Claude reviewer FIX.1550

- reviewer: Claude reviewer FIX.1550
- model: claude-sonnet-5-6
- day: 2026-12-23
- sha: ab578446b5
- verdict: hold
- check: face_rows_smoke
- source: <storage>/tmp/claude/Claude-reviewer-FIX.1550/FIX.1550/review.md: tests/face_rows_smoke.gd.uid not committed, landing gate fails; code and test otherwise pass
- holders: Claude reviewer FIX.1550
- recorded_by: worker-reviewer-FIX.1550-96df09e2

## Independent review 2026-12-23 · 140b2a9ee0 · Claude reviewer FIX.1550

- reviewer: Claude reviewer FIX.1550
- model: claude-sonnet-5-6
- day: 2026-12-23
- sha: 140b2a9ee0
- verdict: land
- check: face_rows_smoke
- source: second look: diff ab578446b5..140b2a9ee0 adds only the .uid; landing gate on the tip as reported by the builder: 5 of 5 smokes and 9 python modules passed; deep check instance_cache_smoke left to the run on main+branch after the merge into PERF.206
- held_by: Claude reviewer FIX.1550
- answers: HOLD at ab578446b5 met: tests/face_rows_smoke.gd.uid is committed at 140b2a9ee0, the only change since
- recorded_by: worker-reviewer-FIX.1550-a4d3342c
