---
id: "FEAT.613"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "presentation/world"
renamed_from: []
owner: "unassigned"
landed: "5909c3f711c1 2026-12-13"
asked_user: "2026-12-16 5909c3f711c1 65b88b0e487d5565 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/visuals-356"
---

# FEAT.613 — Visuals 5: Town ground macro-variation, organic road/plaza borders and puddle pooling
## Goal and scope

Fifth slice of the [Improving visuals track](../../../plan/visuals-track.md). Break uniform tile repetition and sharp axis-aligned road/plaza boundaries in towns:

- Add macro dampness, moss, wall-base grime, and stone color/size variation noise across town cobblestones in `terrain_body.gdshaderinc`.
- Soften and organically curve transitions where dirt roads meet cobblestone plazas so streets do not show hard rectangular grid strips.
- Pool reflective wet puddles in low cobble depressions so SSR and warm lantern reflections (FEAT.609 / FEAT.610) catch naturally across wet streets.

Owned paths: `src/runtime/world/shaders/terrain_body.gdshaderinc`, `src/shared/world/shaders/ground_cover.gdshaderinc`.

Fact and owner: `world.terrain_shader` (`src/runtime/world/shaders/terrain_body.gdshaderinc`).

## Acceptance

- Town plazas and road junctions blend organically without axis-aligned rectangular seams.
- Cobblestones show macro dampness, grime along walls/curbs, and natural puddle pooling when wet.

## Validation

- Off-screen Bree captures (`117078`, `117089`) in dry and wet twilight, plus `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-12-13: Split camera framing out to FEAT.614 so all 6 visual gaps have dedicated tickets in `docs/plan/visuals-track.md`.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-356
Implemented: Added world-continuous cobblestone mineral macro-variation, patchy mortar moss, damp patches, wall-base grime (`RoomMaterials.dress_floor_walls` passing `wall_grime_sides` to all `CITY` floors), feathered organic road-to-plaza borders, and translucent dark stone-hollow rain puddles with mirror-flat normals and subtle Fresnel sky reflections in `ground_cover.gdshaderinc` and `terrain_body.gdshaderinc`; registered `world.town_ground`.
Validation: `architecture_smoke.gd` (46 checks), Forward+ Bree captures across dry day, wet day, twilight and wet night (0 shader errors).
Next action: Land `feat/visuals-356` via Coordinator.
Blockers / unverified: none
