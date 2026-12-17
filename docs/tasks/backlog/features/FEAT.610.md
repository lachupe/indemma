---
id: "FEAT.610"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "presentation/lighting"
renamed_from: []
owner: "unassigned"
landed: "1584784968f1 2026-12-13"
asked_user: "2026-12-16 1584784968f1 7d69c279e2ae0fe4 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/visuals-610-warm-lights"
---

# FEAT.610 — Visuals 2: Warm town street lighting, torches, campfires, carried lights and inhabited building windows
## Goal and scope

Second slice of the [Improving visuals track](../../../plan/visuals-track.md). Create the warm-vs-cool twilight split in towns and bring torches, campfires, Blue Mountains lanterns, carried light sources and inhabited windows to life:

- `PropLights` (`src/runtime/rooms/prop_lights.gd`, `src/runtime/world/shaders/lamp_glow.gdshader`): unified HDR flame/orb/OmniLight3D attachment across 70+ light prop models (town street lamps, Blue Mountains wall lanterns/pedestal lamps/stone bowls/chandeliers/dwarven torches/fireplaces, cave/dungeon sconces/braziers/hanging lanterns, campfires/fire pits/spits/hearths, candles, and inhabited building porch lanterns on `PortalIcon` and `LocalSpaceRoot` shells).
- `RoomWindows` (`src/runtime/rooms/room_windows.gd`, `src/runtime/world/shaders/window_glow.gdshader`): batched `MultiMeshInstance3D` dark timber frames and mullioned leaded panes on exterior walls of inhabited `ROOFED` rooms facing `OPEN` rooms (cities, towns, villages, inns, shops, standalone farmhouses/cottages/watchtowers; excluding ruins, abandoned/burned buildings, crypts/tombs/barrows, caves, sheds/barns/cellars/dungeons/sewers), driven by global shader uniform `night_glow` with lived-in variation (~72% lit, ~92% in inns/taverns/shops/gatehouses).
- HDR fire & carried light polish: `fire.gdshader` HDR core multiplier for AgX bloom; `BodyProps.material()` emissive glow without `SHADING_MODE_UNSHADED`; `CarriedLight.light_color()` tinting player carried light pool (torch, lantern, magic staff, ruby/sapphire/emerald/amethyst/topaz gems) via `MapLighting.set_carried_light_color()`.
- Zero extra light cost on `Classic` (`Minimum`/`Laptop` presets), `Mobile` and `gl_compatibility` (`PropLamp` OmniLight3Ds activate only on Forward+ `Enhanced`).

Owned paths: `src/runtime/rooms/prop_lights.gd`, `src/runtime/rooms/room_windows.gd`, `src/runtime/world/shaders/lamp_glow.gdshader`, `src/runtime/world/shaders/window_glow.gdshader`, `src/runtime/world/shaders/fire.gdshader`, `src/runtime/render/map_lighting.gd`, `src/runtime/bodies/body_props.gd`, `src/runtime/bodies/carried_light.gd`, `src/runtime/rooms/map_props.gd`, `src/runtime/rooms/map_room_view.gd`, `src/runtime/rooms/portal_icon.gd`, `src/runtime/world/local_space_root.gd`, `src/runtime/world/room_occupants_bodies.gd`, `src/runtime/app/explorer_root.gd`, `src/runtime/app/map_explorer.gd`.

Facts and owners: `render.prop_lights` (`src/runtime/rooms/prop_lights.gd:attach`), `render.room_windows` (`src/runtime/rooms/room_windows.gd:build`).

## Acceptance

- Inhabited buildings show warm golden-amber mullioned windows and porch lanterns at dusk and night and turn dark/off by midday.
- Street lamp posts in Bree cast visible warm amber pools onto wet and dry cobblestones; Blue Mountains halls and wall lanterns, cave torches, and outdoor campfires emit HDR flames/glow and warm light pools without breaking Classic/Laptop or Compatibility limits.
- Player carried light sources emit HDR glow and tint the player's light pool by item type.

## Validation

- `tests/architecture_smoke.gd`, `tests/carried_light_smoke.gd`, `tests/lighting_smoke.gd`, `tools/quick_gate.sh`, and Forward+ off-screen captures (Bree wet night/twilight/day, Blue Mountains halls & wall lanterns, cave torches, outdoor forest campfire).

## Decisions and evidence

- 2026-12-13: Filed as slice 2 of `docs/plan/visuals-track.md` after FEAT.609.
- 2026-12-13: Expanded scope per user direction to include Blue Mountains lanterns/torches, cave torches, campfires, player carried light sources, and inhabited buildings outside cities (farmhouses, cottages, inns, watchtowers). Forward+ captures verified across 8 scenes with 0 shader errors.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-610-warm-lights
Implemented: `PropLights`, `RoomWindows`, `lamp_glow.gdshader`, `window_glow.gdshader`, HDR `fire.gdshader`, carried light HDR emission & color tinting, Forward+ night-only/Classic gating in `MapLighting`, inhabited porch lanterns on `PortalIcon` and `LocalSpaceRoot` shells, facts registered in `docs/contracts/facts.json`.
Validation: `architecture_smoke.gd` (46 checks), `carried_light_smoke.gd` (41 checks), `lighting_smoke.gd` (335 checks), `tools/facts.py check` (340 rows), Forward+ 8-scene visual verification (0 shader errors); running `tools/quick_gate.sh` and `tools/handover_check.sh`.
Next action: Land `feat/visuals-610-warm-lights` via Coordinator; next slice is `FEAT.611`.
Blockers / unverified: none
