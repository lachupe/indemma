---
id: "BAKE.103"
kind: "bake"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["PERF.198"]
owner: "Bake workers"
verification: {"measurement": "seconds of 6w and 8s after a changed door and in a full bake, old and new"}
topic_plan: "self"
fast_check: "tests/test_land_ways.py"
deep_check: "old against new on a store copy, rehearsal bake, next normal bake"
stage: "in-progress"
branch: "perf/bake-103-edge-table-out-1222"
worktree: "mume3d-farview"
stage_note: "picked up by the laptop session Bake workers, 2026-12-22 11:03; tests run on the test machine by Bake; lands after BAKE.151"
assignment: {"session": "2745cdd2-aab8-5221-8987-7075e448bfa1", "name": "Bake workers", "machine": "archalpha", "worktree": "mume3d-farview", "branch": "perf/bake-103-edge-table-out-1222", "started": "2026-12-22T10:04:42Z"}
implementers: ["1708b84f-ec70-4bdd-97e1-36ae2ff2e0e8", "2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake workers", "Bake workers (1708b84f)"]
review: {"reviewer": "fresh reviewer started by Bake session d869c508", "model": "Opus or Sonnet (report does not say which)", "day": "2026-12-23", "sha": "1fcabf728c", "verdict": "land", "check": ["test_land_ways.py", "test_transform_edge_land.py"], "remaining": "seconds of a changed door on real data not measured (join comparison stopped at first part)", "source": "/home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
---

# BAKE.103 — Steps 6w and 8s load the whole edge table for doors nobody reads, and three more steps read it through text
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Small change in the code. One door swings in the other direction. [...] Code changes -> everyone after just says, OH all changed! and
recalculated the whole bake. So, can the step take a change detection protected (cheaply) input, only recalculate what is required."
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: a changed door costs the two steps that lay out the map (`6w`, before the ways are cut into the land; `8s`, on the finished land) about two seconds each instead of 85 and 75, and a full bake about 110 seconds less.
Today both load the whole edge table (283 MB of pieces, through JSON text and back) and hang it on the catalogue as "doors" that no bake code asks for. `6w` needs only the side rows, to copy them into `way_side`.
Three more steps (5, 6c, 7) read the table through the same text; five places parse the whole map only to pair room ids with room keys; both layouts store 361 land heights around rooms that cannot ask for them.
Constraints: every way, side row and ledge keeps its bytes. ADR 0019 (one way, the old path deleted), rule 1.3 (one writer): `way_side` moves from `6w` to `6e`, which decides it.
Not in scope: one layout for `8s` and `8` (BAKE.119), the second pass of the ways (FIX.1305 part b, BAKE.102).
Depends on: BAKE.169 (the shortcut for one moved portal goes).

Fact and owner: `way_side`, the row of a side with the land's answers. Owner today `6w`, afterwards `6e`.

## Acceptance

- `6w` and `8s` name no edge kind but `land_answer`, and load no edge table; `bake/layout_py/edge_doors.py` is gone.
- After a change of one door, `6e` puts one `way_side` and neither `6w` nor `8s` decides a room.
- `load_table()` writes and parses no text and gives the same table in the same order.
- Nobody parses the map only for ids and keys.
- The pieces `way_end`, `way_side`, `ledge_course`, `way_ground_seat` and `way_height` of a full run are byte for byte the ones of the old code.

## Validation

Fast: `tests.test_land_ways`, `tests.test_transform_edge_land`, `tests.test_layout_land_ground`, `tests.test_land_surface_pieces`, and new tests for the owner's change and for the table's order. Deeper: the rehearsal bake
(`tools/rehearsal.py`), a comparison of old and new on a copy of the last landing's store, then the next normal bake.

## Decisions and evidence

- Decided by the Bake session on 2026-12-22 under the user's order above.
- `<storage>/bake-review-1221/steps/6w.md` and `8s.md`, sections 6, 7 and 13: what is read, by whom, and the seconds. The worker's order: `<storage>/bake-review-1221/checks/layoutcuts/JOB.md`.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker of the Bake session, as soon as BAKE.169 stands on the branch
Blockers / unverified: none

## Note 2026-12-22

Cut F (nobody parses the map only for ids and keys) left this ticket on 2026-12-22 by the Bake session's decision and rides with BAKE.156: the code records of step 5 name world_bake.py and stair_pieces.py in every height window, story pass, surface part and plane tile, so F solves the step cold (5 to 7 minutes) for about 3 s saved a step. So that acceptance line moves to BAKE.156. The fact is named side_way now, written by 6e; way_side is retired by step 7. A door changed in the map or by a hand line is BAKE.160. Branch perf/bake-103-edge-table-out-1222 @ 35c8a42a41.

## Independent review 2026-12-23 · 1fcabf728c · fresh reviewer started by Bake session d869c508

- reviewer: fresh reviewer started by Bake session d869c508
- model: Opus or Sonnet (report does not say which)
- day: 2026-12-23
- sha: 1fcabf728c
- verdict: land
- check: test_land_ways.py, test_transform_edge_land.py
- remaining: seconds of a changed door on real data not measured (join comparison stopped at first part)
- source: /home/aza/mume/storage/bake-review-1221/checks/morning/REVIEW-GROUP.md
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Review notes 2026-12-23 (REVIEW-GROUP.md)

Independent review at 1fcabf728c: LAND, check test_land_ways.py, test_transform_edge_land.py (recorded). Missing: the seconds of 6w and 8s after a changed door on real data. cmp-103-cd.log ends '1 FAULTS / the first part differs; the doors are not tried'; the first part differs only in land_stamp of seat.baked_layout, but it stopped the program, so the changed door was never run. Source: checks/morning/REVIEW-GROUP.md finding 3.
