---
id: "FIX.1500"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Vegetation"
verification: {"scenario": "On every Small props setting a drawn bush changes level at its stated height in pixels, and on Balanced and Full where it did before"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "cover_plan_smoke"
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-24", "sha": "83402dabdf", "verdict": "land", "check": ["far_levels_smoke"], "source": "storage/topics/vegetation-1221/review-merge-trees.md", "topic": {}, "recorded_by": "75206043-e4f5-53a8-be5c-65f53e58dfd9"}
implementers: ["75206043-e4f5-53a8-be5c-65f53e58dfd9", "Laptop trees", "Vegetation"]
stage: "baking"
branch: "fix/1500-bush-switch-1222"
worktree: "mume3d-laptoptrees"
stage_note: "package wide1224d"
assignment: {"session": "75206043-e4f5-53a8-be5c-65f53e58dfd9", "name": "Vegetation", "machine": "archalpha", "worktree": "mume3d-laptoptrees", "branch": "fix/1500-bush-switch-1222", "started": "2026-12-24T18:11:30Z"}
---

# FIX.1500 — Laptop setting: drawn bushes fall to their coarsest shape about 8 m away, with huge flat leaves
## Goal and scope

Request: the user, 2026-12-22, on a laptop picture: "huge leafs. Plausible or a bug?"
Outcome: a drawn bush, hedge, tussock or thicket changes level at a stated height in real pixels on every preset, by `NatureMeshes.lod_keys()`, where its batch tells Godot the plants' scale: a room's own plants, barriers, sides, the forest between rooms and single props. Not covered: the plants drawn through `cover_clutter`, `band_kit`, `room_marks` and `surround_cover`, which never set `lod_bias` and change about 20 times too early on every preset: FIX.1502. A picture of one of those shows no change here. Shapes and colours are not changed.
Depends on: FEAT.728, FIX.1414
Constraints: Balanced and Full unchanged; one rule for authored and drawn levels.

Fact and owner: `model.replacement`, `data/props/rules.json:model_set`

## Acceptance

- On every Small props setting a drawn bush of the covered kinds changes at 83 and 28 px of its height, one that starts at its middle level at 42 px, inside the room window.
- On Balanced and Full every key is what it was.
- A before and after picture on the Laptop preset, and the FPS in the same run as FEAT.728.

## Validation

Fast: `far_levels_smoke` (check_level_pixels, check_bush over near, normal and far). Deep: `cover_plan_smoke`, `barrier_preload_smoke`.

## Decisions and evidence

Fix (d26f1fbfd3): `BUSH_PIXELS` and `BUSH_PIXELS_FROM_MIDDLE` go through `lod_keys()`, combined hedges too; `BUSH_LOD_ERROR` and its step are gone.

Calculated for Laptop (Forward+, so Barrier detail is full and an ordinary bush starts at its near shape), rooms' own bushes and tufts, 5 rooms round. Bush near / middle / far: 2,550 / 480 / 126 triangles.

| room | view | bushes near / middle / far, triangles before | after |
|---|---|---|---|
| 21662, the richest surroundings | zoom 21 | 0/0/309, 38,934 | 0/136/173, 87,078 |
| | zoom 40 | 0/0/565, 71,190 | 0/2/563, 71,898 |
| | zoom 110 | 0/0/1,931, 243,306 | the same |
| 116267 | zoom 21 | 0/0/130, 16,380 | 0/43/87, 31,602 |
| | zoom 40, 110 | 35,154 and 102,312 | 36,216 and the same |

From the eyes, bushes and tufts, mean of four directions: 21662 146,548 to 204,905, 116267 39,881 to 75,470, 8778 31,909 to 45,601. The count does not speak against 42 px. If the light presets started every bush at its middle shape, the same views would take 140,905, 47,757 and 31,037: a choice. On `--method=mobile` Barrier detail is light and they start there already.

FIX.1414 (0fd216aff3) merges without a conflict and in meaning: it changes the bushes' colours, material and the sides' tint, no key and no shape; the test's changed parts do not overlap.
Not touched: the ground cover's clumps (`CoverSettle.LOD_KEY_RADIUS`) have keys of their own that do not count in the threshold either. Not measured.

## Handoff / resume

Updated: 2026-12-22, before any Godot run
Commit: c4118624e5 on fix/1500-bush-switch-1222, on top of FEAT.728's b777e55de0
Implemented: the sizes through one rule, tests, docs
Validation: Python tests of the facts registry, plant levels and data pass; no Godot run yet
Next action: after the bake far_levels_smoke, cover_plan_smoke, barrier_preload_smoke, the quick gate, a review
Blockers / unverified: looks and FPS on the laptop

## Finding 2026-12-22

NatureMeshes.with_lod_arrays() keys a drawn bush (Rustic_Bush_*, tussocks, thickets) by BUSH_LOD_ERROR (0.012 of its height times step), which assumes a 1 pixel level threshold. The light presets use 6 (DrawReach.LOD_PIXELS near). A bush that starts at its middle level therefore changes to its far level (about 24 cards of .78 size) at about 250 pixels of height instead of 42: a 1.4 m bush at about 8 m. Computed from the code, not seen yet. The user, 2026-12-22, on a laptop picture: "huge leafs. Plausible or a bug?" (a tree; see FEAT.728). Wanted: the switch at a stated number of real pixels on every preset, through the rule FEAT.728 makes for trees (lod_keys times the preset threshold), no second rule; Balanced and Full unchanged. Validation: far_levels_smoke with a check over the drawn bushes at every threshold; before/after picture on the Laptop preset, FPS in the same run as FEAT.728. Depends on FEAT.728 and FIX.1414 (same bushes, lands first).

## Independent review 2026-12-24 · 83402dabdf · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-24
- sha: 83402dabdf
- verdict: land
- check: far_levels_smoke
- source: storage/topics/vegetation-1221/review-merge-trees.md
- recorded_by: 75206043-e4f5-53a8-be5c-65f53e58dfd9
