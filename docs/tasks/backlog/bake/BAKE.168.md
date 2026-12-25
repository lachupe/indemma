---
id: "BAKE.168"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.174"]
owner: "unassigned"
verification: {"measurement": "step 8f's log of the next bake that draws all 678 far tiles: its seconds against 405 and 498 before, with cover fields, drawing and packing on lines of their own"}
topic_plan: "self"
fast_check: "tests.test_far_levels, tests.test_cover_field, tests.test_step_folders"
deep_check: "the next bake that draws all far tiles; compare the tiles"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "18ab57e2c18a 2026-12-22"
landed_work: "18ab57e2c18a"
review: {"reviewer": "Fresh reviewer of four tickets", "day": "2026-12-22", "sha": "49b6781bc8", "verdict": "land", "check": ["test_far_levels.py", "test_step_folders.py", "test_cover_field.py"], "measured": "plant cover of 678 far tiles 352 s on one core before, 149.9 s on two workers after; compression 33.3 s, packing 61.6 s; 678 of 678 tiles byte-equal", "remaining": "8f's log of the next bake that draws all 678 tiles, against 405 and 498 s before", "source": "<storage>/bake-review-1221/checks/review/REVIEW-FOUR.md; its condition, eleven Godot tests, green at 08:05", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "18ab57e2c18a 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.168 — The far view works out its plant cover on one core: 352 of 405 seconds, logged as drawing
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Is it workin in parallel?" and "Where are the bottlenecks and how to speed them up, resolve radically?"
Outcome: step 8f (far tiles) works out the plant cover of its tiles in small blocks on all the cores the pool allows, its log tells that work and the graphics
card apart, and only the scripts the drawing runs can wake it.

Cause, three parts:
1. *One core.* `draw()` in `bake/far/far_levels.py` calls the cover field tile after tile before Godot starts. Tiles do not depend on each other, and step 7c sends
   the same formula through the pool (`cover_field.py`, `piece_runner.as_done`). A tile goes in whole, so much of the time is fresh memory.
2. *A log line that hides it.* The clock starts before the cover fields, and the line calls everything "drawing on" the graphics card. BAKE.127 (far tiles without
   Godot) was built on that number.
3. *A code key that is too wide.* Seven words in `src/shared/map/world_surface.gd` and `bake_folder.gd` pull the whole map model into the key: 61 scripts, 17 needed.
   So a door or prop rule redraws the far mountains. The guard in `tests/test_step_folders.py` looks in other folders and stays green.

Depends on: none. Related: BAKE.127, BAKE.105 (the prop rules), BAKE.165 (what a pool worker costs in memory).
Constraints: the same bytes in every tile; ADR 0312 (the far view is shipped, not drawn in play), ADR 0140 (workers do not bake). `bake/surface/cover_field.py` is in
step 7c's key too: a change there runs 7c once. The three parts land together, since each makes all tiles cold once.

Fact and owner: none decided.

## Acceptance

- A cold run of 8f uses the cores the pool allows for the cover fields, and packs its tiles in the same pool.
- The log names the seconds of the cover fields, of Godot and of the packing one by one.
- A change of a prop rule or a door script the drawing never runs does not wake 8f. A test pins the scripts that may stand in its key.
- All 678 tiles are byte for byte those of the run before.

## Validation

Fast: `tests/test_far_levels.py`, `tests/test_cover_field.py` (blocks give the bytes of a whole tile), the reach test in `tests/test_step_folders.py`.
Deeper: the next bake that draws all tiles; its seconds against the table below and a compare of the tiles.

## Decisions and evidence

Measured from the logs of the week since 2026-12-14, 46 runs, 244 minutes in all: 202 minutes in the cover fields, 11.5 in Godot and on the card.

| Run | Tiles | Cover fields, one core | Godot and the card | All |
|---|---|---|---|---|
| rt030, 2026-12-21 | 678 | 352 s | 16.3 s | 405 s |
| win1221r, 2026-12-21 | 678 | 445 s | 16.3 s | 498 s |
| house1221, 2026-12-21 | 14 | 12.2 s | 12.1 s | 43 s |

- Tried on three real tiles: a quarter tile in blocks of 1,024 to 2,048 points takes 0.12 s, not 0.20, with the same bytes.
- Estimates: a cold run 80 to 110 s, a small edit about 33 s, and 16 cold runs of that week would have been small ones.
- Not proposed: the drawing in the game itself (ADR 0312), and a C++ kernel before blocks and the pool are tried.
- Notes: `<storage>/bake-review-1221/steps/8f.md`.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a fresh reader checks the record (ADR 0371), then build
Blockers / unverified: the gain is an estimate until a bake draws all tiles

## Decision on kept tiles (ADR 0525, 2026-12-22)

The user left the question of kept pictures to the Bake session ('Ok, your decision on this one'). Decided: a tile is drawn again only when its data or the code that really draws it changed. No version number raised by hand, no sample of a few tiles, no tolerance. So part 3 of this ticket (17 scripts in the key instead of 61, no table) is the whole mechanism, and the guard that names the 17 scripts holds it. PERF.179 (Shaders track) changes the far view's shader include: all 678 tiles are drawn again once; land both in one package if they are ready together.

## Independent review 2026-12-22 · 49b6781bc8 · Fresh reviewer of four tickets

- reviewer: Fresh reviewer of four tickets
- day: 2026-12-22
- sha: 49b6781bc8
- verdict: land
- check: test_far_levels.py, test_step_folders.py, test_cover_field.py
- measured: plant cover of 678 far tiles 352 s on one core before, 149.9 s on two workers after; compression 33.3 s, packing 61.6 s; 678 of 678 tiles byte-equal
- remaining: 8f's log of the next bake that draws all 678 tiles, against 405 and 498 s before
- source: <storage>/bake-review-1221/checks/review/REVIEW-FOUR.md; its condition, eleven Godot tests, green at 08:05
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Red in the 13:00 bake, repaired

2026-12-22 16:47: step 8f stopped because its worker pool keeps its measured memory in a folder the box around Godot steps held read-only. Repaired in 1eb3c98599 (fix/bake1300-peaks-box-1222, taken into bake1300 at 16:53) with a test in the real box. Independent review: LAND; it followed 8f, 8g and 8t to their ends and found no other blocked write (<storage>/bake-review-1221/checks/review/REVIEW-peaks.md). Not yet run: 8f itself with the repair.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
