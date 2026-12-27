---
id: "FEAT.837"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Recognizable rock shapes and softer varied meadow grass with stable ground contact"}
topic_plan: "self"
fast_check: "cover_plan_smoke and foliage_level_smoke"
deep_check: "Matched game close-ups before and after"
---

# FEAT.837 — Distinguish rock silhouettes close up and soften meadow grass
## Goal and scope

Request from the user on December 27, 2026

> Yes, let's do another pass on the rocks and soften the grass too. Can we see the rocks up close, before and after? And show me the Rose Garden once it lands. Keep working!

Build on FEAT.833. Keep rock placement, grass density and detail budgets. The garden follows FIX.2051 after landing. RockDetail owns scenery.rock_detail and CoverSettle builds the shared clumps from CoverPlan.

## Acceptance

- Distinguish slabs, rounded rocks and angular rocks up close without changing the placement envelope.
- Soften grass colour and shape without additional blades or a lighting change.

Capture rooms: 14337, 97570

## Validation

Run cover_plan_smoke and foliage_level_smoke and compare matched game views.

## Decisions and evidence

The first pass retained the original silhouettes too closely. Keep the existing shared mesh path.
