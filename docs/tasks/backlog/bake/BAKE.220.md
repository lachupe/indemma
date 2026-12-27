---
id: "BAKE.220"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "the side plan of step 5 in the bake's clock falls with equal output"}
topic_plan: "self"
fast_check: "tests/test_side_pieces.py SidePlanCacheAndWords, test_room_reading"
deep_check: "old and new side plan, equal hashes"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-220-1226@a757e2844a"
worktree: "mume3d-bake-220"
stage_note: "tests/test_keyed_table.py follows the new reading of the skies. All Python tests that reach the changes of 220, 152, 164, 225 to 229 ran on the merged tree: no red that nb2 lacks; test_space_dump_overlay and test_step_folders_godot still waited for a Godot slot."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bake-220", "branch": "perf/bake-220-1226@a757e2844a", "started": "2026-12-27T04:27:31Z"}
---

# BAKE.220 — Step 5 reads the same map, rooms and world several times in one run and writes its large JSON with the slow encoder
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the side plan of step 5 (lap `story_finish, side_compose.extras`, 21 to 28 s at one core in every bake of 12-25 and 12-26) and the load of the
coarse bodies' world stop making what the same process has already made. Same bytes of every output.
What is known (profile of 2026-12-26, `storage/bake-review-1221/bake-220/plan.py`, 28.8 s wall at load 7, 42 s under the profiler):
- `room_reading.load(map)` runs 4 times in the side plan alone (7.4 s of 42), and again in the coarse bodies and the other callers of step 5.
- `plan_world.load_world()` is made for the coarse bodies and again for the side plan, 17.7 s of 42 (9.2 of it the desolation records, which a bake reads back).
- `write_sides()` uses `json.dump(doc, handle)`, whose encoder is Python: 3.5 s of 42; on heights.json `json.dumps` was 4 times faster with equal text.
- `words_of()` runs 28,595 times and most of the 2.6 million pattern searches: 6.6 s of 42.
Not in scope: `coarse_bodies.extras()`'s table copy (BAKE.219) and its marked table written and read again.
Constraints: docs/contracts/bake-rules.md. Memory of a result only through `code_ran.memo` (no bare functools memo); a caller that writes into a
shared result (`sky.stamp()` writes `mm[...]["sky"]`) gets its own copy or stops writing. Dependencies recorded for each step stay complete.

Fact and owner: none changes.

## Acceptance

- sides.json, masses.json and the pieces of step 5 equal the old ones on the shipped map; each step still records the files it read.
- Seconds of `plan.py` before and after, alternating, three runs each, with the load.

## Validation

Fast: the Python tests of the touched modules, tests/test_code_ran.py, `python3 tools/ruff_check.py check`.
Deep: `plan.py` and `storage/bake-review-1221/bake-219/coarse.py`, old and new, equal hashes. Then one independent review.

## Note 2026-12-26

perf/bake-220-1226 @ 13b1552f7e delivered to af654083: rented landing gate PASSED in 31s (35/35); combined in-process step 5 side_compose 18.7s -> 9.1s (-51.3%), total 39.5s -> 28.9s, all plan.py & coarse.py hashes equal.

## Note 2026-12-26

Review of 13b1552f7e: LAND AFTER FIXES. Wrong word match across a comma in words_of (0 differences on the shipped map, 290 of 300,000 made-up pairs); missing tests; states memo to go back. Side plan 25.1 -> 20.6 s, in one process 13.5 -> 7.8 s, equal hashes.

## Note 2026-12-26

perf/bake-220-1226 @ eaa78c2e2d delivered to af654083 after review-220 fixes (F1-F4); sides.json hash 8ac3aeb6b5af3127 unchanged; rented landing gate PASSED in 29s (35/35).
