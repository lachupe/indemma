---
id: "FIX.320"
kind: "fix"
status: "done"
priority: "P1"
area: "bake"
legacy_id: "FIX.320"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.320 — BAKE.1 A bake is one folder: every baked file from BakeFolder.folder(), one heights.json parse, the lint over every baked name
## Goal and scope

Draft BAKE.1 of the 2026-10-28 review (umbrella FEAT.133; `mume3d-knowledge/proposals/review-2026-10-28/bake/tickets.md`).
Under `MUME_WORLD_FINE` (the quick gate's trial bake, `tests/run_all.sh --bake=quick`, `release.sh` step 6) the runtime
loaded one bake's grid and heights.json and another's ground, classes, sea mask, ledges and story: five per-file
redirects with four predicates, and the story's own path from `MUME3D_HEIGHTS`.

Owned paths: `src/shared/map/bake_folder.gd`, `src/shared/map/height_story.gd`, `tools/found_gd/layout/found_layer.gd`, `src/shared/map/world_surface.gd`,
`src/runtime/map/land_paint.gd`, `src/runtime/world/water_reaches.gd`, `tests/architecture_smoke.gd`, `tests/bake_folder_smoke.gd`,
`tests/test_support.gd`, `tools/quick_gate.sh`, `bake/release.sh`, `bake/baseline.sh`,
`tools/height_quick_world.sh`, `tools/found_gd/steps/found_tool.gd`, `tools/land_rooms_probe.gd`, `tools/see_through_probe.gd`.

The fix: `BakeFolder.folder()` is the only bake directory. WorldSurface, LandPaint, WaterReaches, HeightStory and
`FoundLayer.land_stamp()` read every file from it; the five trial branches, `land_paint.gd`'s dead `surface_folder`
probe and its `inflate()` copy are deleted; `MUME3D_HEIGHTS` is only `=off`; `MUME_LAND_PAINT` and `MUME_WATER` join
`BakeFolder.ENVIRONMENT`; the `bake_read` lint is built from world.json's file names.

## Acceptance

- `tests/bake_folder_smoke.gd`: a small complete trial bake whose box fits no other; every piece the readers load is the
  trial's, and the story's path is the surface's.
- `grep -rn 'surface_folder\|MUME3D_HEIGHTS=/nonexistent' src tools tests` returns nothing.
- The `bake_read` lint checks itself on sample lines (a new `path_join("water.json")` counts).
- A release trial is EQUAL to one from main by `bake/compare.py`.

## Validation

2026-10-29: quick gate PASSED (architecture_smoke, bake_folder_smoke, height_invariants_smoke, found_fresh_smoke,
ground_height_smoke, ground_edges_smoke, height_story_smoke, found_land_smoke, water_flume_smoke, scripts_compile_smoke,
overlay_source_smoke; 14 Python modules). layout_pipeline_smoke is red with the same three checks (space:the-tomb-2/-4
fingerprint unstable across two loads) on origin/main fd1f46340 too.

Identity: `release.sh --run --no-push --no-found --out=` from this branch and from origin/main fd1f46340
(`storage/tmp/bake-lane-a/{bake1-f1d613c,base-fd1f463}`): `compare.py` same for 25 of 26 files, every .bin and
ledges.json included. The one difference is manifest.json: `code.settle`, `code.census`, `code.ledges` (the hash of the
Godot steps' code, which this change edits) and so `key`; its `outputs` shas of heights.json, planes_faces.json,
surface.json, world.json are raw-file shas over timings and paths (compare's normalised contents are the same).

## Decisions and evidence

Trial folders were already complete (`world_bake.py --out` writes every file), so no hard links were needed. The draft
(92ec707c0) was rebased onto origin/main fd1f46340; the one conflict was the `bake_read` entry of architecture_smoke's
KINDS (main added ARCH.1/ARCH.3 kinds beside it). bake_folder_smoke read `surface._faces`; it now calls `textures()`
and checks `faces_texture` (ARCH.3's private_reach rule). This change is in src/map (lane B's area for BAKE.19/5/15).

## Handoff / resume

Updated: 2026-10-29 CET
Commit: fix/bake1-one-folder
Implemented: as above
Validation: quick gate, release trial EQUAL but the code hash
Next action: land
Blockers / unverified: none
Proposed TODO / changelog text: BAKE.1: a bake is one folder; a trial bake's every file is read from it, never data/world's

Done (2026-10-31, bake tails): Shipped: 43df663fc (BAKE.1 landed on main; acceptance held at 2026-10-31: tests/bake_folder_smoke.gd exists, `grep surface_folder|MUME3D_HEIGHTS=/nonexistent` over src tools tests is empty).
