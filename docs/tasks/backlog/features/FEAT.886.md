---
id: "FEAT.886"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Models"
verification: {"scenario": "Light draws the approved two-level replacements with intact bark and cutouts and Full stays unchanged"}
topic_plan: "self"
fast_check: "tree_foliage_smoke tree_kit_switch_smoke"
deep_check: "Green Fields 3017 Light and Full model selection, material and level checks"
stage: "in-progress"
branch: "feat/886-light-models-1229"
worktree: "mume3d-light886"
assignment: {"session": "01a2bf06-b9d7-7ae2-abd0-0a239a0e2934", "name": "Models", "machine": "archalpha", "worktree": "mume3d-light886", "branch": "feat/886-light-models-1229", "started": "2026-12-29T01:23:41Z"}
implementers: ["01a2bf06-b9d7-7ae2-abd0-0a239a0e2934", "Models"]
review: {"reviewer": "review886b", "model": "GPT-6", "day": "2026-12-29", "sha": "875aa738443c", "verdict": "land", "check": ["tree_foliage_smoke", "far_levels_smoke", "tree_kit_switch_smoke", "barrier_preload_smoke", "test_plant_colours.py", "test_plant_levels.py", "test_asset_census.py"], "source": "storage/models3017/review2.md", "topic": {}, "recorded_by": "01a2bf06-b9d7-7ae2-abd0-0a239a0e2934"}
---

# FEAT.886 — Ship the approved Light oak, beech, woven fence and thicket with their distant levels
## Goal and scope

“Looks great, land this” on 29 December 2026 approves the four Green Fields models shown for the Minimum and Laptop presets. Apply them across the Light kit wherever their corresponding models are used. Keep the approved art and distance geometry in the private props library. Preserve existing preload and texture budgets under ADRs 0469 and 0573.

The model.replacement owner is data/props/rules.json model_set. NatureMeshes builds the selected model and its levels. This narrows the Light trial clause of ADR 0560 to the remaining models.

## Acceptance

- Light draws the approved leaf cutouts for oak and beech with their own bark, and a leafy thicket and woven wattle fence. Preserve the effective tree heights and existing placement.
- Each has a cheaper distant level. Near and distant retain compatible materials. Both kits can be selected in one session and Full keeps the existing detailed crowns.
- All new assets and sidecars are available at release and the game can preload them. Preserve the source GLBs in the library.

## Validation

Check tree_foliage_smoke, far_levels_smoke and tree_kit_switch_smoke, release closure, the import and stand-in records and the landing gate. Compare model and material selection at Green Fields 3017. Track laptop timing separately and make no frame-rate claim.

## Decisions and evidence

The user approved the offline previews and requested landing on 29 December 2026. FEAT.659 holds the wider Minimum audit. Private trial inputs and measurements are in storage/models3017. The heather and clover finding is separate under FIX.2242.

## Handoff / resume

Implement and verify the Light kit replacements, then hand the reviewed branch to the coordinator.

## Independent review 2026-12-29 · c7043a3f873b · review886b

- reviewer: review886b
- model: GPT-6
- day: 2026-12-29
- sha: c7043a3f873b
- verdict: land
- check: tree_foliage_smoke, far_levels_smoke, tree_kit_switch_smoke, test_plant_colours.py, test_plant_levels.py, test_asset_census.py
- source: storage/models3017/review2.md
- recorded_by: 01a2bf06-b9d7-7ae2-abd0-0a239a0e2934

## Independent review 2026-12-29 · 875aa738443c · review886b

- reviewer: review886b
- model: GPT-6
- day: 2026-12-29
- sha: 875aa738443c
- verdict: land
- check: tree_foliage_smoke, far_levels_smoke, tree_kit_switch_smoke, barrier_preload_smoke, test_plant_colours.py, test_plant_levels.py, test_asset_census.py
- source: storage/models3017/review2.md
- recorded_by: 01a2bf06-b9d7-7ae2-abd0-0a239a0e2934

## Note 2026-12-29

Reviewed and pushed feat/886-light-models-1229 @ 875aa738443c. Green Fields east side data matches six wattle panels, seven thickets and two trees. Source triangle totals 6186 to 4208 near, 1869 at distance for those instances. Import and release census passed. 44 Python modules and 10/11 Godot passed including kit switch and all model checks. props_smoke fails on shackles in 118890, missing main result requested from coordinator (832a96a6edd0). Evidence in storage/models3017/gate.log and room-check.txt. No laptop timing.
