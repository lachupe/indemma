---
id: "PERF.38"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Bake reshaping"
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

Updated: 2026-12-06
Commit: branch perf/38-far-rings-baked (from perf/37-hollow-rings)
Implemented: LandBake levels 64/192/512 (Land detail's texels) + 2048/8192/32768 (1024 texels, +38 MB); every ring's
material draws from them (`slots_for()`, `draw_from_levels(near, far)`, `set_lit()`, `release()`); far levels bake their
grid at their texel (`chunk_subdivisions()`) and read slope at a ring spacing no finer (`level_spacing()`);
`bake_order()` bakes ring 0's levels first; `changed()` requeues all (156 chunks at Medium). `set_land_lit()` lost its
special case. frame_cost_probe rows live_ring0, baked_ring0, live_far, baked_far.
Validation: tests/land_bake_levels_smoke.gd green; shader_compile_smoke (language) green.
Next action: on a current store: probe A-B (live_far vs baked_far) at play zoom, 500, 1500, Forward+ and Mobile; the
bake's own cost on the tour (LandBake.stats); warm-up record shows no land pipeline compiled in play; captures of a
mountain, a forest edge and a road at play zoom towards the horizon, 500 and 1500, before and after, for the user's look.
Blockers / unverified: everything on a GPU (feat/split's store record names a world pack gone from the store); the far
look (the user's eye); a smoke that every ring's material holds valid levels once warmed() needs a RenderingDevice.
