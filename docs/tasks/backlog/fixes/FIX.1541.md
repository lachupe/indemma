---
id: "FIX.1541"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Tests role: wrap up and land"
verification: {"test": "drawn_ground_smoke is green on the baked world: no point of the land is cut with nothing drawn (14 places with a model); tests/test_ground_owners.py holds the rule on the made-up map"}
worker_size: "small"
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_ground_owners tests.test_land_inputs"
deep_check: "drawn_ground_smoke on the world of the next bake"
review: {"reviewer": "indemma-reviewer ae7316d081d062ffb", "model": "claude-opus-5-6", "day": "2026-12-23", "sha": "5b6f7efd7d", "verdict": "land", "check": ["test_ground_owners.py", "drawn_ground_smoke"], "remaining": "drawn_ground_smoke must be green on the world of the next bake; the reviewer did not see its result", "source": "side-session note fix1541-review-1223.md (report of the review agent)", "topic": {}, "recorded_by": "819225f0-1274-4b78-b599-2859edf6bafd"}
implementers: ["819225f0-1274-4b78-b599-2859edf6bafd", "Tests role: wrap up and land"]
stage: "handed-over"
branch: "fix/1541-land-under-place-models-1223@cdb2cb0ed243"
worktree: "tests-role-0992ac"
stage_note: "gate PASSED 12-23 23:13, handover check ok; for merge/next-bake-1224; drawn_ground_smoke must be green on the baked world"
assignment: {"session": "819225f0-1274-4b78-b599-2859edf6bafd", "name": "Tests role: wrap up and land", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "tests-role-0992ac", "branch": "fix/1541-land-under-place-models-1223@cdb2cb0ed243", "started": "2026-12-23T22:17:13Z"}
---

# FIX.1541 — The land is cut under a room that a tree or tower model hides: nothing is drawn there (22618, the big oak)
## Goal and scope

Request: found by the Tests session on 2026-12-22 while it landed PERF.164 (no words of the user).
Outcome: the land under a room that a place's own model hides (a miniature with a model: a giant tree, a tower) is kept, or something else is
drawn there, for as long as the model stands over the room and the body is outside.
Depends on: none. The same class for house models is FIX.998 (done) and FIX.1070 (frames).
Constraints: one rule for the rooms a model may hide (fact house.model_over, FIX.998); no special case for this one room.

Fact and owner: house.model_over (docs/contracts/facts.json); widen it or add a row for places, `tools/facts.py who model_over`

## Acceptance

- drawn_ground_smoke of branch tools/drawn-ground-game-world-1222 is green on the baked world: no point of the land is cut with nothing drawn.
- From outside, the ground round the trunk at 22618 (cell 499,-54, "Beneath a Big Oak Tree") has no half-cell hole.

## Validation

Test: drawn_ground_smoke in the version of branch tools/drawn-ground-game-world-1222 (red on 89cca6448a, 8 of 16 points). Not looked at in a picture.

## Decisions and evidence

- Room 22618 has a plate of its own, half a cell, 4.6 over the land of 10167. The land is cut for the plate. The place stands
  Tree_Trunk_Giant_Chamber.glb over its rooms, so the room's floor is hidden while the body is outside. The place has no ground of its own
  (FootRead.stands_on_land). The land inputs hold a room's land back only for house models (`model_over`), and 22618 is not among the 15 held rooms.
- 14 places have such a model in the baked world the game loads. Only this one has a hole on 89cca6448a.
- The test on main cannot see it: it lays the world out again through tools/found_gd/layout, where only 3 of the 14 places have a model.
  Any other test or tool that loads through LayoutPipeline is blind to the same 11 places. Not looked into further.
- Logs: `<storage>/test-review-1221/oak_probe.log` and `<storage>/test-review-1221/slow-smokes/drawn_ground/`.

## Handoff / resume

Updated: 2026-12-22 21:35 CET
Commit: test only, tools/drawn-ground-game-world-1222 @ a0f858b092367a14fb006b00c1fc4d3d4aff3ca3
Implemented: nothing yet
Validation: none
Next action: decide where the rule lives (the bake's land inputs or the game's detail cut), then fix; land it together with the test branch
Blockers / unverified: how much of the hole the trunk hides from the play camera

## Tests role 2026-12-23: proven on a trial folder

Branch fix/1541-land-under-place-models-1223 @ 896ea9cc3f. On a trial folder (the landed world of be9342e04f with only land_inputs.bin rebuilt by this branch's step code) drawn_ground_smoke passes: 16 rooms held, 0 points cut with nothing drawn in all 8 states. On the landed world itself it fails with 8 points at 22618. One room changes hands (22618), one plate cut less. Independent review of 5b6f7efd7d: READY, minor findings only. Needs the next bake (8o, 8i, 8f); acceptance is drawn_ground_smoke on that world.

## Independent review 2026-12-23 · 5b6f7efd7d · indemma-reviewer ae7316d081d062ffb

- reviewer: indemma-reviewer ae7316d081d062ffb
- model: claude-opus-5-6
- day: 2026-12-23
- sha: 5b6f7efd7d
- verdict: land
- check: test_ground_owners.py, drawn_ground_smoke
- remaining: drawn_ground_smoke must be green on the world of the next bake; the reviewer did not see its result
- source: side-session note fix1541-review-1223.md (report of the review agent)
- recorded_by: 819225f0-1274-4b78-b599-2859edf6bafd

## Handed to the coordinator 2026-12-24

In merge/next-bake-1224 @ cdb2cb0ed243. After the bake drawn_ground_smoke must be green (0 points at 22618). On the user's word the coordinator finds someone if it fails; the Tests role session ends.
