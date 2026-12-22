---
id: "FIX.1060"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "58d7667f66b3 2026-12-10"
proven: "58d7667f66b3 2026-12-10 land_bake_alpha_smoke"
closed: "2026-12-10"
---

# FIX.1060 — Mobile: the land's near bake passes land up to 4 off a byte and alpha 2-bit (A2B10G10R10 3D buffer)
## Goal and scope

On the Mobile renderer LandBake draws its passes into Godot's Mobile 3D colour buffer, A2B10G10R10_UNORM with a
luminance multiplier of 2 (Godot `render_forward_mobile.cpp` `_render_buffers_get_preferred_color_format()`,
`render_scene_buffers_rd.cpp` `get_base_data_format()` / `get_luminance_multiplier()`), then blitted into the RGBA8
target. The bytes the producer writes do not land: measured with `tests/land_bake_alpha_smoke.gd@mobile` (random RGBA
bytes written through `to_output()` with the bake's own viewport and blend), worst byte off (4, 4, 4, 47) in
(r, g, b, a). The near passes' packed bytes (`land_near_bytes()`: ground and road layer ids, weights) go the same path
on today's main, so on Mobile the near detail can read wrong layer ids. Owned paths: `src/runtime/world/land_bake.gd`
(`available()`), `src/shared/world/shaders/world_terrain_body.gdshaderinc`.

Fact and owner: none (renderer capability); LandBake.available() decides where LandBake runs.

## Acceptance

- On Mobile the near passes' packed bytes (land_near_bytes) land exact, or the near detail stops reading them there.

## Validation

`tests/run_all.sh land_bake_alpha_smoke@mobile` prints the worst byte (a measuring run; the exact-bytes check holds on
Forward+ only).

## Decisions and evidence

- 2026-12-10, the user, on Mobile: "Let me first see, ship as it is, or show me screenshots right now"; the existing
  Mobile pictures (Land detail off against medium) show no visible harm, so Mobile keeps LandBake (main, PERF.62
  piece A). The marsh and country shares, which the near levels carry in alpha, are read on Mobile from world_classes
  and world_country as before (one define in the placer chosen by CURRENT_RENDERER); the packed bytes stay as they are.
- 2026-12-10, the user, after the Mobile pictures (Land detail off against medium): "Looks good to me, i do not
  recognise the difference". The Mobile rule stands as final; P3, no visible effect.
- Godot's source: no setting renders Mobile's 3D pass straight into RGBA8; `use_hdr_2d` makes it RGBA16F, which holds
  linear values, not the sRGB-encoded bytes the near arrays and the placer read.
- Measured on the test machine 2026-12-10, feat/land-far-game @ 54c1ad001d (land_bake_alpha_smoke@mobile, tests
  folder indemma-tests-3331246 in storage): worst byte off (4, 4, 4, 47) in (r, g, b, a); Forward+ exact.

- 2026-12-10, measured on the test machine (fix/1060-mobile-near-bytes, land_bake_alpha_smoke@mobile): every byte the near
  codec writes (128 to 255 in r, g and b, alpha 1) lands exact on Mobile, worst off (0, 0, 0, 0); the (4, 4, 4, 47) is
  the dark bytes below 128 and alpha, which the near passes never write (LAND_NEAR_FLOOR keeps every byte at 128 or
  above; sRGB steps of the 10-bit linear buffer are coarse only near black). Mobile's near detail reads the right layer
  ids; nothing changes in the game. The smoke now checks the near codec's range exact on every renderer, so a codec
  change that writes below the floor turns it red.

## Handoff / resume

Updated: 2026-12-10 CET
Commit: fix/1060-mobile-near-bytes
Implemented: the guard (tests/land_bake_alpha_smoke.gd: the near codec's bytes exact on Forward+ and Mobile); no game change.
Validation: tests/run_all.sh land_bake_alpha_smoke@mobile land_bake_alpha_smoke@forward_plus: 2 of 2 passed, near bytes
worst off (0, 0, 0, 0) on both.
Next action: none
Blockers / unverified: none
