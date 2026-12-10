---
id: "FIX.p-mobile-the-land-s-near-bake-passes-land"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.p-mobile-the-land-s-near-bake-passes-land — Mobile: the land's near bake passes land up to 4 off a byte and alpha 2-bit (A2B10G10R10 3D buffer)
## Goal and scope

On the Mobile renderer LandBake draws its passes into Godot's Mobile 3D colour buffer, A2B10G10R10_UNORM with a
luminance multiplier of 2 (Godot `render_forward_mobile.cpp` `_render_buffers_get_preferred_color_format()`,
`render_scene_buffers_rd.cpp` `get_base_data_format()` / `get_luminance_multiplier()`), then blitted into the RGBA8
target. The bytes the producer writes do not land: measured with `tests/land_bake_alpha_smoke.gd@mobile` (random RGBA
bytes written through `to_output()` with the bake's own viewport and blend), worst byte off (4, 4, 4, 47) in
(r, g, b, a). The near passes' packed bytes (`land_near_bytes()`: ground and road layer ids, weights) go the same path
on today's main, so on Mobile the near detail can read wrong layer ids. Owned paths: `src/runtime/world/land_bake.gd`
(`available()`), `src/runtime/world/shaders/world_terrain_body.gdshaderinc`.

Fact and owner: none (renderer capability); LandBake.available() decides where LandBake runs.

## Acceptance

- No renderer draws near levels whose bytes do not land exact: `tests/land_bake_alpha_smoke.gd` on Forward+ and Mobile.

## Validation

`tests/run_all.sh land_bake_alpha_smoke@forward_plus land_bake_alpha_smoke@mobile`.

## Decisions and evidence

- 2026-12-10, main (PERF.62 piece A): one try with an 8-bit 3D target on Mobile; if no setting gives exact bytes,
  LandBake stays off on Mobile and the placer draws from the shipped levels alone, as on Compatibility. Godot's source:
  no setting renders Mobile's 3D pass straight into RGBA8; `use_hdr_2d` makes it RGBA16F, which holds linear values (the
  near arrays and the placer read sRGB-encoded bytes), so not the same contract.
- Measured on the test machine 2026-12-10, feat/land-far-game @ 54c1ad001d (log in the storage tests folder
  indemma-tests-3331246, land_bake_alpha_smoke@mobile.log): worst (4, 4, 4, 47); Forward+ exact.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: on feat/land-far-game (PERF.62 piece A)
Implemented: LandBake.available() is false on Mobile (feat/land-far-game).
Validation: land_bake_alpha_smoke@mobile after the change: not run yet.
Next action: run land_bake_alpha_smoke@forward_plus and @mobile.
Blockers / unverified: none
