# Terrain3D against our land: what to copy (study, 2026-11-27)

The question (the user, after Terrain3D's screenshots): how does Terrain3D draw its terrain, and can mume3d copy
something from it? Study only; no code changed. Evidence, not policy.

Read: Terrain3D (TokisanGames, MIT, C++ GDExtension) at commit `69699ff0`, version 1.2.0-dev, data format 1.10, Godot
4.6 or newer; its `doc/docs/*.md` and `src/`. Ours: `src/runtime/world/world_terrain.gd`, `world_terrain.gdshader`
and its includes, `land_bake.gd`, `ring0_tiles.gd`, `near_window.gd`, the bake (`bake/`, `tools/world_bake.py`),
[ground and ways](../current/ground-and-ways.md), [performance](../current/performance.md). Terrain3D refs are
paths in its repository; nothing of it was built or run (no demo was tried).

**Answer: copy a few ideas, do not adopt it.** Our land already does most of what makes Terrain3D's pictures good
(height-blended texture arrays, anti-tiling, colour variation, wetness), and does several things a heightfield
plugin cannot (vertical cliff faces on the bake's cut lines, plates, miniatures, the camera cut-away, wandering class
edges). What is worth taking is mostly about cost: ring meshes that do not overlap, a light shader for the far rings,
and per-cell draw distances and shadow LOD for the MultiMesh woods. Three tickets: PERF.37, PERF.38, and an addition
to PERF.4.

## How Terrain3D works

### Mesh: a GPU geoclipmap

- Built once, only moved. Raw RenderingServer instances (`src/terrain_3d_mesher.cpp:104-126`). Defaults:
  `mesh_lods` 7 (1-10), `mesh_size` 48 (8-256), `vertex_spacing` 1.0 (0.25-100), `tessellation_level` 0 (0-6).
- Pieces: LOD 0 is 16 tiles, 4 edge strips and 4 trims; every coarser level is a **hollow ring** of 12 tiles, 4 edges
  and 4 fill strips (`:119-247`). Nothing overlaps, so nothing is discarded.
- Snapping: each level snaps to `2^(lod+1) * spacing`; the edge and fill strips take up the half-step mismatch between
  a level and the next (`:319-405`).
- Vertex shader (`src/shaders/main.glsl:185-255`): heights by `texelFetch` from one `sampler2DArray` (one layer per
  region) after a region-map lookup. Cracks are closed by **geomorphing**: odd vertices slide onto the coarser grid
  and their height is lerped, over the outer part of each level:
  `vertex_lerp = smoothstep(0, 1, (max_xz/scale - size - 4) / (size - 4))`.
- Normals are not stored: the fragment shader derives them per pixel from 4 height texels (`main.glsl:473-476,
  535-545`); the docs count 3-4 MB of VRAM saved per 1024 region. A `lightweight` shader does them per vertex.
- About 440 k triangles at the defaults (80 k level 0, 60 k each coarser level; our arithmetic).

### Regions and the 65.5 km limit

- Region size 64-2048 texels (default 256), all regions equal. A 32 x 32 region map, so at most 1024 regions
  (`terrain_3d_data.h:19`). One texel is one vertex.
- Per region: height `FORMAT_RF` (saved as 16-bit if asked), control `FORMAT_RF` holding uint bits, colour `RGBA8`
  with mips (optionally compressed). 12 bytes a texel: 0.8 MB for 256², 12.6 MB for 1024², 50 MB for 2048², in RAM
  and again in VRAM.
- **The limit**: 32 regions x 2048 texels = 65,536 vertices a side; at spacing 1 m that is 65.5 km.
  **`vertex_spacing` does stretch it**: positions are divided by the spacing before the grid lookup
  (`world_to_vgrid()`, `terrain_3d_data.h:285-288`; guard at `terrain_3d_data.cpp:1011-1028`), so the extent is
  65,536 x spacing (131 km at 2). The cost is coarser vertices, not fewer regions.
- One `.res` file a region, saved compressed when changed. **No streaming**: every region loads at start; streaming
  is planned for 1.2. Adding or removing a region rebuilds the whole array.

### Control map and blending

32-bit texel, read with `floatBitsToUint` (docs `controlmap_format.md`; `main.glsl:29-36`):

| bits | field |
|---|---|
| 27-31 | base texture id (5 bits: 32 textures) |
| 22-26 | overlay texture id |
| 14-21 | blend, 0-255 |
| 10-13 | UV angle, 16 steps |
| 7-9 | UV scale, 8 steps |
| 2 / 1 / 0 | hole / navigation / autoshader |

- Never filtered: 4 texels fetched and weighted by `fract(uv)`, ids merged across them (1 tap far away). Each texel
  holds only a base and an overlay id. Cost: "6-12 lookups, 6-18 with dual scale" (`main.glsl:614-618`).
- **Height blend**: `weight' = (weight + id_weight + height)^sharpness * weight`, sharpness `4 + 60 * blend_sharpness`
  (default 34), then normalised (`:307-308, 350, 395, 629`).
- **De-tiling**: per texture-cell a random rotation and shift, one tap per layer:
  `centre = floor(uv*scale + 0.5); r = (hash(centre)*2-1) * detile[id] * TAU; uv' = rot(uv*scale - centre, r.x) +
  centre + r.y - 0.5`, sampled with `textureGrad` on rotated derivatives, normal turned back (`:287, 322-337`).
- Steep slopes can switch to a vertical projection snapped to 45° steps (`projection.glsl`, off by default).
  Autoshader: slope (and height) picks base/overlay where the control bit says so (`auto_shader.glsl`).
- Dual scale (a 0.3x copy faded in at 100-170 m) and macro variation (two noise reads) are optional.
- **Colour and wetness paint**: `ALBEDO *= color_map.rgb`; the colour map's alpha is wetness:
  `wet = 1 - 2a; roughness = clamp(rough - wet, 0, 1); specular += wet`.
- The shader is assembled from `//INSERT:` snippets by the enabled features (`terrain_3d_material.cpp:20-60`), so
  switched-off features cost nothing and are not compiled.

### Holes

Control bit 2. The vertex shader sets a hole vertex's x to NaN and the GPU drops the triangles touching it
(`main.glsl:219-229`); no fragment discard, so a hole is as coarse as the level's spacing. Height queries return NaN;
collision shapes are built from the same NaN heights.

### Instancer (foliage)

- One MultiMesh instance per (region, mesh, LOD, **32 m cell**), so each cell culls on its own
  (`terrain_3d_instancer.h:25`). Transforms and colours stored per cell in the region file.
- Up to 10 LODs per mesh (named `*LOD?` meshes or Godot's auto-LOD); range defaults `(i+1)*32 m`, applied as
  `visibility_range` per cell instance with an optional fade (`terrain_3d_instancer.cpp:304-325`).
- **Shadow LOD**: `last_shadow_lod` and `shadow_impostor`: for example LOD 0 draws without shadows while a LOD 2 copy
  casts the shadow alone.
- Re-snaps instance heights after a height edit (`update_transforms(AABB)`).

### Collision

`HeightMapShape3D`s on the PhysicsServer, no nodes in game. Default "dynamic": an 8 x 8 grid of 16-unit shapes within
64 m of the camera, rebuilt when the snapped cell changes (`terrain_3d_collision.cpp:246-340`). "Full" is one shape per
region (4.2 MB for 1024²). The docs advise `get_height()` over physics rays where possible.

### Numbers and platforms

No benchmarks in the repository; the docs give levers (fewer LODs, smaller mesh, compressed textures, the lightweight
shader, fewer regions) and one anecdote (200+ fps on a Steam Deck, old version). Forward+, Mobile and Compatibility
all supported (fma/dFdx fallbacks at `main.glsl:38-42`).

### Licence

`LICENSE.txt`: MIT, "Copyright (c) 2023-2026 Cory Petkovsek, Roope Palmroos, and Contributors". No other licence
found in `src/`; the clipmap credits Mike J. Savage's MIT write-up. Copying shader math or C++ needs the MIT notice
kept with the copied part. Demo assets were not checked.

## Side by side

| | Terrain3D | mume3d |
|---|---|---|
| Mesh | clipmap, 7 hollow levels, GPU heights, geomorph | clipmap, 8 **full** square rings (`LEVELS`), each coarser ring discards the finer one's square (`inner`, `world_terrain.gdshader:1380`); ring 0 = 13 x 13 world-fixed 32 u tiles cut 4x4 on cliff lines (`ring0_tiles.gd`) |
| Ring seams | geomorph (odd vertices slide, height lerped) + strips | outer band eases height onto the coarser ring's triangles, skirts (2 u ring 0, up to 24 u) |
| Heights | 1 texel = 1 vertex, regions, all loaded | whole-map `world_height` (8 u/texel, RH) + `world_near` 768² window of the 2 u fine grid (`near_window.gd`), recentred; heights lifted relative to the character's floor |
| Cliffs | heightfield only (optional slope projection) | vertical faces: ring 0 vertices snap to the bake's cut lines (`cuts.bin`, `ring0_snap()`) |
| Texture choice | painted ids, 5 bits, per vertex | read from the map: `classes.bin` (forest/marsh/water/road weights) through a noise wander, `cover.bin` ground kinds from room words, `paint*.bin` roads/wear/wetness |
| Blend | height blend, sharpness | height blend between grounds (28-layer arrays) |
| De-tiling | 1-tap rotate+shift per cell | hex tiling, 3 taps a layer, two scales (3.2 u, 13.7 u), biplanar rock |
| Normals | per pixel from heights | per vertex from 4 taps at ring spacing (varying); ring 0 baked into `land_bake` textures |
| Lighting | lit spatial shader | `unshaded`, own lighting; ring 0 colour baked (LAND_BAKE/LAND_SAMPLED, 3 levels 64/192/512 u) |
| Holes | NaN vertex | fragment discard on the room mask (plates, footprints), cut-away round the character |
| Foliage | MultiMesh per 32 m cell, LOD ranges, shadow LOD | MultiMesh per kind per chunk (`map_filler.gd`, `cover_clutter.gd`, `terrain_dressing.gd`); no visibility range on most (PERF.4 census) |
| Collision | HeightMapShape3D round the camera | none; `GroundHeight.at()` / `LandHeight` CPU copy of the drawn triangles |
| World | up to 65,536 x spacing | 21,152 x 9,952 u box; fine grid 10,576 x 4,976 points |
| Editing | sculpt/paint tools in the editor | the bake from readings; overlays; the user sends edits to Claude |

## What to copy, ranked by gain per effort

1. **Draw distances and shadow LOD per cell for the woods and clutter** (small to medium; addition to PERF.4).
   Terrain3D's instancer is exactly the pattern PERF.4 needs: one MultiMesh per kind per fixed cell, a
   `visibility_range_end` (with fade) per cell instance, LOD meshes by range, and a cheap shadow-only copy
   (`shadow_impostor`) instead of full-detail shadows. Targets: `src/runtime/world/map_filler.gd`,
   `src/runtime/world/cover_clutter.gd`, `src/runtime/rooms/terrain_dressing.gd`, `wood_crowns.gd`. The census
   (36.7 M forest triangles in view, 2026-11-20) makes this the largest likely gain. No code to copy; Godot's own
   `visibility_range_*` and `GeometryInstance3D` LOD do it. Overlaps the HLOD and engine-features studies running
   now: whoever takes PERF.4 reads their notes first.
2. **Hollow rings** (medium; PERF.37). Today every coarser ring is a full square and discards the pixels over the
   finer ring, so the middle of the screen is rasterised by up to 8 rings; and the inner-square discard keeps a
   discard in every coarse ring's fragment. Terrain3D's rings are hollow with edge/fill strips for the half-step
   offset. Target: `ring_arrays()` / `follow_point()` in `world_terrain.gd`. Payoff to be measured: small at play
   zoom (rings 1-7 cost ~3 ms), larger zoomed out (FEAT.198's study). The other discards (room mask, cut-away, box
   edge) stay. Could reuse Terrain3D's mesher layout (MIT, C++) as a reference, but the GDScript is short enough to
   write.
3. **A light shader for the live outer rings** (medium; PERF.38). Terrain3D ships a `lightweight` variant and
   assembles its shader from feature snippets. For rings 1-7 (or rings 2-7) we could compile a `FAR_RING` variant:
   one-tap per-cell rotate/shift de-tiling (Terrain3D's formula above) instead of 3-tap hex tiling, normals per pixel
   from `world_height` instead of the per-vertex varying (sharper far lighting, no extra memory), no bump or detail
   noise. An interim or alternative to FEAT.198 (bake the outer rings): the ticket chooses between them on numbers.
   Target: `world_terrain.gdshader`, `ground_surface.gdshaderinc`, the ring materials in `build_rings()`. Copying the
   de-tiling lines keeps an MIT note in the include.
4. **Geomorphing** (small; no ticket). Our band ease already slides heights onto the coarser triangles. Terrain3D also
   slides the odd vertices' xz; we would only try it if a pop at a ring edge is ever reported (none is).
5. **Shader assembly by feature** (idea only, for FIX.572, the 10-minute compile on Intel). We already use `#ifdef`
   variants (LAND_BAKE, LAND_SAMPLED, GROUND_SURFACE, MOUNTAIN_SURFACE); Terrain3D's lesson is that each graphics
   setting should drop its code from the compiled shader, not branch on a uniform. Worth a look inside FIX.572.

Not worth copying:

- **The control-map format.** Our ground choice is data from the map (class weights, cover kinds, paint), blended
  as weights through a noise wander so edges never follow texels (the no-grid-lines rule, decisions "Readability":
  natural transitions wander). Two painted ids per vertex texel would bring the lattice back and replace three
  baked inputs with a painting workflow we do not use.
- **Holes by NaN vertex.** Our plates and footprints need exact rectangles and wandering lines finer than the
  lattice; NaN removes whole triangles.
- **Collision.** We have none and need none: the walker reads the drawn triangles on the CPU.
- **Wetness/colour paint.** We already have wetness and wear in `LandPaint` and weather uniforms.
- **De-tiling quality.** Our hex tiling looks better than per-cell rotation; it only costs more taps (item 3 uses
  the cheap one where it is too far to see the difference).

## Moving onto Terrain3D outright

What we would lose:

- **Vertical cliffs on the bake's cut lines**, the room plates and footprints the land gives way to, the cut-away
  round the character, the lift of heights relative to the character's floor: none fit a heightfield with
  vertex-coarse NaN holes.
- **Map-driven ground**: classes, cover and paint come from MMapper's rooms and the readings; Terrain3D expects
  painted ids. We would need a converter from our bake into its control map on every bake, losing the wandering
  class edges (texel-aligned ids) or forking its shader.
- **Local spaces and miniatures**: Terrain3D is one terrain in one frame; ours hides the land in local spaces and
  scales miniatures and patches in their own frames. Instances and miniatures would still need our own drawing.
- **The baked ring 0** (LAND_BAKE: ~64 ms to ~17 ms on the ThinkPad) and our unshaded own-lighting look, and the
  shared surface functions with room floors (`edge_wander.gdshaderinc`, weather).
- **Water reaches** fit only if they keep being our own nodes; Terrain3D's ocean mesh is a flat plane.
- **Memory**: no streaming. Our 2 u fine grid as regions at spacing 2 is about 55 regions of 1024², ~690 MB in RAM
  and as much in VRAM at its 12 bytes a texel (our arithmetic), against ~8 MB of height textures today.
- **Rules**: a C++ GDExtension is allowed only for optimisation (AGENTS.md), and it would tie us to its release cycle
  for Godot 4.7.

What we would gain: an in-editor sculpt and paint tool (low value: the user sends map edits to Claude, editor UX ranks
low), physics collision (not needed), and a maintained clipmap (ours works and is tuned). The extent limit is not a
blocker either way (131 km at spacing 2 > our 21 km box).

**Recommendation: copy ideas, do not adopt.** Take items 1-3 above as tickets, in that order.

## Tickets

- PERF.4 (existing, draw distances): Terrain3D's per-cell instancer pattern added as the suggested approach.
- PERF.37: land rings as hollow squares.
- PERF.38: a light land-shader variant for the live outer rings (decide against FEAT.198 on numbers).
- FEAT.382: foliage and ground light (round crowns, light through leaves and grass, ground roughness and a wet sheen),
  from Terrain3D's lighting and foliage-material advice (added 2026-11-27 after the user's questions on its realism).
- FEAT.382 part C (first filed as FEAT.383, now superseded): natural land light as a Graphics choice (the land lit by Godot: shadows, sky ambient, bounce light), the
  user's "Lets turn it on!" after this study; it is what FEAT.373's bounce light needs to reach the land.
