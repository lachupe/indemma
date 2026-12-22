---
id: "FIX.1500"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Laptop trees"
verification: {"scenario": "On every Small props setting a drawn bush changes level at its stated height in pixels, and on Balanced and Full where it did before"}
topic_plan: "self"
fast_check: "far_levels_smoke"
deep_check: "cover_plan_smoke"
implementers: ["Laptop trees"]
stage: "in-progress"
branch: "fix/1500-bush-switch-1222"
worktree: "mume3d-laptoptrees"
assignment: {"session": "Laptop trees", "name": "Laptop trees", "machine": "archalpha", "worktree": "mume3d-laptoptrees", "branch": "fix/1500-bush-switch-1222", "started": "2026-12-22T10:55:16Z"}
---

# FIX.1500 — Laptop setting: drawn bushes fall to their coarsest shape about 8 m away, with huge flat leaves
## Goal and scope

Request: the user, 2026-12-22, on a laptop picture: "huge leafs. Plausible or a bug?"
Outcome: a drawn bush, hedge, tussock or thicket changes level at a stated height in real pixels on every preset, by `NatureMeshes.lod_keys()`. Shapes and colours are not changed.
Depends on: FEAT.728, FIX.1414
Constraints: Balanced and Full unchanged; one rule for authored and drawn levels.

Fact and owner: `model.replacement`, `data/props/rules.json:model_set`

## Acceptance

- On every Small props setting a drawn bush changes at 83 and 28 px of its height, one that starts at its middle level at 42 px.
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
| | zoom 40 | 0/0/565, 71,190 | 0/6/559, 73,314 |
| | zoom 110 | 0/0/1,931, 243,306 | the same |
| 116267 | zoom 21 | 0/0/130, 16,380 | 0/59/71, 37,266 |
| | zoom 40, 110 | 35,154 and 102,312 | 36,216 and the same |

From the eyes, bushes and tufts, mean of four directions: 21662 215,075 to 269,213, 116267 73,157 to 96,843, 8778 45,571 to 53,039. The count does not speak against 42 px. If the light presets started every bush at its middle shape, the same views would take 165,949, 51,297 and 34,365, less than before the fix: a choice.

FIX.1414 (0fd216aff3) merges without a conflict and in meaning: it changes the bushes' colours, material and the sides' tint, no key and no shape; the test's changed parts do not overlap.
Not touched: the ground cover's clumps (`CoverSettle.LOD_KEY_RADIUS`) have keys of their own that do not count in the threshold either. Not measured.

## Handoff / resume

Updated: 2026-12-22, before any Godot run
Commit: d26f1fbfd3 on fix/1500-bush-switch-1222, on top of FEAT.728's cac2739cf5
Implemented: the sizes through one rule, tests, docs
Validation: Python tests of the facts registry, plant levels and data pass; no Godot run yet
Next action: after the bake far_levels_smoke, cover_plan_smoke, barrier_preload_smoke, the quick gate, a review
Blockers / unverified: looks and FPS on the laptop

## Finding 2026-12-22

NatureMeshes.with_lod_arrays() keys a drawn bush (Rustic_Bush_*, tussocks, thickets) by BUSH_LOD_ERROR (0.012 of its height times step), which assumes a 1 pixel level threshold. The light presets use 6 (DrawReach.LOD_PIXELS near). A bush that starts at its middle level therefore changes to its far level (about 24 cards of .78 size) at about 250 pixels of height instead of 42: a 1.4 m bush at about 8 m. Computed from the code, not seen yet. The user, 2026-12-22, on a laptop picture: "huge leafs. Plausible or a bug?" (a tree; see FEAT.728). Wanted: the switch at a stated number of real pixels on every preset, through the rule FEAT.728 makes for trees (lod_keys times the preset threshold), no second rule; Balanced and Full unchanged. Validation: far_levels_smoke with a check over the drawn bushes at every threshold; before/after picture on the Laptop preset, FPS in the same run as FEAT.728. Depends on FEAT.728 and FIX.1414 (same bushes, lands first).
