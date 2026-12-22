---
id: "PERF.38"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# PERF.38 — A light land-shader variant for the live outer rings: one-tap de-tiling, normals per pixel from the heights, no bump (Terrain3D's lightweight shader)
Area: runtime: src/runtime/world/shaders/world_terrain.gdshader, ground_surface.gdshaderinc, world_terrain.gd (`build_rings()`)
Depends on: PERF.1 (the load test tour); decide together with FEAT.198
Owner: unassigned

## Goal and scope

Ring 0 draws from LandBake's textures; rings 1-7 run the full live land shader (hex tiling at 3 taps a layer, two
scales, bump, ~80 noise taps), which is why zooming out nearly triples the land's share (FEAT.198). Terrain3D ships a
`lightweight` shader and builds its shader from feature snippets so a switched-off feature is not compiled.

Add a `FAR_RING` variant (a `#define`, like LAND_SAMPLED) for the outer rings:

- one-tap de-tiling per texture cell, Terrain3D's rotate-and-shift (`src/shaders/main.glsl:287, 322-337`, MIT: keep
  its notice in the include), instead of 3-tap hex tiling;
- normals per pixel from `world_height` (4 texels, as Terrain3D's `main.glsl:535-545`) instead of the per-vertex
  varying at ring spacing: sharper far light, no extra memory;
- no bump, no detail noise; class wander, cover, paint, snow and the no-grid-lines rule unchanged.

Which rings take it (1-7 or 2-7) is chosen by the pictures. FEAT.198 (bake the outer rings) is the other way to the
same end: this ticket records the numbers of both and the choice.

## Acceptance

- Zoomed-out GPU ms down on the tour; play-zoom pictures unchanged; no seam in look between ring 0 and the first
  light ring.
- The variant compiles on Forward+, Mobile and Compatibility, and is warmed like the LAND_BAKE variants.

## Validation

PERF.1 tour before and after (ThinkPad, arch), zoomed out at 1500 and at play zoom; off-screen captures of a mountain,
a forest edge and a road at both zooms; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Bake reshaping, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


[Terrain3D study](../../../reviews/terrain3d-study-2026-11-27.md), item 3.

## Decisions and evidence (2026-12-06)

Decided by Fable (<storage>/bake-model/switch/FABLE-PERF-37-38-15-DESIGN.md, section 2): no `FAR_RING` variant; rings
1-7 draw through the existing `LAND_SAMPLED` from far bake levels (FEAT.198's way, folded in here). Reasons: a
`FAR_RING` variant touches only the pictures (about a third of the fragment at best), is a fourth and fifth compile of the
whole shader, and a second owner of the land's look; the baked way removes all but the live tail, compiles nothing new,
and ring 0 and the outer rings read the same texels.

Probe check before coding (frame_cost_probe, arch RTX 3060 Ti, Mobile, --zoom=500, Land detail off, origin/main
b4b6e9782c; GPU ms saved): 7014: land 14.1 (39 %), rings 1-7 5.3, every ring's pictures off -1.2 (noise); 104303: land
18.0 (81 %), rings 1-7 9.3, pictures off 2.5 (14 % of the land's share). Under Fable's 70 % line: the choice stands.
Mobile 1500 and Forward+ 500/1500 still to run (<storage>/perf/perf38-check/run.sh).

Also on this branch (PERF.18's design review 1.6, item 2): the land shader's five variants as files
(`world_terrain{,_lit,_bake,_sampled,_sampled_lit}.gdshader`, a define and `world_terrain_body.gdshaderinc`) with saved
materials (`src/runtime/world/land_materials/`), so the export's shader baker covers them. Item 3 (warm_step() through
the shared CompileWait) waits on PERF.18's CompileWait API.

## Handoff / resume

State 2026-12-09: landed (9d0410985, in c8bc04b50): rings 1-7 read three far levels. Measured on the edit machine (Mobile, 7014): live_far 47.90 ms, baked_far 45.13 ms. Unverified: the far look at 500 and 1500 (the user's eye), Forward+ and the test machine's GPU.

Updated: 2026-12-08
Commit: branch perf/38-far-rings-merged (perf/38-far-rings-main with origin/main b7ac87b6e merged by hand: FIX.996's planner)
Implemented: the six levels (64/192/512 at Land detail's texels, 2048/8192/32768 at 1024) on FIX.996's bounded bake:
CHUNK 64, tiles of 1, 2 or 4 units picked by LandBakePlan, one pass a frame under the 4 ms target, GPU time from the
RenderingDevice's timestamps; a far level is 16 units a side; `chunk_subdivisions()` is one 64-texel unit's segments
minus one, a far grid still capped at one vertex a texel; `set_up_tile()` sets the far `spacing` a tile; a stop goes
through `drop()` -> `release()`, which puts every ring back on the full shader. ADR 0293's ratchet names the five
variant files (same counts); the two citations in `world_terrain_body.gdshaderinc` are gone (test_project_audit).
Order against the branch as proven: each level's first 64-texel tile is drawn as soon as the planner admits it (finest
first, each after the finer one is measured), then coverage follows `bake_order()` [2,0,1,3,4,5]: the far levels still
fill after all near levels, but in planner tiles (all at 64 texels on the laptop, every pass over the target at a
bigger tile) and one pass a frame, not 256-texel chunks with three passes in one frame.
Validation: land_bake_plan_smoke passes unedited with six levels; land_bake_levels_smoke, land_rings_smoke,
test_shader_inputs, test_project_audit green. Proof (laptop Intel ARL, Mobile, warm fix996-gpu caches, room 7014, Low,
run folder perf38-merged-fc1 in the storage scratch): "LandBake: all baked, 1536 tiles in 4608 passes, 4609 frames and
362.5 s since the queue began"; GPU ms a pass last/mean/worst at 64 texels: L0 1.86/2.67/8.90, L1 3.62/4.02/8.72,
L2 9.03/12.86/30.33, L3 6.15/6.75/17.92, L4 6.47/6.39/15.39, L5 6.45/6.36/14.36; unmeasured 0, no stop, stamp offset 1,
never relearned. Rows: live_far gpu 47.90 ms, baked_far 45.13 ms (the far rings draw from the levels).
Next action: the coordinating session reviews the merge; then the quick gate's record stands for landing.
Blockers / unverified: the far look at 500 and 1500 (the user's eye); Forward+ and the desktop's GPU; the 2-3 ms gain at
play zoom only (the far rings are small there).

## Current work 2026-12-15

The combined ring work merged in `fb33ab0f99`. Check the views at 500 and 1500 and measure Forward+ GPU cost at play zoom with PERF.37.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
