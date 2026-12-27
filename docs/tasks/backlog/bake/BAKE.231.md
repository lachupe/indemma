---
id: "BAKE.231"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "af654083-97a6-5dbc-ba28-41be259894a9"
verification: {"measurement": "every packed tile equal before and after; seconds, processor seconds and memory of step 8tp"}
topic_plan: "self"
fast_check: "tests/test_room_tiles.py, tests/test_room_tiles_stamps.py, tests/test_bake_recipe.py"
deep_check: "a full and a partial pack on a kept store, old against new"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
stage: "handed-over"
branch: "perf/bake-231-1227@5587ebae2c"
worktree: "mume3d-bake-231"
stage_note: "Ready for the coordinator, for the bake after the second one of 27 Dec; needs a bake. Sits on perf/bake-184-1227. Tiles are packed on the shared pool, the parent alone writes. A full pack of 3098 tiles on a copy of the real store: 81 s with one worker, 11 s with twelve, same bytes. The many unchanged tiles came from the step's own code change, by design. Reviewed by the Bake session; landing gate PASSED on this SHA."
assignment: {"session": "af654083-97a6-5dbc-ba28-41be259894a9", "name": "af654083-97a6-5dbc-ba28-41be259894a9", "machine": "archalpha", "worktree": "mume3d-bake-231", "branch": "perf/bake-231-1227@5587ebae2c", "started": "2026-12-27T07:35:11Z"}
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

## Note 2026-12-27

Delivered perf/bake-231-1227 @ 5587ebae2c (off perf/bake-184-1227 @ 8ca388a140). Root cause of 2,384 same tiles on 2026-12-27 02:48 (measure_bake_231_breakdown.txt): store journal seq 21119->23323 shows 3,580 payload rooms (718 tiles) actually changed, while room_tiles_packed ran with d.all=True because its own code key changed, forcing all 3,104 tiles into todo (714 changed, 6 removed, 2,384 unchanged -> same). When 8tp's own code does not change, packed.py already limits todo to payload/tile/family changes (intentional cache-safety behavior, no bug to fix). Full 3,098-tile read-only breakdown (measure_bake_231_full_ro.txt): tile_of 0.07s, read 15.19s (25.5%), decode 19.46s (32.6%), pack 4.64s (7.8%), zstd compress 19.10s (32.0%), wall 59.65s / cpu 45.21s, raw 145.7MB, comp 33.8MB. Change: bake/room_tiles/packed.py runs tile_bytes() across piece_runner.imap(..., chunk=16) sized by pool_size.workers_for(STEP, len(work)) (no pool_size.py edits), each forked worker opening a read-only Store(path, create=False) handle while parent alone writes kinds.TILE in sorted order; added RoomTilesPackedPool (1 vs 4 workers, full + partial) in tests/test_room_tiles.py. Real-store temp-copy benchmark (measure_bake_231_sbs.txt, temp copy deleted on exit): full 3,098 tiles (29,864 rooms): 1w wall 81.45s / cpu 50.72s / rss_self 234.7MB -> 12w pool wall 11.02s (-86.5%, 7.4x faster) / cpu 82.99s / rss_self 200.4MB / worker peak 62MB; partial 25 tiles (50 rooms): 1w 0.58s -> 12w pool 0.63s (worker peak 33MB); all tile (a90236f406f6e878) and tile_of (a16b6f6c8d5d9e87) hashes byte-for-byte identical across all 4 runs. Tests: ruff clean; 266 tests across 7 Python modules passed on arch; rented landing gate on vast-9950x PASSED in 141s (5/5 Godot, 40/40 Python, gate record on arch).

## Measured in the bake 2026-12-27

Step 8tp in real bakes on arch, nb2 (02:48) against nb3 (15:06): 113 s to 12 s, 3104 and 3099 tiles redone. The pool ran 12 workers.
