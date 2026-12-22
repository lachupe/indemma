---
id: "FIX.317"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.317"
owner: "unassigned"
closed: "2026-11-30"
---

# FIX.317 — Compatibility renderer: the land shader fails to compile (textureGather is not supported in GL Compatibility, world_terrain.gdshader:646)
## Goal and scope

The room to photograph: room 110 Trail in the Wilderness (the Lhun Valley, open field land with a trail, trees and a
hill); judge the land there, drawn with `--rendering-method gl_compatibility` beside Forward+ and Mobile.

The laptop's L1 run (ThinkPad, Intel ARL iGPU, Mesa 26.0.8; storage/laptop-channel/results/L1/compat-1, report in
mume3d-knowledge/proposals/review-2026-10-28/performance/laptop-2026-10-29.md): one start with the Compatibility
renderer. The land shader fails, because textureGather is not supported (world_terrain.gdshader:646, compiled via
map_lighting.gd:1040 warm_materials).

Compatibility is the web renderer and the fallback for weak GPUs (AGENTS.md: Forward+, Mobile, Compatibility). The
land must draw there.

## Acceptance

- world_terrain.gdshader compiles in Compatibility, with a textureGather-free path. Forward+ and Mobile keep theirs if
  it is faster.
- The shader warm-up smoke (or a new check) compiles the land shader on all three renderers.

## Validation

tools/quick_gate.sh with the shader warm-up smoke on the three methods. One laptop Compatibility start, through the
laptop channel, after the fix.

## Decisions and evidence

Also for FEAT.154 S-c (about 27 MB of mountain and ground packs loaded for nothing on web/GL).

## Handoff / resume

Updated: 2026-10-29 CET (branch fix/fix317-compat-land, not landed)

- Done: corner_heights() (world_terrain.gdshader) fetches its four texels with texelFetch under
  `CURRENT_RENDERER == RENDERER_COMPATIBILITY`; Forward+ and Mobile keep textureGather. No other high-end-only built-in
  in the shader or its includes. FEAT.154 S-c with it: WorldTerrain.surface_maps() returns nothing on Compatibility
  (mountain 0, ground 0 maps there; 4 and 2 on Forward+), the ~26 MB of packs no longer load.
- The check: shader_compile_smoke also draws LandBake's LAND_BAKE and LAND_SAMPLED variants; tiers.txt has
  shader_compile_smoke@mobile beside @forward_plus and @gl_compatibility (capture tier). Headless parsing cannot see
  the error in any rendering method (measured): only the drawn xvfb runs do.
- Proven on the desktop (NVIDIA, off screen under xvfb): the smoke ok on all three renderers; with the old shader as
  --extra it fails on Compatibility with "textureGather ... only supported on high-end platforms". A Compatibility
  start, render_probe --mode=igpu through tools/headless_gpu_run.sh --display=xvfb (NVIDIA GL 3.3): shader_errors 0
  (storage/tmp/fix317/compat-1); only FIX.318's opaque_material error remains. quick_gate with shader_compile_smoke
  and shader_warmup_smoke passed.
- Next action: land; then one laptop Compatibility start through the laptop channel (Intel ARL, Mesa GL), as L1
  compat-1, to see the land draw and shader_errors 0 there.

Reconciled 2026-10-31 (arch agent): landed on main in a04a7fa89 (texelFetch path under RENDERER_COMPATIBILITY); status needs-verification until one laptop Compatibility start shows the land and shader_errors 0.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The pictures show room 646, a dark cave pocket with a stone, not the land. 646 is the shader's line number, not a room. Nothing shows a Compatibility-renderer start or shader_errors 0.

Look at: A laptop Compatibility start (Intel ARL, Mesa) as L1 compat-1: the outdoor land is drawn and the log shows shader_errors 0.

Pictures:
- <storage>/tmp/shots-1128a/FIX.317/646-play-north.png
- <storage>/tmp/shots-1128a/FIX.317/646-play-south.png
- <storage>/tmp/shots-1128a/FIX.317/646-overview.png
- <storage>/tmp/shots-1128a/FIX.317/646-close.png

