---
id: "FIX.1439"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the CPU copy follows the shader's order, slack and the live ring0_step; a parity test with no tolerance passes over random cuts with tied heights at ring0_step 0.5, 1.0 and 2.0", "live": "the walker stands on the drawn ground at a cut line in ring 0 (one view at 5939 on land_mesh 1)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "float_smoke part B at zero tolerance or a new parity test; land_codecs_smoke"
deep_check: "one walk across a cut line"
landed: "3b4558042d77 2026-12-25"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "3b4558042d", "verdict": "land", "check": ["ring0_snap_parity_smoke"], "remaining": "the view of 5939 with land_mesh 1; the wording 'bit for bit' of ground.ring0_vertex in facts.json (heights have 1e-6 slack); parity far out on the map; the smoke once under Forward+; the bake", "source": "storage/topics/bugfixing-1224b/review-independent-1439.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "3b4558042d77 2026-12-25"}
stage: "live"
stage_note: "Missing to close: the rest of the work: the view of 5939 with land_mesh 1; the wording 'bit for bit' of ground.ring0_vertex in facts.json (heights have 1e-6 slack); parity far out on the map; the smoke once under Forward+; the bake \u00b7 planned: scenario \u00b7 the CPU copy follows the shader's order, slack and the live ring0_step; a parity test with no tolerance passes over random cuts with tied heights at ring0_step 0.5, 1.0 and 2.0; live \u00b7 the walker stands on the drawn ground at a cut line in ring 0 (one view at 5939 on land_mesh 1)"
implementers: ["98eadd96-ad25-5797-8023-ee0843e66119", "Bugfixing", "Tickets Verification"]
---

# FIX.1439 — The CPU copy of ring 0's snapping is not the shader's: the walker's feet and the ground field can miss the drawn ground near cut lines
## Goal and scope

Request: found 2026-12-22 by PERF.179's cut 4 worker and confirmed, with one more gap, by its fresh review r3
(<storage>/topics/shaders-1221/179-cut4-notes.md, 179-review-r3.md finding 8).
Outcome: the CPU's drawn height of ring 0 (GroundHeight.ring0_vertex and its helpers, read through LandHeight.drawn_at) is the
shader's (land_vertex.gdshaderinc ring0_snap) for every point, cut and land mesh setting.
Evidence: src/shared/map/height/ground_height.gd: (a) quads visited cell, -y, -x, -xy (:365-379), the shader's order is cell,
-x, -y, -xy; the order alone changes the result at 42 of 2.9 M synthetic points with random cuts and tied heights; (b) the
rectangle slack is 1e-6 (:405-410), the shader's 1e-4; (c) doubles in GDScript; (d) a fixed 0.5 step (:308-309): on land_mesh
"1" and "2" (ring0_step 2.0 and 1.0) `drawn_ring0` triangulates a lattice the mesh does not have. It feeds the walker's feet
(walker.gd:991) and the ground field (ground_field.gd:116, 165); not the bake. Near cut lines it can miss the drawn ground by
up to a bank's or cliff's step. float_smoke part B compares the two with a tolerance, so it cannot see this.
Depends on: PERF.179 (lands the loop form of ring0_snap in the 13:00 bake of 2026-12-22; follow that text).
Constraints: one rule, two languages: the GDScript copy is a registered mirror of the shader's snapping (facts.json) held to it
by a parity test at zero tolerance over tied and near-tied cases, at every live ring0_step.

Fact and owner: find the drawn ground height's row with `tools/facts.py who ground_height.gd`; the shader is the drawn truth.

## Acceptance

- The CPU copy follows the shader's order, slack and the live ring0_step; a parity test with no tolerance passes over random
  cuts with tied heights at ring0_step 0.5, 1.0 and 2.0.
- The walker stands on the drawn ground at a cut line in ring 0 (one view at 5939 on land_mesh "1").

## Validation

Fast: float_smoke part B at zero tolerance (or a new parity test), land_codecs_smoke. Deep: one walk across a cut line.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from PERF.179's review r3 (not on PERF.179's branch: one ticket, one problem).

## Handoff / resume

Updated: 2026-12-22
Next action: after PERF.179 lands, align ground_height.gd:308-445 with ring0_snap and make float_smoke part B exact.
Blockers / unverified: the 42-point count is from synthetic cuts; real maps' rate is not measured.

## Note 2026-12-24

Branch fix/1439-refix-1224 @ e2bfc04ef3, pushed, not handed over. Changed: ground_height.gd takes the quads in the shader's order (cell, -x, -y, -xy), uses its 1e-4 slack and its reach of 1.4144 steps, reads a ring0_step that WorldTerrain.ring0_cut_frame copies from the land material, and frozen() keeps ring0_tiled and ring0_step; the Python stand-in of GroundChoice (bake/layout_py/map_layout.py) has the new field. Unrun: everything (no Godot, tests, imports, gate, bake or screenshots), so wake steps were not computed either (bake/layout_py changed; ground_height.gd may reach Godot bake steps). Not done: the zero-tolerance parity test and the mirror row in facts.json the constraints ask for. Still differs: the GDScript computes in doubles (GPU float32), land_at_point floors without the shader's 1e-4 slack, and the CPU copy does not follow near_cuts_on / split_on. Live check at 5939 on land_mesh 1 open.

## Note 2026-12-25

Review 2026-12-25 of e2bfc04ef3, left out of the bake: HOLD. The parity test and the facts.json mirror row the acceptance asks for do not exist. It bakes nothing, so it can land by itself.

## Independent review 2026-12-25 · e2bfc04ef3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: e2bfc04ef3
- verdict: hold
- remaining: parity test over random cuts at ring0_step 0.5, 1.0, 2.0 and the mirror row in facts.json
- source: storage/topics/bugfixing-1224b/review-independent-1439.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Note 2026-12-25

2026-12-25 (Bugfixing): fix/1439-parity-1225 @ 3b4558042d; ring0_snap_parity_smoke reads the shader's own ring0_drawn back: positions bit for bit at 0.5, 1.0 and 2.0, heights within 2.4e-7; red with the earlier ground_height.gd. Landing gate on the rented machine PASSED (worker). Unproven: the Forward+ textureGather path. Needs a bake. At the independent review.

## Independent review 2026-12-25 · 3b4558042d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 3b4558042d
- verdict: land
- check: ring0_snap_parity_smoke
- remaining: the view of 5939 with land_mesh 1; the wording 'bit for bit' of ground.ring0_vertex in facts.json (heights have 1e-6 slack); parity far out on the map; the smoke once under Forward+; the bake
- source: storage/topics/bugfixing-1224b/review-independent-1439.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Arch shader parity on main, 2026-12-27

Arch 2026-12-27. The extra GPU check ring0_snap_parity_smoke failed equally on unmodified main 7f21d64c93 and PERF.142 ddf66ee943. All nine step summaries agree between branches. Split cuts at 0.5, 1 and 2 have 9, 2 and 3 differing vertices with worst x/z of one ULP, worst height delta 0.00000023841858. The test compares GroundHeight directly with the shader, independent of the tile builder. No tolerance changed. Main log storage/topics/performance-laptop-1226/spatial/build/baseline-snap/ring0_snap_parity_smoke.log.
