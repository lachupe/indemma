---
id: "FEAT.833"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2af97-804c-7922-99be-aa7a1a71ddcc"
verification: {"visual": "Natural grass and clear flowers, distinct rock shapes and stable shrub silhouettes in matched game views"}
topic_plan: "self"
fast_check: "Geometry, bounds and distance checks"
deep_check: "Matched before and after in real rooms and measured triangle budgets"
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
stage: "in-progress"
branch: "feat/scenery-1227"
worktree: "mume3d-visual1227"
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-visual1227", "branch": "feat/scenery-1227", "started": "2026-12-27T14:30:15Z"}
---

# FEAT.833 — Refine common rocks, grass, wildflowers and the remaining shrub distance levels
## Goal and scope

Request from the user 2026-12-27. “Yes, let's do the rocks, grass and wildflowers. And finish the remaining bushes in parallel with workers. Show me the before and after in the actual game. Keep working!”

Improve the common scenery meshes on top of FIX.2051. Preserve all placement and natural sharing under ADR 0498. Keep model.replacement and plant.bush_sprays as the existing selection and generation owners.

## Acceptance

- Distinguish slab, boulder and angular rock at a glance. Grass varies in lean and height. Wildflowers read as flower heads.
- Juniper and heather retain their outline across detail changes. Review bilberry, hazel, gorse and brambles without erasing species differences.
- Preserve room content, camera, house colours, lighting and level budgets. Compare actual game views before and after.
Capture rooms: 13860, 97570, 120909, 14337

## Validation

cover_plan_smoke, barrier_preload_smoke and matched real-room images.

## Decisions and evidence

The 2026-12-27 model review found 110011 edge rocks and a change of projected area at the first authored shrub switch. Compare like for like on the same baked map.

## Handoff / resume

Before and after the runtime changes, use identical camera and preset.
