---
id: "FIX.975"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3bd28e04d303 2026-12-07"
asked_user: "2026-12-08 3bd28e04d303 bf7585b40a57e328 the user decided 2026-12-08 evening: \"I can refresh the page, no need to wait for pictures.\""
stage: "user"
branch: "fix/warm-read-back"
---

# FIX.975 — Identical bakes give different world.json and heights.json: run timings in the land's own files
## Goal and scope

Two bakes of the same main with the same inputs (nochange-1207 cold and nochange-1207b warm, 2026-12-07, main 69554459bb) write
the same land (height.bin, height_fine.bin, ground.bin and classes.bin are byte-equal), yet these files differ:

- `data/world/world.json` (and `world.var` made from it): `surface.timing.*` (total, outputs, paint, read_back, `cuts: lip_cuts`,
  `cuts: side cuts`, tile_seconds_sum, cg_iterations_mean, cg_residual_max, tiles_cached) and `surface.paint.seconds`.
- `data/world/heights.json` (and `heights.var`): `report.mountain.seconds`, `clearance_seconds`, `unpit_seconds`.

Nothing else in either file differs. FoundLayer.land_stamp() sums world.var and heights.var with the four land files, so the
found-land step's key (found_land.json `land`) is new on every bake: 648f44329a94 (package nb1207c), 135861ad1353 (cold), 6a8d9e5d10fc
(warm), all of one land. Every land-keyed check reads "the folder's land is now ..." after an identical bake. The committed
world.json also changes on every landing for timings alone.

Owned paths: the writers of `surface.timing`/`surface.paint.seconds` (the surface stage's report into world.json) and of
`report.mountain.*seconds` (the mountain stage's report into heights.json).

Fact and owner: new: bake.run_timings (owner: the bake's run report, not the land's files)

## Acceptance

- The land's files (world.json, heights.json and their .var) hold no clock, cache count or solver iteration count: two bakes
  of the same inputs write them byte-equal. The timings go to the run's log or a run report outside data/world.
- A rule test: a field the land's files hold is the same in two runs of a stage on the same inputs (no seconds, counts of what
  was read back, or residuals).
- FoundLayer.land_stamp() of two identical bakes is equal.

## Validation

Two preview bakes in one checkout (the second warm) give equal world.json, heights.json and found_land.json `land`.

## Decisions and evidence

Logs: <storage>/bake-logs/20261207-060815-preview-mume3d and 20261207-063647-preview-mume3d (step 8 lines); the field diff was
taken between main's data/world (nb1207c) and the warm preview (<storage>/tmp/preview-mume3d). Clock tables:
<storage>/bake-model/switch/BAKE-CLOCKS-nochange1207.md.

## Handoff / resume

Updated: 2026-12-07 Europe
Commit: none
Implemented: branch fix/warm-read-back. Out of the land's files: world.json `surface.timing` (the count of tiles stays as
`surface.tiles`), `surface.paint.seconds` and `made`; surface.json `timing`; heights.json `made` and `report.mountain.seconds`,
`clearance_seconds`, `unpit_seconds`, `blocks` (made / read back). They are said in the bake's log (the surface's and the mountains'
lines, the `clock ...` lines); the mountains' are also on the field (`MountainField.run`), never in its state or report. Fact
bake.run_timings (docs/contracts/facts.json). Readers moved: bake/tools/stage_twice.py (reads `surface.tiles`; its line of the
surface's seconds is gone), tests/test_bake_manifest.py, tests/test_mountain_blocks.py, tests/test_surface_rim_both_modes.py.
Validation: tests/test_land_files_same.py (a run that computes and a run that reads back, on clocks of other rates, write the same
surface files and world.json entry and give the same mountain report). No bake run.
Next action: the two preview bakes of Validation above; found_land.json `land` equal.
Blockers / unverified: world.json and heights.json are put together inside world_bake.write_stage(), which no small test runs: that
their `made` is gone and nothing else of the run is in them is by reading the code and the field diff above, to be shown by the two
bakes. unstacked_ups.json and other files outside FoundLayer.LAND_FILES keep their `made`.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture: the words are byte equality of world.json/heights.json and found_land.json 'land' across two identical bakes; no room and no picture
Missing view: no room view answers it: prove by two bakes of one main (cold and warm) giving equal world.json, heights.json and found_land.json 'land'
