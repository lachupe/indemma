---
id: "BAKE.149"
kind: "bake"
status: "done"
priority: "P1"
area: "fix"
renamed_from: ["FIX.1404"]
owner: "unassigned"
verification: {}
implementers: ["worker of Bake session"]
review: {"reviewer": "fresh reviewer of BAKE.149", "model": "Opus", "day": "2026-12-23", "sha": "d15757eaa2", "verdict": "land", "check": ["test_room_tiles.py"], "measured": "all tiles remade on a code or table change before; 1734 random runs, 0 stale and 0 needless after; no bake measured", "remaining": "8t's second real run at 0 tiles; per table row after BAKE.184", "source": "<storage>/bake-review-1221/checks/morning/REVIEW-149.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
user_word: {"quote": "CLose all tickets in verify state", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# BAKE.149 — Room tiles made again for nothing: after a bake that keeps them the next one redoes all 70,847 families
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?"
Outcome: step 8t redoes a room's tiles only when what they are made of changed. After a bake that keeps the tiles, the next one that wakes 8t makes all
70,847 families again, about 250 s, with equal results.

`run()` (`bake/room_tiles/produce.py`) stamps each row with `data`, the text of the parts list held from the run before, then replaces the held list by
the parts this run read (`parts_now`). A run that keeps every family reads almost no part, so the next run compares its rows with another list and finds
none of them fresh. In the store of 2026-12-21 the held list has 91 parts and all 4,000 rows sampled carry a list of one.
The same holds the other way: after a kept run the step's record watches 1 of 91 model parts (`step_folders.ran_moved()`), so a changed model part
does not wake the step.

Depends on: none. Related: BAKE.111 (the tiles' change queue), BAKE.117 (parts of `imported_pieces.json`).
Constraints: ADR 0256, 0362.

Fact and owner: none decided; the stamp stays `bake/room_tiles/produce.py step_data()`.

## Acceptance

- Two bakes with the same inputs after any order of kept and full runs: the second produces 0 families.
- A change of one model part wakes 8t and makes again the families that use it, also after a kept run.
- The tiles are the same byte for byte.

## Validation

Fast: `tests.test_room_tiles`, `tests.test_room_tiles_stamps`: full, kept, kept, then a changed part. Deeper: 8t's line "N room families seen, M produced"
in two bakes in a row.

## Decisions and evidence

Read 2026-12-21 (`steps/8t.md`); the stored list and rows checked by hand. About 15 lines: keep the list a row was made with beside the row's key, or
take the union on a full run as well, and hand the held list to the recorder. The rows change their stamp once, so it costs one full run of 8t.

## Handoff / resume

Updated: 2026-12-21 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix; a fresh reviewer checks the record first (ADR 0371)
Blockers / unverified: see the evidence

## Note 2026-12-23

2026-12-23, the user: 'Room tiles - research, why they are remade. ... make sure to tighten down things, that may trigger this recalculation.' Found: bake/room_tiles/produce.py proof() makes one global key of the code (124 GDScript files), the tables and the sums of every whole world file step 8t reads except rooms.var (bake/recipe.py:173 ROOM_TILES_READS, 28 files); any of them moved = all 70,866 families. bake2: 05:16 and 10:12 both global; the second changed 296 packed tiles.

## Note 2026-12-23

2026-12-23: correction of today's note: a moved world file wakes the step, but Godot keeps every room whose own values did not move (about 41 s). Only the code and the tables read remake all rooms. In bake2 2,987 and 1,864 of 70,866 pieces came out different. Built: perf/bake-149-room-tiles-1223 @ 41b4a144bc, in review. Not built: table rows per room, about 190 lines, up to 230-260 s per changed prop rule or model (inferred).

## Note 2026-12-23

2026-12-23: independent review: LAND @ d15757eaa2 after two rounds of repairs (REVIEW-149.md). Not run: Godot, a bake, the gate. Goes into perf/bake-153-heights-step-1223 once that branch's proof has ended.

## Independent review 2026-12-23 · d15757eaa2 · fresh reviewer of BAKE.149

- reviewer: fresh reviewer of BAKE.149
- model: Opus
- day: 2026-12-23
- sha: d15757eaa2
- verdict: land
- check: test_room_tiles.py
- measured: all tiles remade on a code or table change before; 1734 random runs, 0 stale and 0 needless after; no bake measured
- remaining: 8t's second real run at 0 tiles; per table row after BAKE.184
- source: <storage>/bake-review-1221/checks/morning/REVIEW-149.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Audit 2026-12-30

Done: 4e8d14e3f1, 41b4a144bc, 58790170c5, d15757eaa2 on main, tests in test_room_tiles.py. The bake-rules row 4.2 filed under this ticket belongs to BAKE.190. <storage>/bake-improve-1230/audit/E.md

## Closed by the user, 2027-01-01

> CLose all tickets in verify state

Source: chat 2027-01-01. Recorded by unregistered.
