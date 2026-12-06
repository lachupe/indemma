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

## Handoff / resume

Updated: 2026-11-27
Commit: ticket only
Implemented: nothing
Validation: none
Next action: compare against FEAT.198 with a Fable adviser if the choice is not clear from the numbers
Blockers / unverified: gain unmeasured
