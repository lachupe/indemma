---
id: "BAKE.164"
kind: "bake"
status: "needs-verification"
priority: "P1"
area: "perf"
renamed_from: ["PERF.77"]
owner: "unassigned"
verification: {"measurement": "the clocks of the land step's log (room planes, side_land, join, windows) in the next cold bake against 24, 42 and 118 seconds before, with the same bytes of every land file in a replay of the join"}
topic_plan: "self"
fast_check: "the Python tests of the touched modules"
deep_check: "a replay of the join on a real case, then the next normal bake"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "7c73523226f8 2026-12-27"
landed_work: "1e405a85b0aa"
review: {"reviewer": "Fresh reviewer of the land cuts", "day": "2026-12-22", "sha": "b147d29763", "verdict": "land", "check": ["test_side_land.py", "test_height_grid.py", "test_planes_tiles.py", "test_bake_speedups.py", "test_stage_folder.py"], "measured": "old to new at load 7 to 9: A 11.9 to 0.75 s (real land, no store), B 21.3 to 6.6 s (real rooms), C 0.08 to 0.007 s and 119 to 3 MB a tile, D 15.0 to 7.6 s and 19.6 to 11.9 s (C, D made-up land of the real size)", "remaining": "wall time in a real bake; the join replay on the 13:00 bake's real case before the next bake; part 2 (joins on a window)", "source": "<storage>/bake-review-1221/checks/review/REVIEW-77.md", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "7c73523226f8 2026-12-27"}
stage: "live"
stage_note: "Missing to close: the rest of the work: wall time in a real bake; the join replay on the 13:00 bake's real case before the next bake; part 2 (joins on a window); a review of what landed (3103 commit(s) with changes after the judged b147d29763) \u00b7 planned: measurement \u00b7 the clocks of the land step's log (room planes, side_land, join, windows) in the next cold bake against 24, 42 and 118 seconds before, with the same bytes of every land file in a replay of the join"
---

# BAKE.164 — Planes and faces: the whole-map passes after the tiles run per piece on the pool, not on one core
## Goal and scope

In release stage 1 the planes and faces stage took 331.9 s at 1.5 cores of 12. The tile solve is parallel (109 s); the passes
round it run on one core over the whole map, each reading the land the pass before left: side facts and side kinds, the joins
between water reaches, sheet beds, pits, banks, closed and exit sides, arches, word cliffs, massifs. The join already keeps its
results as pieces (stage 2: banks 12/16 kept, ways 301/301, mouths 288/288); the others do not.

Wanted: a profile of the stage first (which passes hold the time), then the heavy passes cut into pieces that run on the
existing pool (`bake/piece_runner.py`) and are kept in the piece store like the join's. The bake uses processes, not threads:
there is no lock to remove; the cost is serial code and copying between processes.

Owned paths: the planes and faces stage and its passes (`bake/planes_faces.py`, `bake/water_joins.py`, `bake/banks.py`, `bake/face_kinds.py`).

Fact and owner: none new.

## Acceptance

- The profile (per pass: seconds, cores used) is written into this ticket.
- The stage's wall time on the test machine at least halves on a cold bake, with the same outputs.
- No pass reads another pass's half-written land: the order between pieces is stated and checked.

## Validation

The Python tests of the touched modules; the proof on the files of a kept bake, byte for byte where nothing shall change; the reviewed branch rides in the next normal bake (ADR 0524); timings warn, never fail.

## The profile (2026-12-11)

A replay of release stage 1's planes stage on scratch (the world of the pkg23 keep, base code ad7b574962, BAKE_JOBS=4, under cProfile;
the profiler's seconds, about 1.5 to 2.5 times the real ones). The stage's own process spent 627 s in all:
- waiting on the tiles: 155 s. That is the chain (PERF.76).
- the tiles' commits (planes_faces.write_world): 110 s, serial. 95 s of it was core_claims.own_points(), which scanned every room of
  the window for every room.
