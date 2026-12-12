---
id: "FIX.989"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "bd8da46e4bbc 2026-12-11"
stage: "shots"
branch: "fix/989-no-time-in-planes"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.989 — planes_faces.json ships per-tile timing and seconds fields: timings belong in the log, not a shipped file (the FIX.975 class)
## Goal and scope

planes_faces.json (tools/planes_faces_stage.py, the per-tile rows at about lines 571-573) ships each tile's `seconds`, `solve_seconds`,
`wait_seconds` and `timing` (the tile's steps' seconds, planes_region.py), plus a stage total. They change with every run, so
two bakes of the same inputs ship different bytes; a clock belongs in the bake's log (the FIX.975 class). Owned path:
tools/planes_faces_stage.py and the readers of those fields (line 638 reads row["timing"]).

## Acceptance

- planes_faces.json holds no time: the tile rows' and the stage's seconds go to the log (or a run file beside the log), not into the
  shipped file.
- Whatever reads them today (planes_faces_stage.py:638, bake/planes_keep.py:418) reads the log's copy or is dropped.
- Two bakes of the same inputs give a byte-equal planes_faces.json.

## Validation

A test that the written file holds no seconds/timing keys; the next no-change package's world pack compare.

## Decisions and evidence

- nb1207h vs nb1207f (arch worker, 2026-12-07): planes_faces.json differs in 1031 lines. They are all per-tile timing/seconds;
  with those keys stripped, the two files are equal.

## Handoff / resume

Updated: 2026-12-10 (Codex)
Commit: pending on `fix/989-no-time-in-planes`. Git could not create the index lock because the index is read-only.
Implemented: the bake log records tile steps, solve and wait durations, the stage total, room-plane solve time and the
face-kind census time. Tile outcomes and the shipped report carry geometry and counts. The ledge diagnostic keeps its tile
counts. The seed comparison and edge-land cache key use the report's bytes directly.
Validation: `tests.test_planes_tiles` runs the stage on a two-room map with one and two workers and different clocks. It checks
that the written reports are byte-identical and recursively checks for time keys. It also checks that the tile timings appear
in both logs. `tests.test_planes_keep`, `tests.test_face_kinds`, `tests.test_stage_twice`, `tests.test_transform_edge_land` and
`tests.test_tools_conventions` passed.
Next action: commit with the `Fixes: FIX.989` trailer, then compare the raw `planes_faces.json` bytes in the next
no-change package.
Blockers / unverified: real-map and warm-store byte equality and the full gate await the landing package.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (bd8da46e4b 2026-12-10 Script-path checker reads joins anchored on bake.paths); not re-verified by picture.
