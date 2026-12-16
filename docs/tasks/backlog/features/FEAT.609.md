---
id: "FEAT.609"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "presentation/lighting"
renamed_from: []
owner: "unassigned"
landed: "f6e9f08c1bea 2026-12-13"
asked_user: "2026-12-16 f6e9f08c1bea a82e8e31ef3da4cb the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/visuals-poc"
---

# FEAT.609 — Visuals 1: Lighting and post-processing pass (AgX, subtle bloom, SSAO/SSR, sky ambient, aerial haze)
## Goal and scope

The user, 2026-12-13: "Please, add new track - improving visuals. And do a POC enabling your 1."

First slice of the [Improving visuals track](../../../plan/visuals-track.md): add an atmospheric lighting and post-processing pass to `MapLighting` and `GraphicsSettings` on Forward+ (with clean fallback on Mobile/Compatibility):

1. Filmic **AgX** tonemapping (`TONE_MAPPER_AGX`) replacing Godot's default Linear tonemapper.
2. Subtle HDR **Glow / Bloom** (`glow_enabled`, soft threshold above 1.0) so lanterns, flames, sky highlights, and future emissive windows gain warm halation without washing out UI or daylight.
3. **SSAO** contact shadows and **SSR** screen-space reflections (Forward+ only) so props ground to floors and wet streets/puddles reflect light.
4. **Sky-driven natural ambient and land light**: hemisphere sky contribution (`AMBIENT_SOURCE_BG`, raised sky share outdoors), richer sun-to-ambient contrast, and deeper cool twilight/dusk mood while keeping underground and night play readable.
5. Subtle **aerial depth haze** outdoors (soft sky-tinted distance depth fog that never obscures nearby play or underground rules).

Owned paths: `src/runtime/render/graphics_settings.gd`, `src/runtime/render/map_lighting.gd`, `src/runtime/hud/graphics_dialog.gd`, `tools/lib/capture_console.gd`, `tests/lighting_smoke.gd`, `tests/graphics_settings_smoke.gd`.

Fact and owner: `render.lighting` (`src/runtime/render/map_lighting.gd`), `render.graphics_settings` (`src/runtime/render/graphics_settings.gd`).

## Acceptance

- A dedicated toggle in `GraphicsSettings` and `GraphicsDialog` switches the Step 1 atmosphere/post-processing pass on and off live without restart (and `#graphics` supports it for before/after captures).
- On Forward+ with the pass enabled: AgX tonemapping, subtle HDR glow, SSAO, SSR, sky-driven ambient, and gentle outdoor aerial haze are active; underground/roofed readability and `gl_compatibility` / `mobile` paths remain intact.
- Before/after captures of Bree (`117078`, `117089`) and open country (`117097`) at day, twilight, and wet twilight demonstrate clear depth, contact shadows, and atmospheric contrast for user review.

## Validation

- `tests/graphics_settings_smoke.gd` and `tests/lighting_smoke.gd` pass.
- Off-screen Forward+ before/after capture set via `tools/capture_console.gd` in `<storage>/visuals-poc/`.
- `tools/quick_gate.sh` and `tools/handover_check.sh` before hand-over.

## Decisions and evidence

- 2026-12-13: User initiated the Improving visuals track and requested a Step 1 POC first.

## Handoff / resume

Updated: 2026-12-13
Commit: feat/visuals-poc
Implemented: `GraphicsSettings` Atmosphere row (`classic` / `enhanced`, `classic` in `Minimum`/`Laptop` presets and on Compatibility, `enhanced` in `Balanced`/`Full`; AgX tone mapping with exposure 0.96 / white 4.5, subtle HDR bloom threshold 1.15, Forward+ SSAO and SSR without SSIL), `MapLighting` daylight-scaled sky ambient (`0.22` night to `0.45` day), soft shadows, warm lantern tint, and outdoor aerial depth haze, `LandBake` effective natural land light, `GraphicsDialog` live Atmosphere row, `CaptureConsole` `#graphics atmosphere|land_light`, `docs/contracts/facts.json` row `render.atmosphere`, and smoke coverage in `tests/graphics_settings_smoke.gd` and `tests/lighting_smoke.gd`.
Validation: Forward+ off-screen before/after captures in `<storage>/visuals-poc/after-tuned/` verified balanced daylight, twilight, golden hour, and wet-night readability; `facts.py check` clean; `quick_gate.sh` running on HEAD.
Next action: Hand over `feat/visuals-poc` to Coordinator after `quick_gate.sh` and `handover_check.sh`.
Blockers / unverified: Mobile/Compatibility visual capture.
