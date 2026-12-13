---
id: "FEAT.614"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/camera"
renamed_from: []
owner: "unassigned"
---

# FEAT.614 — Visuals 6: Oblique 3/4 town camera framing and diagonal default yaw
## Goal and scope

Sixth slice of the [Improving visuals track](../../../plan/visuals-track.md). Improve default town framing so players see facades, hanging lanterns, sky rim, and grazing cobblestone reflections instead of looking almost straight down at a cardinal grid:

- Offer a lower oblique 3/4 default camera pitch (~35-45 deg) and subtle diagonal default yaw (~25-35 deg) in towns (or as a selectable camera framing preset), keeping free rotation/zoom intact.
- Verify sight-line wall clearing (`SightClear`, `WallFade`) works smoothly at lower oblique angles in narrow town streets without clipping or hiding the figure.

Owned paths: `src/runtime/world/camera_rig.gd`, `src/runtime/world/third_person_camera.gd`, `src/runtime/world/sight_clear.gd`.

Fact and owner: `world.camera` (`src/runtime/world/camera_rig.gd`).

## Acceptance

- Oblique 3/4 town framing brings building facades, overhanging gables, glowing windows, lanterns, and grazing specular ground reflections into the default view while visually breaking the 90-degree room grid.
- Navigation readability, compass orientation, and wall-fade / sight clearing remain clean in narrow alleys and squares.

## Validation

- Off-screen Bree captures (`117078`, `117089`), camera smokes, and `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-12-13: Split into its own ticket (slice 6 of `docs/plan/visuals-track.md`) per user request ("write down the tickets, all 6 you had").

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-poc
Implemented: Ticket filed.
Validation: none yet
Next action: Evaluate default pitch/yaw and wall-fade behavior in Bree once FEAT.609-610 land.
Blockers / unverified: none
