---
id: "BAKE.135"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.617"]
owner: "unassigned"
---

# BAKE.135 — Delete the GDScript GroundModel/RoadFacts once no tool uses them
## Goal and scope

Bake reshaping, 2026-12-14: "delete the GDScript GroundModel/RoadFacts once no tool uses them".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- No tool or game path uses the GDScript GroundModel/RoadFacts (layout_facts.gd moved to the Python facts or retired).
- The two .gd files, their smokes, parity test and baseline rows are deleted; the docs (docs/current/ground-and-ways.md, architecture.md, world-streaming.md, tools/moved_paths.json) are updated.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

## Decisions and evidence

- Files: bake/ground/ground_model.gd, bake/ground/road_facts.gd. Python port: bake/layout_py/ground_model.py (bake/folders.json:170), used by bake/layout_py/layout_facts.py:11,310 and bake/layout_py/road_offsets.py; tests/test_ground_model.py holds the two equal.
- Live GDScript caller: bake/layout/layout_facts.gd:15 `GroundModel.room_rows(...)`, used by bake/layout/layout_pipeline.gd.
- Smokes: tests/path_land_smoke.gd, tests/far_ground_secrets_smoke.gd, tests/road_offsets_parity_smoke.gd, tests/road_facts_smoke.gd; tests/ground_model_smoke.gd and tests/ground_model_fixture_smoke.gd listed in tools/gdlint_baseline.json:468-471.
- bake/layout_py/road_offsets.py:3 still says "The game keeps the GDScript": check whether the game (src/) needs it before deleting.

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more

## Refresh 2026-12-22

Next step, concrete: bake/ground is gone, and GroundModel lives in tools/found_gd/ground/ground_model.gd. Only two tests call it, tests/far_ground_secrets_smoke.gd and tests/path_land_smoke.gd. Move them to bake/layout_py/ground_model.py, then delete the GDScript file and road_facts.gd.
