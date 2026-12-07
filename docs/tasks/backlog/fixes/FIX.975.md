---
id: "FIX.975"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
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
Implemented: nothing; filed by the arch worker for the Bake reshaping coordinator.
Validation: none yet.
Next action: move the timings out of world.json and heights.json.
Blockers / unverified: none.
