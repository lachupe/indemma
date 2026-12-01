---
id: "FIX.322"
kind: "fix"
status: "open"
priority: "P2"
area: "review/bake"
legacy_id: "FIX.322"
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 405ec3909 (2026-10-29) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.322 — BAKE.19 — The Godot half of the bake: BakeAnswer and BakeLoad in src/map, no res://tests/ in a bake step, found refresh reuses its layout
## Goal and scope

Draft BAKE.19 of FEAT.133 (indemma-knowledge `proposals/review-2026-10-28/bake/tickets.md`), items 1-3 as the coordinator
scoped them (2026-10-29): the bake's Godot inputs come through one load and one serializer in `src/map`, no bake step runs
test code, and `found refresh` stops re-parsing the map for its bake input. Items 4 (the ledge rule in the planner, the
pair dedupe, the runtime planning branch) and 5 (P.9, `RoomBake`) stay open in this record.

Owned paths: `bake/steps/bake_answer.gd`, `bake/steps/bake_load.gd`, `data/schemas/bake_answer.json`, `tools/{settle_input,
arrow_census,ledge_input,terrain_facts,found_tool}.gd`, `src/shared/map/map_layout.gd` (public readers), `src/shared/map/layout_pipeline.gd`
(`Options.plan_ledges`), `src/shared/map/height/ground_ways.gd`, `tests/{architecture_smoke,found_fresh_smoke}.gd`, `tests/test_bake_spaces.py`.

## Done (branch fix/bake19-godot-half)

1. `BakeAnswer` (`bake/steps/bake_answer.gd`): `of(laid, map_path)` is the one serializer of found.json's `bake` section
   (moved from `FoundTool.bake_answer`, with `portal_display` and `paths_of`); `data/schemas/bake_answer.json` is its
   shape; `schema_problems()` checks an answer against it (found_fresh_smoke), `tests/test_bake_spaces.py` holds every
   key `bake/spaces.py` reads to it.
2. `BakeLoad` (`bake/steps/bake_load.gd`): `load(map_path, story, plan_ledges)` over `MapOverlay.DEFAULTS`, no edited layer;
   `map_argument()` replaces `MapSource.require()` in the bake steps. settle_input, arrow_census (`--story=off`),
   ledge_input and terrain_facts load through it; none preloads `res://tests/` or `tools/map_report.gd`.
   `architecture_smoke` follows every `tools/*.gd` named in release.sh, baseline.sh, found_refresh.sh and
   height_quick_world.sh through its preloads and fails on one under `res://tests/`. Ledge planning is a layout parameter
   (`MapLayout.plan_ledges`, `Options.plan_ledges`); `INDEMMA_PLAN_LEDGES` and `GroundWays.plan_ledges()` are deleted.
   The private reads of the bake tools go (`MapLayout.bridge_ids/deck_pairs/under_bridges`, `GroundHeight.band_lift`, `ExitLines.use_map`,
   `LayoutPipeline.transform_text`); private_reach drops by 32 (settle_input 17, found_tool 10, arrow_census 4, ledge_input 1).
3. `found refresh`: the map is parsed once per tool (`load_map()` takes a sibling of the parsed catalogue), and
   `bake_layout()` lays the bake input out by `LayoutPipeline.relayout()` on that catalogue and the land the run read
   (`land_holder()`), not `LayoutPipeline.load()` from the XML again; each layout logs its time (`found: laid out ... in N s`).

## Left (this record)

- `display` written into each portal and `spaces.portal_display()` deleted: changes found.json's bytes, so it lands with
  a found refresh by found.json's owner (and touches lane A's `bake/`).
- The env switches in the recipes (`INDEMMA_HEIGHTS=/nonexistent` before settle_input/arrow_census in release.sh,
  baseline.sh, height_quick_world.sh): settle_input is story-off by itself now and arrow_census takes `--story=off`;
  the recipes are BAKE.7's (lane A), so the env stays there until then. BakeLoad has no `land_dir` parameter: the land is
  still BakeFolder's (MUME_WORLD_FINE), which BAKE.1 owns.
- The census and settle facts stay in `tools/` (they name ExitLines, a world-layer class, and MapTerrain, rooms layer:
  `src/map` may not); unused fields of the answer (`key`, `at`, `size`, ...) are kept and listed in the schema.
- Items 4 and 5 of the draft; a timing line in `measurements.md` for a release's Godot half.

## Acceptance

- `grep -n 'layout\._' tools/*.gd` returns nothing; architecture_smoke's bake-step check passes.
- `tests.test_bake_spaces` passes; found_fresh_smoke checks the schema and `realised`, `land_rooms`.
- A trial release bake from the branch is identical to one from main.

## Validation

See Handoff.

## Handoff / resume

Updated: 2026-10-29 (Europe)
Commit: branch fix/bake19-godot-half (see the report to the coordinator for the SHA)
Implemented: items 1-3 above; `bake/manifest.py` GODOT_CODE names `src/shared/map/height/ground_ways.gd` beside ledge_input.gd
(the planner's code, lost from gd_files() when the step stopped naming GroundWays; lane A's file, one line).
Validation: trial release bakes (`release.sh --run --no-push --no-found --out`) from main fd1f46340 and the branch on it:
compare.py 25 of 26 files the same, manifest.json differs in `code.settle/census/ledges` only (the steps' code hashes).
After merging main 7c3243ef2 (BAKE.1): settle_input, arrow_census (story off and on), ledge_input (on the main trial's
land) and `found bake-input --out` byte-identical to main's (main with release.sh's `INDEMMA_HEIGHTS=off`, the branch
without it); room_fingerprint --kit 0 of 3005 rooms differ; space_dump --all 0 differences. quick_gate: python 68/68,
the named Godot tests pass but layout_pipeline_smoke, which fails the same 3 checks on main (the tombs' fingerprint).
Next action: the coordinator lands it; then BAKE.5.
Blockers / unverified: a real `found refresh` (found.json's owner) has not been run on the branch; found_tool_smoke's
refresh leg passes.
