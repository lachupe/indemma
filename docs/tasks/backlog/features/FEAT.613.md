---
id: "FEAT.613"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/world"
renamed_from: []
owner: "unassigned"
---

# FEAT.613 — Visuals 5: Town ground macro-variation, puddle transitions and oblique town camera framing
## Goal and scope

Fifth slice of the [Improving visuals track](../../../plan/visuals-track.md). Break tile/grid rigidity in towns:

- Add macro dampness, moss, grime-along-walls, and organic curved road/plaza borders to town cobblestones (`terrain_body.gdshaderinc`) so streets do not show hard axis-aligned rectangular seams.
- Evaluate and offer a slightly lower oblique 3/4 town camera preset (~38–42° pitch, diagonal default yaw) so players see building facades, lanterns, twilight sky, and grazing cobble reflections instead of looking straight down at tiles.

Owned paths: `src/runtime/world/shaders/terrain_body.gdshaderinc`, `src/runtime/world/camera_rig.gd`, `src/runtime/world/third_person_camera.gd`.

Fact and owner: `world.terrain_shader` (`src/runtime/world/shaders/terrain_body.gdshaderinc`), `world.camera` (`src/runtime/world/camera_rig.gd`).

## Acceptance

- Town plazas and road junctions blend organically with macro wet/moss/dirt variation.
- Diagonal oblique town framing shows facades, sky rim, and grazing specular/puddle reflections without harming navigation readability.

## Validation

- Off-screen Bree captures (`117078`, `117089`) and `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-12-13: Filed as slice 5 of `docs/plan/visuals-track.md`.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-poc
Implemented: Ticket filed.
Validation: none yet
Next action: Start after FEAT.609–FEAT.611.
Blockers / unverified: none
