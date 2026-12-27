---
id: "BAKE.231"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "every packed tile equal before and after; seconds, processor seconds and memory of step 8tp"}
topic_plan: "self"
fast_check: "tests/test_room_tiles.py, tests/test_room_tiles_stamps.py, tests/test_bake_recipe.py"
deep_check: "a full and a partial pack on a kept store, old against new"
---

# BAKE.231 — Room tiles packed one after another on one core: 113 seconds of the bake of 27 December, and nearly half come out the same
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: `bake/room_tiles/packed.py` (step 8tp) packs its tiles on the shared pool instead of on one core, with the same bytes. Say why tiles that come out the same were packed at all; fix it here only if the cause is small and sound, else it gets its own ticket.
Depends on: none.
Constraints: use `bake/shared/piece_runner.py` under the memory rule of `bake/shared/pool_size.py`; no new rows there (they wake every pool step). The parent alone writes the store. Compression level and bytes stay. One path only.

Fact and owner: none decided.

## Acceptance

- Every packed tile, every row of the rooms' tiles and the footprints are equal before and after, for a full pack and for a partial one.
- The result is the same with one worker and with several.
- The seconds, processor seconds and memory of the step are written before and after.

## Validation

Fast: tests/test_room_tiles.py, tests/test_room_tiles_stamps.py, tests/test_bake_recipe.py. Deeper: a full and a partial pack on a kept store, old against new.

## Decisions and evidence

Bake of 2026-12-27 02:48, step8tp.log: 113 s, user 81.8 s; 3104 tiles of 29,864 rooms redone, 1987 changed, 2384 the same, 6 removed.
To measure first: seconds in reading rows, `tile_bytes()`, compressing and writing.

## Handoff / resume

Updated: 2026-12-27 (Europe/Berlin)
Commit: none; start from perf/bake-184-1227 @ 8ca388a140
Implemented: nothing yet
Validation: none
Next action: the Antigravity bake worker measures first, then builds
Blockers / unverified: none
