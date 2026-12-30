---
id: "FIX.2242"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "Small foliage keeps recognizable gaps and coverage through texture and geometry level changes without raising the preset budget"}
topic_plan: "self"
fast_check: "Compare alpha coverage on imported LOD1 UVs at each texture tier"
deep_check: "Compare cutout foliage at base and near residency on Minimum and Laptop in Godot"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-1784"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1784", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:08:51Z"}
---

# FIX.2242 — Keep heather and clover visible when Minimum streams small foliage textures
## Goal and scope

The user asked on 29 December 2026, “Can you check other min settings models?” The Green Fields model audit found severe loss of heather and clover visibility in the compressed texture levels selected on Minimum. Confirm the loss in the game and preserve leaf coverage through residency and distance changes. Keep ADR 0573 memory and preload behaviour. No new geometry is assumed necessary.

The registry assigns model.texture_stream to src/runtime/render/texture_stream.gd advance. Check the authored Tevy combined atlas and mip generation before deciding which stage needs correction.

## Acceptance

- Heather and clover keep visible foliage and gaps on Minimum and Laptop, including the first small texture and the nearby texture. Avoid solid rectangles.
- Preserve the budget, plant placement, brush footprints and other plants including bilberry. Compare each plant to itself across levels.

## Validation

Use the original and selected compressed levels and the UVs of the matching geometry. Check coverage over the selected leaf triangles with the material cutoff. Verify under normal lighting at ground level and from above on the streaming renderer, moving between levels. Check the base and promoted textures and record GPU memory and timing.

## Decisions and evidence

Arch checkout 98a5503365. See storage/models3017/audit/measure.py, coverage.csv and limits.png. With the geometry fixed at LOD1, 200000 area-weighted samples per plant and bilinear sampling at threshold 0.5, the 128 px cap selects 65×32 for heather and 81×32 for clover. Their passing areas relative to the top mip were 0.31% and 0.21%. Bilberry kept 96.93%. These are offline estimates. The shader and actual residency remain to be verified.

## Handoff / resume

On 29 December 2026 the audit was complete. No runtime change or in-game verification yet. Confirm material threshold and mip residency on a visible patch before changing the pipeline.

## Independent review 2026-12-30 · cdb0ffbcf22b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: cdb0ffbcf22b
- verdict: land
- check: texture_stream_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
