---
id: "FEAT.886"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Light draws the approved two-level replacements with intact bark and cutouts and Full stays unchanged"}
topic_plan: "self"
fast_check: "tree_foliage_smoke tree_kit_switch_smoke"
deep_check: "Green Fields 3017 Light and Full model selection, material and level checks"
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
