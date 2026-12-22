---
id: "FIX.365"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.365 — The land code (room_planes, planes_faces) depends on Python's hash seed; make it order-independent
## Goal and scope

The land code (`bake/room_planes.py`, `bake/planes_faces.py`) gives the same result only under PYTHONHASHSEED=0:
`planes_faces.py` asserts the pin, and every bake entry sets it. Make the code order-independent (sort where a set or dict
of unordered keys is walked) so the seed no longer matters. It may move bake bytes, so it needs its own trial.
Found by the test audit (2026-11-03); `tools/py_tests.sh` now gives the tests that skip without the seed the bake's seed.

## Acceptance

- The land code's output is identical under several different hash seeds.
- Any change to the bake's bytes is trialled and accepted before landing; then the pin and the runner's seed can go.

## Validation

A bake trial; tests/test_shores.py and tests/test_updown_steps.py under a random seed.

## Decisions and evidence

Measured 2026-12-03 (UI Fixes) on the day's release snapshot run (planes stage over a block from its `write` world, its surface inputs;
every file the stage wrote hashed; tools/planes_seed_identity.py is that harness): seeds 0, 1, 2 over 134..203 x -118..-49, seeds 0 and 3
over 29..98 x -83..-14 (the west coast and the sea) and 449..518 x -188..-119 (the mountains), 12 of the 64 tiles with the whole-map room
planes, massifs, word cliffs, the join, beds, pits, banks and mouths: the same bytes in all 20 files the stage wrote, and planes_faces.json
the same but its timings. One tile's 17 region steps (tools/planes_tile_replay.py dumps), seeds 0-2: the same arrays. The order leaks
the ticket feared were closed one by one before (FIX.661's story sort, the sorted id lists of room_planes and planes_region); nothing left
to sort.

## Handoff / resume

Updated: 2026-12-03 23:30 CET (UI Fixes)
Commit: fix/hash-seed-365
Implemented: planes_faces.py's import assert (PYTHONHASHSEED must be 0) removed; the 30 tests that pinned the seed for that import or
skipped without it now run under Python's random seed (tools/py_tests.sh no longer gives them 0); tools/planes_seed_identity.py, the
byte check under several seeds.
Validation: the changed test modules under seeds 0, 1 and 7: the same results; quick_gate on the branch.
Next action: after the combined build that carries this is accepted, a bake without the entry pins (world_bake.py, surface_bake.py,
planes_faces_stage.py, baseline.sh, stale.RUN_KNOBS), checked with tools/planes_seed_identity.py; then remove them.
Blockers / unverified: 52 of 64 tiles not sampled; the stages before the planes (read to write) not sampled (they keep their pins).
Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Raised to P0, the floors' one owner (the coordinator, from Fable's review of 2026-12-03)

A room's floor is the bake's most contested fact and had no registry row: the first solve, the story, FIX.841's exact pass, the fine
stage's keep and water levels, the frames' land, a miniature's seat and the planes solve all write it, and a later pass undoes an earlier
one's guarantee (HS.706 in the doors package: the water's bank took a hand's floor down). Done on fix/floor-guarantees (UI Fixes):
row `room.floor` (owner bake/story.py, the later writers listed, state open) and ONE read-back at the end of the bake
(bake/verify.py guarantee_faults(): every bound the story gave, heights.json story.guarantees, read back from the final floors, listed by
kind). This ticket's own cause (the land code's order depends on the hash seed) is the first thing that read-back makes visible bake to
bake. Acceptance, as kinds of that list: FIX.533 (the ledges' notch lost to later passes), FIX.607 (prior relief rising in a room's own
cell), FIX.618 (the planes solve's ground peaks), FIX.366 (miniature rooms off the land). Each is closed when its kind reads 0 broken on a
release, and the writers the row lists are folded into the owner one by one (Fable: then delete the step rounds for the exact pass).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: 7d4992de76 (12-03) removed planes_faces hash-seed assert; ticket remains as P0 owner of read-backs (FIX.533, 618, 366)
