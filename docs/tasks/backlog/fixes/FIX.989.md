---
id: "FIX.989"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-07 CET (arch worker)
Commit: none (ticket only)
Implemented: nothing.
Validation: none yet.
Next action: as Acceptance.
Blockers / unverified: none.