## Verification 2026-11-30: passed (laptop Compatibility start)

Done on the coordinator's word (mume-19, 2026-11-30 00:15). One off-screen start of main f7930e849 on the ThinkPad with
the Compatibility renderer (Godot log: "OpenGL API 4.6 (Core Profile) Mesa 26.0.8 - Compatibility - Using Device: Intel -
Mesa Intel(R) Graphics (ARL)"), through the capture console at noon outdoors (tools/verify_capture.sh with
`--method=gl_compatibility`): **land drawn yes, shader errors 0**. The log has no shader error line; its only ERRORs were
the missing libmume_core.so (since built). The orbit view over the sandy field 108297 shows land, sea, houses, trees and
walls. The second view (the beach 1368) stalled 120 s on rooms_ready during the cold boot's kit loading and was skipped,
which is not a renderer fault.

Evidence: <storage>/tmp/fix317-compat/ on arch (compat-field-orbit-108297.png, views.txt; godot.log on the laptop).

## Validation 2026-11-30: proven off screen on main (desktop, NVIDIA)

Main cd7275f72 (the texelFetch path of corner_heights() under `CURRENT_RENDERER == RENDERER_COMPATIBILITY` unchanged since
a04a7fa89). One off-screen start per renderer through the capture console, room 110 (field land), views play and wide,
off screen under Xvfb (headless_gpu_run.sh --gpu=auto), nothing on any screen:

    CAPTURE_VIEWS=play,wide tools/render_capture_set.sh <storage>/ticket-shots/FIX.317-1129/gl_compatibility gl_compatibility 110
    (Forward+ and Mobile: the same capture script through tools/godot_slot.sh tools/headless_gpu_run.sh --method=forward_plus|mobile
    --gpu=auto --timeout=540|700, into .../fp2 and .../mobile2: the machine was loaded and render_capture_set's 330 s limit cut
    the first Forward+ try)

| renderer | adapter line (run/godot.log) | run/meta.txt | pictures |
|---|---|---|---|
| Compatibility | OpenGL API 3.3.0 NVIDIA 620.70.06 - Compatibility | exit 0, shader_errors 0 | <storage>/ticket-shots/FIX.317-1129/gl_compatibility/110-play.png, 110-wide.png |
| Forward+ | Vulkan 1.4.357 - Forward+ | exit 0, shader_errors 0 | <storage>/ticket-shots/FIX.317-1129/fp2/110-play.png, 110-wide.png |
| Mobile | Vulkan 1.4.357 - Forward Mobile | exit 0, shader_errors 0 | <storage>/ticket-shots/FIX.317-1129/mobile2/110-play.png, 110-wide.png |

The Compatibility log has no SHADER ERROR, no textureGather line and no ERROR at all (the FIX.318 opaque_material error of
10-29 is gone too). The land draws there: ground, trail, hill, trees, water.

What else the Compatibility pictures show is not this ticket and is filed as FIX.717: rocks, bushes and grass tufts on
the land draw as black shapes, cliff faces striped, a few checkered white patches, the land's colour washed out (part of it
is FEAT.154 S-c by design: no mountain or ground surface maps on Compatibility).

The check the acceptance asks for exists: tests/shader_compile_smoke.gd draws every .gdshader under src/ (world_terrain
with it) and LandBake's LAND_BAKE and LAND_SAMPLED variants, failing on any SHADER ERROR; tests/tiers.txt runs it as
shader_compile_smoke@forward_plus, @mobile and @gl_compatibility (capture tier, xvfb, each with --renderer= so a run on
the wrong renderer fails). Run 2026-11-30 (`tests/run_all.sh --out=<storage>/ticket-shots/FIX.317-1129/smokes2 shader_compile_smoke@forward_plus
shader_compile_smoke@mobile shader_compile_smoke@gl_compatibility`): all three exit 0, "Shader compile smoke: ok";
Compatibility: "40 shaders parsed and drawn in gl_compatibility".

The laptop Compatibility start (Intel ARL, Mesa) the record asked for is the section above (land drawn, shader errors 0).
