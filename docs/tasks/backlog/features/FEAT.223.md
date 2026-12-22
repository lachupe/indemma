---
id: "FEAT.223"
kind: "feature"
status: "superseded"
priority: "P2"
area: "bake/performance"
renamed_from: []
owner: "unassigned"
superseded_by: "BAKE.109"
closed: "2026-12-21"
---

# FEAT.223 — The planes stage's global parts by area: a one-room edit bakes in minutes
## Goal and scope

The user, 2026-11-09: "work in parallel on the bake performance improvements ... for small changes only the small area is
rebuilt". After FEAT.207's windows a one-room hand edit still costs ~10-12 min of a ~25 min release, because the planes stage's
global parts run whole in both stages: surface_bake.build_constraints (4 times a stage, ~30-35 s each), room planes
(room_planes.solve), word cliffs (word_cliffs.apply), the join (planes_faces_stage.join_tiles), paint after the planes
(paint_after_planes) and side_pieces.after_planes. Make each one cached by its inputs or done only where the touched area reaches,
with kept state sealed like tile_keep (a basis sha plus content keys). Stage 2 replays what does not depend on the land; stage 1
skips what the ledges do not read (paint, side pieces).

Target: a one-room edit release ~6-8 min (floor ~4-5 min through release.sh); the planes stage alone in a preview
(tools/preview_bake.sh, FEAT.222) ~1 min; a full release ~5 min faster. Plan and jobs J0-J11:
storage-notes/discussions/FEAT207-AREA-BAKE-PLAN-2026-11-09.md, "REWRITE" section.

## Acceptance

1. build_constraints is built at most once per distinct input; stage 2 reuses stage 1's.
2. Stage 1 runs no paint and no side pieces, and its ledges.json is shown equal to the ledges planned with them.
3. Room planes: a whole-input memo, plus a local re-solve where few rooms changed; every room whose plane moved >= 1e-4 is in
   touched.json.
4. Word cliffs, paint tiles and side-piece edges are replayed by content key; the join runs on a window grown to whole reaches and
   hollows, with a seam check that falls back to whole.
5. Each part has a synthetic rule test: incremental equals full within 1 float16 step and floors 1e-4 inside the touched area,
   byte-equal outside (bake/compare.py --touched).
6. One validation on the exclusive lane: two edits (a hand height, a layout room line), incremental vs full, the verify passes on
   both, each part's clock line in the log.
7. Changes to side_pieces and side_land are agreed with P2.2.

## Validation

As acceptance 5-6; the release log's clock lines (bake/common.py Clock, tools/bake-stage-timing) before and after.

## Decisions and evidence

- The coordinator, 2026-11-09: aim at "seconds to minutes"; the planes' global parts first, windows only where they pay; FEAT.207
  3a skipped (the areas' land is 3-7 s a pass). FEAT.207's 3b/3c/edges merge are jobs inside this track where they pay.
- "Seconds" is reachable only in a preview of one stage, not through a full release (floor ~4-5 min): say so to the user.
- 2026-11-11: the one-room fast path covers height-only edits today; layout edits (the MAPEDIT batches) and any shared Godot file in the reach still bake in full, about 20 minutes (pkg-1110a 1288 s, feat211-1109 1182 s, s4c-1109b 1281 s). Expectation corrected; a layout-edit equivalent of heights_only (reach-bounded stage 1) is the job that would pay. Source: storage-notes/reviews/fable-bake-review-2026-11-10.md finding 6.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: none
Implemented: nothing (J0, the sub-laps, rides tools/bake-stage-timing)
Validation: none
Next action: J0 sub-laps on tools/bake-stage-timing; then J1, J2, J3 (J3 agreed with P2.2)
Blockers / unverified: the measurements of the next package's release log

J3 (perf/223-j3-stage1-lean): world_bake --lean-land (release-land tier of bake/recipe.py, so release.sh stage 1 only) skips paint_after_planes and
side_pieces.after_planes; stage 1 still writes sides.json (fine_field_stage), stage 2 recomposes it from fine_field and runs both with the T0/T1/T3/T7/T8/T9
stop. release.sh checks, after stage 1, that world.json, heights.json and height_fine.bin exist and are from this run. The "ledges.json equal with and
without" proof needs one real stage-1 run: done at validation (J11) or from the coordinator's next package log (the ledge count line of step 6).

## Superseded 2026-12-21 by PERF.79

Its items name the old planes parts; the piece store replaced them (ADR 0322, 0362). Audit 2026-12-21, reviewed by Fable.
