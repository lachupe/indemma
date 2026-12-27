---
id: "FEAT.818"
kind: "feature"
status: "open"
priority: "P1"
track: "Hardening"
area: "feature"
renamed_from: []
owner: "01a2af97-804c-7922-99be-aa7a1a71ddcc"
verification: {"scenario": "Fine leaves and stable levels across all Rustic bushes and both thickets"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "foliage_level_smoke"
deep_check: "cover_plan_smoke, shader_compile_smoke and a Shire view"
review: {"reviewer": "darkfinal", "model": "gpt-6-luna", "day": "2026-12-27", "sha": "67354a3296bf", "verdict": "land", "check": ["cover_plan_smoke", "foliage_level_smoke"], "source": "<storage>/trees794/all/dark-final.md", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc"]
stage: "handed-over"
branch: "feat/bushes-1227"
worktree: "mume3d-bushes794"
stage_note: "feat/bushes-1227 @ 67354a3296. Eleven upgrades incl dark ground thicket. 8/8 Godot, 19 Python modules passed, both reviews and handover green. Shire zoom in storage/trees794/all. No bake or placement changes. Extra Beorn reds on base too."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "machine": "archalpha", "worktree": "mume3d-bushes794", "branch": "feat/bushes-1227", "started": "2026-12-27T07:52:55Z"}
---

# FEAT.818 — Fine leaves and shared distance levels for all eight Rustic bushes and both side thickets
## Goal and scope

Request from the user on 2026-12-27 after the Shire trial. “Looks great, how many did you edit? Do ll of them!” “And a few missing too”
Replace the large leaf plates across the eight generated Rustic bush shapes and both side thickets. Keep their placements, twigs, dry colours and lighter distance levels. FEAT.736 covers the three absent shrub species separately.
Decision under ADR 0560. The approved trial was B, C, D and the dense thicket. The user declined a repeat ThinkPad run.

Fact and owner: `model.replacement`, data/props/rules.json:model_set. The existing field geometry is built by FieldFoliage.

## Acceptance

- The bushes and thickets use fine leaf sprays on the existing branches, including reduced and hedge uses. The dense edge stays closed and the open one remains airy.
- Each zoom level keeps its silhouette, colour, ground contact and triangle budget. Grass and unrelated plants keep their own materials.

## Validation

Use foliage_level_smoke, cover_plan_smoke, shader_compile_smoke and a Shire view to check the actual draw.

## Decisions and evidence

The trial at aa8d88af0b measured the automatic levels at 910, 480 and 126 triangles for each of B, C and D. The close whole-scene comparison used four blocks with the same nearby plants. Its trial-only mesh swap must stay out of the game.

## Handoff / resume

Updated 2026-12-27. Implementation in progress. Verify the integrated material and geometry before handover.

## Independent review 2026-12-27 · 6b32dab78d5b · verdicttip

- reviewer: verdicttip
- model: gpt-6-luna
- day: 2026-12-27
- sha: 6b32dab78d5b
- verdict: land
- check: cover_plan_smoke, foliage_level_smoke
- source: <storage>/trees794/all/verdict.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-27 · 67354a3296bf · darkfinal

- reviewer: darkfinal
- model: gpt-6-luna
- day: 2026-12-27
- sha: 67354a3296bf
- verdict: land
- check: cover_plan_smoke, foliage_level_smoke
- source: <storage>/trees794/all/dark-final.md
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc
