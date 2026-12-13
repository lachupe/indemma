---
id: "FEAT.610"
kind: "feature"
status: "open"
priority: "P2"
area: "presentation/lighting"
renamed_from: []
owner: "unassigned"
---

# FEAT.610 — Visuals 2: Warm town street lighting and emissive building windows at dusk and night
## Goal and scope

Second slice of the [Improving visuals track](../../../plan/visuals-track.md). Create the warm-vs-cool twilight split in towns:

- Add emissive window masks / warm interior pane materials to town buildings, driven smoothly by `1.0 - daylight` (off at midday, warm amber at dusk and night) so HDR bloom from FEAT.609 creates soft window glow.
- Place distance-culled, non-shadow-casting warm `OmniLight3D` pools and subtle glowing glass bulbs/halos on street lamp posts in towns on Forward+ (keeping Compatibility within its per-mesh light cap).

Owned paths: `src/runtime/rooms/room_lamps.gd`, `src/runtime/render/map_lighting.gd`, `src/runtime/world/shaders/palette.gdshader`, town building materials and lamp props.

Fact and owner: `render.lamps` (`src/runtime/rooms/room_lamps.gd`, `src/runtime/render/map_lighting.gd`).

## Acceptance

- Town buildings show warm glowing windows at dusk and night and turn dark/reflective by day.
- Street lamp posts in Bree cast visible warm amber pools onto wet and dry cobblestones without dropping lights or breaking Compatibility limits.

## Validation

- `tests/lighting_smoke.gd` and off-screen dusk/night Bree captures via `tools/capture_console.gd`.

## Decisions and evidence

- 2026-12-13: Filed as slice 2 of `docs/plan/visuals-track.md` after FEAT.609.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-poc
Implemented: Ticket filed.
Validation: none yet
Next action: Start after user reviews FEAT.609 POC.
Blockers / unverified: depends on FEAT.609
