---
id: "FEAT.793"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Graphics"
verification: {"scenario": "Neutral world, vegetation at 92 percent of neutral across distances and unchanged house paints"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "plant_colour_smoke"
deep_check: "graphics_settings_smoke"
stage: "handed-over"
branch: "feat/graphics-colour-793"
worktree: "mume3d-graphics793"
stage_note: "Neutral world and living vegetation share. Tests and independent reviews pending. Mixed terrain atlas stays unchanged."
assignment: {"session": "01a2af97-804c-7922-99be-aa7a1a71ddcc", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-graphics793", "branch": "feat/graphics-colour-793", "started": "2026-12-26T00:09:43Z"}
implementers: ["01a2af97-804c-7922-99be-aa7a1a71ddcc", "Graphics"]
review: {"reviewer": "batchfinal", "model": "gpt-6.3-astra high", "day": "2026-12-26", "sha": "ca07681e75", "verdict": "land", "check": ["plant_colour_smoke", "graphics_settings_smoke", "earth_bank_smoke", "architecture_smoke"], "source": "Graphics chat, independent batchfinal agent 2026-12-26", "topic": {}, "recorded_by": "01a2af97-804c-7922-99be-aa7a1a71ddcc"}
---

# FEAT.793 — Neutral world saturation and quieter vegetation with house paint preserved
## Goal and scope

User in Graphics, 2026-12-26. “Let's go with B for the world and C for vegetation. Keep the house colours as they are.”

Remove the enhanced atmosphere's 1.06 boost. Keep exposure, contrast, light, tone mapping and authored house colours. Use 0.92 relative to neutral for vegetation, preserving differences between species and regions. The shared screen adjustment applies once. Do not apply a second vegetation adjustment to houses or globally.

Owners are render.atmosphere and plant.colour_share. Respect ADR 0372 and the existing presets.

## Acceptance

- World saturation 1.00 on enhanced. Classic remains neutral. No change to paint data or the house shaders.
- Living vegetation looks calmer at all distances, including landscape grass, with no second reduction on shared materials. Preserve per-species variation and regional tints. Leave rocks, characters and unrelated materials alone.
- No new draw pass, textures, models, geometry, LOD changes or bake. Report any paths that need separate work.

## Validation

Check graphics_settings_smoke, plant_colour_smoke, tests/test_plant_colours.py and relevant shader and level checks. Compare to the approved offline Shire and Bree treatment when views are requested. Existing screenshot comparison at storage/graphics-abc-1225/Indemma.html is a visual reference, not a game run.

## Decisions and evidence

B and C refer to the saturation comparison, separate from the house detail tiers. The user wants real house colours. This change leaves house material inputs intact.

## Independent review 2026-12-26 · 0e05dad312 · colourfinal

- reviewer: colourfinal
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: 0e05dad312
- verdict: land
- check: plant_colour_smoke, graphics_settings_smoke, test_plant_colours.py
- remaining: Mixed terrain textures intentionally excluded. No new visual capture.
- source: Graphics chat, independent colourfinal agent review 2026-12-26
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Independent review 2026-12-26 · ca07681e75 · batchfinal

- reviewer: batchfinal
- model: gpt-6.3-astra high
- day: 2026-12-26
- sha: ca07681e75
- verdict: land
- check: plant_colour_smoke, graphics_settings_smoke, earth_bank_smoke, architecture_smoke
- source: Graphics chat, independent batchfinal agent 2026-12-26
- recorded_by: 01a2af97-804c-7922-99be-aa7a1a71ddcc

## Reviewed and gated 2026-12-26

ca07681e75 replaces 0e05dad312. The old side fixture used a removed block. The test now compares a real post across regions, matching the pending release's fixture. Static state removed and generated ownership page updated. Clean landing gate 7/7 Godot including earth_bank_smoke and plant_colour_smoke and 29/29 Python. Handed over by board request 618aa18c1188. No new captures. Mixed terrain textures with rock and roads keep their local colours.
