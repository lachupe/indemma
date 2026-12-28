---
id: "FEAT.837"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2af97-804c-7922-99be-aa7a1a71ddcc"
verification: {"visual": "Recognizable rock shapes and softer varied meadow grass with stable ground contact"}
topic_plan: "self"
fast_check: "cover_plan_smoke and foliage_level_smoke"
deep_check: "Matched game close-ups before and after"
review: {"reviewer": "stonefinal", "model": "gpt-6-luna", "day": "2026-12-28", "sha": "8cb3b87a6cd2", "verdict": "land", "check": ["cover_plan_smoke", "foliage_level_smoke"], "source": "<storage>/trees794/stone/review2.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
stage: "handed-over"
branch: "feat/scenery-ready-1227"
worktree: "mume3d-sceneryready1227"
stage_note: "8cb3b87a6c merges ed06893ce5 keeping landed bush cutout and retaining the reviewed scenery vertex tint helper. Inclusive garden, thorn bushes, shrubs, flowers, grass and rocks."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-sceneryready1227", "branch": "feat/scenery-ready-1227", "started": "2026-12-27T20:54:12Z"}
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

## Independent review 2026-12-27 · a92346e14f3c · stonefinal

- reviewer: stonefinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: a92346e14f3c
- verdict: land
- check: cover_plan_smoke, foliage_level_smoke
- source: <storage>/trees794/stone/review2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · 908929c42c77 · stonefinal

- reviewer: stonefinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: 908929c42c77
- verdict: land
- check: cover_plan_smoke, foliage_level_smoke
- source: <storage>/trees794/stone/review2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-28 · 8cb3b87a6cd2 · stonefinal

- reviewer: stonefinal
- model: gpt-6-luna
- day: 2026-12-28
- sha: 8cb3b87a6cd2
- verdict: land
- check: cover_plan_smoke, foliage_level_smoke
- source: <storage>/trees794/stone/review2.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc
