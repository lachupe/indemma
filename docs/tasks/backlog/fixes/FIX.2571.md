---
id: "FIX.2571"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "One dither function and one brightness weighting; no comment lines in runtime shader files"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_compile_smoke on three renderers"
deep_check: "Difference picture of a cut-away, a thinned house and a reflection"
track: "Shaders"
---

# FIX.2571 — Shader housekeeping: one dither function, one brightness weighting, comments out, texture count of the lit land on a 16-unit card
## Goal and scope

Request: the user, 2027-01-02, after a read-only review of all shaders ("Review shaders code for efficiency compatibility performance and well bullshit. Do they make sense??"): "Files 7 tickets, research deeper on all of them. I am very interested in 1, 2, 4 (?? move not finished to bake?)". This is finding 7 of that review. Reviewed at 3ea7e1d927; nothing was run in Godot.
Outcome: four small leftovers gone or written down.
Depends on: none.
Constraints: AGENTS "No comments in the code ... delete the ones in code you change"; ADR 0293 (at most 16 textures a shader); 12-21 review P5 (the dither table) was "left out on the adviser's word" for "no known failure", so item 1 is tidiness only.

Fact and owner: none.

## Acceptance

- One dither function, included where needed; pictures of a cut-away, a thinned house and water reflections unchanged.
- One brightness weighting in the shaders, or a written reason for two.
- No comment lines in `.gdshader` and `.gdshaderinc` files, their content kept in `docs/` where it says why.
- A line in `docs/current/performance.md` with the land's texture count per variant and which renderers draw the lit variant.

## Validation

`shader_compile_smoke` on three renderers; a difference picture for items 1 and 2. Comments only: no test.

## Decisions and evidence

1. The same dither (`fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))))`) is written three times: `sight_cone.gdshaderinc` `sight_dither` (floors the pixel), `water_ssr.gdshaderinc` `ssr_jitter`, `land_shell.gdshaderinc:201` (neither floors).
2. Two weightings for brightness: (0.2126, 0.7152, 0.0722) in `palette.gdshaderinc` and as `COVER_LUMA` in `land_body.gdshaderinc`; (0.299, 0.587, 0.114) in `terrain_floor.gdshaderinc:263` and `palette_opaque.gdshaderinc` (`soil_grain`, `way_road`). The colours are sRGB in both; the first is the one for sRGB primaries.
3. 704 comment lines in 169 shader files. Most: `road_stones.gdshaderinc` 87, `bake/land_painter/road_surface.gdshaderinc` 70, `palette.gdshaderinc` 64, `sky_dome.gdshaderinc` 59, `water.gdshaderinc` 57. The bake's files are bake inputs (manifest hashes): their comments go only with a bake (FIX.2569). Several hold real reasons (`slope_light.gdshaderinc` records the user's choice of 40 degrees on 2026-10-01): move, do not drop.
4. The land declares 15 textures (14 on OpenGL, where the slope array is left out); PERF.216's commit counted "14 / 14 / 13 inputs". `world_terrain.gd:194` marks the lit variant `"device": true`; confirm that means it is never drawn on OpenGL, where the engine's own textures for a lit shader would have to fit in the same 16.

## Handoff / resume

Updated: 2027-01-02
Commit: none; research only, read at 3ea7e1d927
Implemented: nothing yet
Validation: none yet
Next action: items 1 and 2 in one small branch; item 3 for runtime files only
Blockers / unverified: item 4 is a check, not yet done
