---
id: "FEAT.614"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "presentation/camera"
renamed_from: []
owner: "unassigned"
landed: "5909c3f711c1 2026-12-13"
asked_user: "2026-12-16 5909c3f711c1 3e64d6a90e9f4d8d the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/visuals-356"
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
Commit: feat/visuals-356
Implemented: Added selectable High View framing presets (`Classic north` and `Oblique 3/4` at 0.60 rad pitch, 0.49 rad diagonal yaw, 22.0 zoom) in `CameraController` + `OrbitRig.align_yaw()`, persisted in user settings (`high_framing`), exposed via `#view oblique` and `Settings > Camera > High view framing`, verified smooth `SightClear` sight-line clearing at oblique pitch; registered `camera.high_framing`.
Validation: `landscape_view_rules_smoke.gd` (450 checks), `architecture_smoke.gd` (46 checks), Forward+ Oblique 3/4 Bree captures (0 shader errors).
Next action: Land `feat/visuals-356` via Coordinator.
Blockers / unverified: none
