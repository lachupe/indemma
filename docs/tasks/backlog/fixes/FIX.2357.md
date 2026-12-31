---
id: "FIX.2357"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "Every test the ticket names passes on main"}
topic_plan: "self"
fast_check: "the named smokes and Python tests"
deep_check: "nightly run on main"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/house-door-leaf-0101"
worktree: "mume3d-bf-964"
stage_note: "In work since 31 Dec evening, brief in storage/topics/bugfixing-1230/o1-doors"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-964", "branch": "fix/house-door-leaf-0101", "started": "2026-12-31T19:45:51Z"}
---

# FIX.2357 — Tests landed red with package wide1229b
## Goal and scope

Request: the user, 2026-12-29, after the package's gate failed: "land the bake, land the non-bake and we keep working on the fixes. Be it bake or not".
Outcome: every test postponed at the landing of package wide1229b is green on main again, or has its own ticket.

## Acceptance

- Green on main: elven_lids_map_smoke entrance_models_smoke lighting_smoke props_smoke room_materials_smoke side_one_drawer_smoke town_sides_smoke warm_held_smoke test_city_crowns test_door_fit test_hand_wall_kits_baked test_house_drawers_ratchet test_tharbad_small_baked.

## Validation

The tests named above.

## Decisions and evidence

Gate at 6577154abb; logs in storage/packages/wide1229b/land.log, notes in storage/tmp/bake-rerun-1229/reds-sweep.md.

## Handoff / resume

Updated: 2026-12-29
Next action: land the fixes already on integration/bake-1229-1300 (lighting, elven lids, city crowns, Tharbad small, most of entrance models).

## Decisions and evidence

30 Dec, measured on main a4ff71d72f, rented run main-1230-084650-1136930: green: elven_lids_map, entrance_models, lighting, room_materials, side_one_drawer, town_sides, test_city_crowns, test_door_fit, test_hand_wall_kits_baked, test_house_drawers_ratchet. Red: props_smoke, warm_held_smoke. test_tharbad_small_baked: see its own log.

## Note 2026-12-30

warm_held_smoke and test_tharbad_small_baked.py are green (run scratch-bf-check-main-1230-1230-230914-2068675 on main dd87acf460, 2026-12-30); all others were green on a4ff71d72f. Only props_smoke is left, as in FIX.2371: FIX.2416 and fix/props-smoke-released-1230.

## Note 2026-12-31

Per test, from logs (no run of my own). Red on main 2081f0838b: test_house_drawers_ratchet (elven_roofs.json older than the map; cure FIX.2414, today's bake does not regenerate it) and props_smoke (FIX.2360). Red only before today's bake, owed after it: test_city_crowns (stored Fornost crowns, found.json), test_tharbad_small_baked (occupied street plot mume:14294317, MAPEDIT.1804). Green in fix-bake-reds-1231 aae3611d2b: test_door_fit, test_hand_wall_kits_baked. room_materials_smoke exit 0 on 308a4aa54f. Owed, no run on main 2081f0838b or the bake line: elven_lids_map_smoke entrance_models_smoke lighting_smoke side_one_drawer_smoke town_sides_smoke warm_held_smoke. Table: storage/topics/bugfixing-1230/d8-findings.md.

## Note 2027-01-01

1 Jan, on 7905a77fa8: of the tests named here only test_fornost_small (MAPEDIT.1829) and test_house_drawers_ratchet (FIX.2414) are red; props_smoke, warm_held, warm_kinds, hand_edits_hold pass. Table: storage/topics/bugfixing-1230/o1-doors/findings.md.
