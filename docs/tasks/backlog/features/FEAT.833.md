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
stage: "handed-over"
branch: "feat/scenery-1227"
worktree: "mume3d-visual1227"
stage_note: "Scenery, stacked with FIX.2051, FEAT.736 and FEAT.818. Eight real-game pairs at storage/trees794/next/index.html on pre-merge 1c6d585f10. Corrected winding. Rock differences subtle, 3 baseline rooms still loading. No new laptop result for this delta. Recheck garden and LODs in package."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-visual1227", "branch": "feat/scenery-1227", "started": "2026-12-27T14:30:15Z"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
review: {"reviewer": "sceneryfinal", "model": "gpt-6-luna", "day": "2026-12-27", "sha": "f2002bd43c0a", "verdict": "land", "check": ["cover_plan_smoke", "barrier_preload_smoke", "warm_kinds_smoke", "architecture_smoke"], "source": "<storage>/trees794/next/merge2.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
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

## Independent review 2026-12-27 · 1cdb480cf293 · sceneryfinal

- reviewer: sceneryfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: 1cdb480cf293
- verdict: land
- check: cover_plan_smoke, barrier_preload_smoke
- source: <storage>/trees794/next/review2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · a9043ba618d8 · sceneryfinal

- reviewer: sceneryfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: a9043ba618d8
- verdict: land
- check: cover_plan_smoke, barrier_preload_smoke, warm_kinds_smoke
- source: <storage>/trees794/next/review2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · 1c6d585f1024 · sceneryfinal

- reviewer: sceneryfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: 1c6d585f1024
- verdict: land
- check: cover_plan_smoke, barrier_preload_smoke, warm_kinds_smoke
- source: <storage>/trees794/next/petal2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · 5c0300158646 · sceneryfinal

- reviewer: sceneryfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: 5c0300158646
- verdict: land
- check: cover_plan_smoke, barrier_preload_smoke, warm_kinds_smoke
- source: <storage>/trees794/next/merge2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · f2002bd43c0a · sceneryfinal

- reviewer: sceneryfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: f2002bd43c0a
- verdict: land
- check: cover_plan_smoke, barrier_preload_smoke, warm_kinds_smoke, architecture_smoke
- source: <storage>/trees794/next/merge2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Note 2026-12-28

Laptop 2026-12-28, warm Mobile, 95fa617f8b against a9043ba618, two runs each: room 13860 49.5 and 52.2 against 53.2 and 52.6 fps, room 97570 25.3 and 25.4 against 25.6 and 25.5 fps. No measurable cost. 97570 draws the same primitives in both, so it may hold few changed models. storage/topics/laptop-1228/RESULTS.md