- the join: 175 s at 1 core. Mouths 78 (the building fronts 35, the across lookup's memo misses 36, the laying 25), ways 23,
  decks 20, banks 16, pits 9, wander_off 7, outlines 5.
- code_ran memo misses (close()): 44 s.
- the tiles' room records before the tiles: 40 s, serial.
- room planes: 42 s. Of that, the global solve is 22 s on one core.
- the 292 MB edge table: parsed five times, about 3 s each.
- the sea mask, walked texel by texel in Python: three calls, 1.5 s each.
- word cliffs 11, face kinds 12, contract 12, closed sides 9, side kinds 8, side facts 7, all at 1 core.
The release's own clocks (pkg25, stage 1): 374 s at 1.3 cores. Of that, tiles 171 at 1.7, join 118 at 0.9, room planes 27,
side kinds and side facts 12, word cliffs 11, face kinds 8, contract 7.
Full write-up: storage/bake-model/switch/speed/PERF77.md.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Stage 1: "clock after the planes stage: planes_faces_stage 331.9s x1.5"; stage 2 clock lines list the serial parts at x1.0. The reading of which passes are serial comes from the clocks, not from a profile. Related: PERF.76.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: profile the stage
Blockers / unverified: none

Slice 1 (2026-12-11, branch perf/77-planes-passes, worker): piece_runner.in_order(), a pass's windowed objects on the pool in today's
order. The word cliffs, the ways and the mouths run on it; with BAKE_PIECE_CHECK=1 a worker sees poison outside its boxes. Also: the edge
table parsed once per stage; a tile's commit finds each room's mates by lookups (core_claims.Mates); the tiles' room records made on
the pool; the sea mask built from runs of water; no memo on the across lookup. Merged: perf/code-ran-memo. Rule tests: each split
pass equals the one-by-one pass on made-up land, also checked; the mouths and the ways read their unchanged pieces back. Gate: failed
only on the base's known reds (elven_roof_smoke, test_way_sides_carried). Before: release stage 1, 374 s at 1.3 cores. After: still
to measure. The replay (the perf77 kit's replays.sh in the storage scratch: base-cold br-cold br-check base-warm br-warm) waits for a time with no package
running; it gives the before/after and the byte check against the base.

2026-12-17 audit: still open; slice 1 landed (pool passes, 70ab52c961 and others) but the after-timing and the halving of the stage wall time were never measured (ticket: "After: still to measure").

## Refresh 2026-12-22

Measured on 2026-12-21 (<storage>/bake-logs): with new planes code stage 1 spends 1,280 to 1,340 s in planes and faces at 1.5 cores (13:12, 15:07, 18:43); with nine changed rooms 273 s at 1.3 cores (16:53). The base here was 332 s with 62 tiles; machine load was not equal. The halving is not met. PERF.165 (bake pools), PERF.166 (masked land writes) and PERF.170 (huge pages), filed the same day, name causes; measure again after them.

## Slice 2 (2026-12-22): four cuts, seconds old and new

Branch `perf/77-land-step-cuts-1222` @ 799e58aacb. Four cuts in the land step take out work that changed nothing in its result, each a commit of its own. Seconds old and new, same base, machine and load: (A) the walked ways are tested in one call and only the steep ones graded (266fd6a66c, 576952e639): 35.5 s to 1.3 s on the last landing's 196 solved tiles laid side by side, 24,673 ways, 243 of them steep; with the store's part, on made-up land of the real size, 30 s with every way kept and 212 s with none to 3.1 s. (B) a round of the room planes solves only the parts that still move, each on its own arrays (65f4069fc6, 799e58aacb): 20.8 s to 6.3 s on the real rooms, 69,328 orders, 25 rounds. (C) a tile reads the kept land itself (f8c2b41f09): 0.13 s and 119 MB to 0.006 s and 3 MB for each tile solved, on made-up land of the real size. (D) the passes after the tiles parse each version of a document once and pack the land twice, not four times (fdb0755e2e): 15.2 s to 8.1 s for the 97 calls of a made-up stage on the last landing's `surface.json` and `world.json`. Still to measure, and only a bake can: the clocks of the next cold bake (room planes, side_land, join). The acceptance above, the stage's wall time halved, is not claimed here. Open for the second part: the word cliffs as objects, the passes by tile, the land's empty borders, the reaches without water.

## Slice 2 (2026-12-22): how the bytes were compared, and what a merge has to check

Every file of the stage keeps its bytes but for one field nobody reads: `planes_faces.json` `planes.worst_unmet` names every order no planes meet, not the first 20. Compared old against new on the same base: B on the real rooms, every plane, step, level, class and field of the report by its bits; A on the real tiles' land as the landing had its ways, again with 2,128 house ways among them, again with that land shaken until 3,651 ways were steep, and on 19 made-up lands; the whole stage, 32 files, on four made-up worlds of 12 tiles; the join, cold and with kept pieces, on a made-up case. 57 breakages on purpose each turn a test red. C and D have not seen the real land yet: their proof is a replay of the join on a real case (`MUME_BAKE_JOIN_CASE` on step 5 of the next bake, then `replay.py`). Git merged the House kit's ways, which have four grades to try, into cut A without a conflict and the result was wrong; 576952e639 corrects it and a test holds it, so run `tests.test_side_land` after the next merge. Once, the next bake runs 23 kinds of the piece store cold because their code changed. `planes.land.join.ways` and `planes.world.join.ways` are no kinds any more; their rows stay in the store until BAKE.139. Scripts, inputs and the full list: `<storage>/bake-review-1221/checks/perf77/FINDINGS.md`.

## Independent review 2026-12-22 · b147d29763 · Fresh reviewer of the land cuts

- reviewer: Fresh reviewer of the land cuts
- day: 2026-12-22
- sha: b147d29763
- verdict: land
- check: test_side_land.py, test_height_grid.py, test_planes_tiles.py, test_bake_speedups.py, test_stage_folder.py
- measured: old to new at load 7 to 9: A 11.9 to 0.75 s (real land, no store), B 21.3 to 6.6 s (real rooms), C 0.08 to 0.007 s and 119 to 3 MB a tile, D 15.0 to 7.6 s and 19.6 to 11.9 s (C, D made-up land of the real size)
- remaining: wall time in a real bake; the join replay on the 13:00 bake's real case before the next bake; part 2 (joins on a window)
- source: <storage>/bake-review-1221/checks/review/REVIEW-77.md
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Review notes 2026-12-23 (REVIEW-GROUP.md)

Review of the recording at 1fcabf728c (c7fec673d1, ab32992a81): reviewer judged LAND for the recording only, check test_join_case_capture.py (12 green), ticket stays open. NOT recorded as a review: ticket_review.py refused it with 'BAKE.164: the implementer may not review their own work'. Missing: the join replay on the real case (storage/bake-join-bake2, 30 files), the figures in the ticket, part 2. Clocks from the cold run 20261223-040255: planes and faces stage 247.7 s; room planes 19.3 (was 24), side_land 9.3 (42), join 65.1 s (118); more than halved against 21 Dec cold runs (1,280-1,340 s), not against the ticket's older base (332-374 s). Also minor: docs/contracts/bake-rules.md:394 still names PERF.77. Source: checks/morning/REVIEW-GROUP.md.

## Note 2026-12-27

New profile, step 5 of 20261226-235657-world, a real run: the join takes 60.3 s at 1.2 cores, the largest one-core lap left; decks 10.5, banks and valley 8.6, side_land.apply 7.1; the room plane solve 16.8 of which 10.1 is set-up. The join comes first.

## Note 2026-12-27

perf/bake-164-1227 @ 7c73523226, first slice, not gated: a deck asks only the doors that can reach it (each of 67 decks had worked out all 539 door thresholds). Replay of decks_stage on the kept land of 20261226-234039: 8.7 to 4.6 s, land and water hashes equal, two alternating pairs. Checked and small: JSON reloads (surface.json 0.25 s, heights.json 0.09 s a time; the profiler shows five times that). Next to look at, plain seconds of a replay: banks 8.2 (13 bands, one core: bend and cone), side land 9.2 of which about 2.5 is map and edge table that a real run already holds. Scripts: storage/bake-review-1221/bake-164.

## Note 2026-12-27

Second round, perf/bake-164-1227 @ d1d02b0d34: decks ask only doors that can reach their cell (decks replay 8.7 -> 4.6 s on a calm machine); the bank rule works only the columns near water (replay 11.5 -> 1.0 s), land and reports equal on three replays. Side land left as it is: most of its time is loading a real run already holds.

## Note 2026-12-27

Reviewed (review-164.md): code right, 18,828 made-up lands without a difference; its test findings are done in 1e405a85b0. The stage's cold-bake time (acceptance 2) stays open: this ticket does not close with the branch, although commit 7c73523226 says Fixes.
