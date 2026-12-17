# Natural separators: drawing, materials and performance (advice, 2026-10-23)

Adviser's note for FEAT.91 (docs/tasks/natural-separators/). Read-only: the study docs, the code at 840f0964d, the
perf/land-shader diff, 4 captures (sep-cap-forest, sep-cap-secret, facts-boulders, banks-barren-flats-18533). Track A
(feat91/growth-barriers) is not pushed yet, so section 2.1 advises on its mechanics only. Cost words: "draws" =
render instances/draw calls, "build" = main-thread time inside room.sides / room.dressing.

## 0. Three facts that shape all the advice

1. **Every closed side is drawn twice and piece by piece.** `build_natural_run` (src/runtime/rooms/room_borders.gd:478-580) and
   `build_built_run` (:582-665) make one `MeshInstance3D` per piece and `add_child` it, each after `off_the_lines`,
   `in_kept_clear`, `on_a_face` and `Placement.place` calls. Both rooms of a shared side draw their own copy (seeded
   alike by `MapRoomView.edge_key`, map_room_view.gd:999). Correction to FACTS.md section 4: materials are already
   shared - `shaded_material` (map_room_view.gd:1030-1050) caches in a static `_shaded` keyed by mesh x room tint x
   shade x tone - but rocks get a per-side `bank_tone` (room_borders.gd:860), so there are many keys and no batching.
   Godot's RD renderers do not auto-instance separate MeshInstance3Ds: one piece = one draw + one cull entry + one
   shadow-pass draw (cast_shadow is on by default).
2. **The patterns that work are already in the repo.** MultiMesh with per-instance colour: `TerrainDressing.batch`
   (src/runtime/rooms/terrain_dressing.gd:156-176) and the rock groups (:355-381, `use_colors`, `toned_mesh` :1131 for
   multi-surface meshes); `palette.gdshaderinc:36` reads `COLOR` into `instance_tint`, so shade and tone can be
   per-instance at no material cost. Chunked lazy world layers with a per-frame budget: `MapFiller`
   (src/runtime/world/map_filler.gd:1-20, CHUNK 8 :48, CHUNKS_PER_FRAME 1 :50, visibility_range_end :452). One merged mesh of
   many generated sticks: `GrowthDoorway.hang_branch_leaves` (src/runtime/rooms/growth_doorway.gd:159, `RoomDoors.append_mesh`).
   Cheap mist sheets along sides: `MazeMist` (src/runtime/world/maze_mist.gd, one mesh per window, discovery-aware).
3. **After perf/land-shader lands, the land shader splits in two.** Ring 0 non-face pixels come from the bake
   (`LandBake.bake`, land_bake.gd:41, the same shader compiled with LAND_BAKE): anything added to the slope/ground
   colour path is paid once per bake, not per frame. Cut faces stay live (`ms_facing`, the `live_face` branch in the
   LAND_SAMPLED path): anything face-specific (sandstone, strata, undercut shading) is a live per-pixel cost on faces
   only. Rings 1+ stay fully live. So: new looks go into `mountain_point()` / the face branch, gated by `live_face`,
   reading data we already fetch.

## 1. Cross-cutting mechanisms (build once, every case uses them)

**M1 Side barrier batch.** Replace the per-piece node in both run builders with a "plan then commit" split:
`plan_run(view, side, ...) -> BarrierPlan` (pure data: mesh keys, Transform3D, Color per piece; all the placement
rules unchanged) and `commit_plan(holder, plan)`: one merged `ArrayMesh` per side for small static pieces (rocks, hedge,
fence, wall, deadwood; vertex colour = shade x tone; built with `SurfaceTool.append_from` from cached kit meshes) and one
`MultiMeshInstance3D` per mesh kind per side for trees and reeds (shadow twin already handles MultiMesh,
nature_kit.gd:894). Keep the metas `border`, `border_accent`, `border_side`, `opaque_material` on the batch node
(`mark_border` :669) and store `placements` as terrain_dressing does (:173), so the window fade and the smokes still
work. Per side: ~12-23 draws -> 1-3. File: room_borders.gd (new `BarrierPlan`, maybe src/runtime/rooms/barrier_batch.gd).

**M2 Plan off the main thread.** The plan is pure maths over the ground callable. Run `plan_run` for all four sides on
`WorkerThreadPool` (LayoutPipeline already does this, src/shared/map/layout_pipeline.gd:184) and commit on the main thread.
Precondition to check: `Placement.view_ground` / `GroundHeight.in_room` must read only Images/Packed arrays, no Node;
`in_kept_clear` reads `view.kept_clear` (data). Build ArrayMesh arrays on the worker, create the ArrayMesh on main
(cheap) to stay clear of RenderingServer thread questions. Gain: the placement share of room.sides leaves the frame.

**M3 Barrier layer per edge, chunked (the bigger idea).** Move natural closed sides out of the room build into a
world layer like MapFiller: input = a per-edge barrier list (edge key, look, seed, line, free-behind flag) made once at
load from the facts the room build already computes (closed_kind map_presentation.gd:933, accent_of :258, words), built
lazily per 8x8-cell chunk, nearest first, N chunks a frame, `visibility_range_end` at the reach. Wins: each edge drawn
ONCE (not once per room), no room.sides cost at all, the barrier can reach 8 units into unowned land behind (a third of
closed sides, FACTS section 1), and it exists even when the neighbour room is not built. Risks: discovery mode (hide
edges of unentered rooms - MazeMist already does `DiscoveryPolicy.mapped()`), the window fade (per-chunk material
swap), and the old per-room smokes. Do M1 first; M3 is the target for the growth/rock masses.

**M4 Kit preload and mesh cache.** `NatureKit.mesh` (nature_kit.gd:1141-1166) loads and post-processes
(`merged_mesh`, `as_rock`) on first use, inside the room build: kit.load + kit.mesh = 3.7 s+ of the walk. Preload every
barrier pool (ACCENTS :190, THORN_PIECES, tree pools) with `ResourceLoader.load_threaded_request` at map load, and do the
post-processing on a worker into the `_cache`. Add any new barrier material to `ShaderWarmup` (src/runtime/render/shader_warmup.gd)
so no pipeline compiles on the first barrier seen.

**M5 Rock look as data.** Upgrade `world_country` (R8, one texel per cell, WorldTerrain.country_image,
world_terrain.gd:998; read at world_terrain.gdshader:997 and in the sampled path) to RGBA8: R country (as now), G face
kind (0 grey rock, 1 sandstone-earth), B rock palette row (region/word), A strata strength. The shader already fetches
this texel on mountain pixels: zero new texture reads, only ALU. Add a tiny `strata_ramp` texture (256 x 16, linear, one
row per palette: grey granite, ochre sandstone, red sandstone, dark slate, pale limestone ...) read by
`(h + warp) / band` - authored horizontal strata, one cheap read, only on face/rock pixels. Use in `face_rock()`
(:729) and `mountain_rock()` (:213) / `mountain_point()`. Follows SHADER-DESIGN.md "grounds as data". Shader variants by
`#define` (PERF-CONTEXT rules), not new bool uniforms.

**M6 Measurement hooks.** (a) FrameBudget sub-labels `room.sides.borders`, `room.sides.plan`, `kit.load` inside
room_borders.gd so long_frames_probe can attribute; (b) a `borders` class in frame_cost_probe `classify`
(tools/frame_cost_probe.gd:160; today border pieces fall into `room_built`): `geo.has_meta("border")`, and an
`only=borders_off` row; (c) A/B pairs on the laptop with `--alt-repeat`, captures and iteration on the desktop.

## 2. Per case

### 2.1 Growth barriers: forest, bushes, thorns, roots/vines, deadwood, hedges (Track A mechanics)
- **Mechanism.** A barrier is a band 3-6 deep along `RoomBands.band_line` (room_bands.gd:560, the wandering line), in
  three layers: low scrub/thorn (0.8-1.6), leaning stems and crossing trunks (2-4), a few full trees behind (5+), dark
  ground under it. The "XXX" is a transform rule, not new art: per stem a lean of 10-35 degrees about an axis close to
  the side's tangent (+-20 degrees off it), sign alternating with 70% chance, pairs placed so their stems cross at 0.4-0.7
  of height (foot spacing ~ 2 x h x tan(lean) x 0.5), pivot at the foot, foot sunk by r x sin(lean). Fallen trunks lie
  diagonal (30-60 degrees to the line) bridging gaps; root plates on their ends. Crowned trees lean only 5-15 degrees
  (a 30-degree crowned tree looks broken); the strong leans use bare trunks, deadwood, saplings, `log_large`,
  `forest_log_fallen_mossy`, and generated sticks like the branch screen. Thorns/vines: generated tapered cylinders
  (ShapeLibrary.make_cylinder, as growth_doorway.gd:166-182) arched between neighbouring stems, merged.
- **Assets.** Kenney nature kit trees/logs/plant_bush* (CC0), quaternius stylized-nature-megakit (CC0), meshy
  enchanted-forest and evolution-of-a-tree (CC0 per provenance). For thorns/roots: generated geometry first (no licence,
  no download), Meshy only if the generated look fails.
- **Code.** Track A owns room_borders.gd's trees/hedge path and side_kind_bands.gd:37 thorns; ensure it calls the
  M1 plan/commit rather than adding nodes, and that leans are in `Transform3D` (MultiMesh carries them).
- **Cost.** Today trees ~8 a side + shadow twins; a layered band is ~25-40 pieces a side: as nodes that triples
  room.sides; as M1 batches it is 3-5 draws a side (merged scrub+sticks, MultiMesh per tree kind). Generated sticks:
  ~60 tris each, 30 per side = 2k tris merged - trivial. Shadows: only the tree MultiMeshes cast (TREE_SHADOW_NEAR 48,
  nature_kit.gd:870); merged scrub `cast_shadow OFF` beyond near.
- **Validation.** Rule tests (not map state): "no two adjacent stems both under 5 degrees", "no gap over 0.8 except the
  exit", "band height >= 2.4". Captures at the rooms in STUDY.md section 3. Probe: room.sides before/after (Track A
  must report it, PERF-CONTEXT).
- **Risk** medium (leans meet slopes; keep `Placement.MAX_PITCH`). **Effort** M (on top of Track A). **Deps** M1, M4.
- **Secret screen "less square".** In `hang_branch_leaves` the sticks fill a box: height `high*(k+r)/8` evenly,
  depth +-0.35, reach fixed. Make the envelope a dome: per stick top = `high * (0.7 + 0.3 * (1 - (x/reach)^2))` plus
  noise, depth +-0.6 wandering, 2-3 sticks overshooting the jambs by 0.3-0.8 and 1-2 above the top line, sprigs on the
  top line, and the heap's outer ends tucked into the neighbouring barrier. Effort S, no cost change.

### 2.2 Fences and walls in the countryside
- **Mechanism.** `build_built_run` already lays pieces end to end: merge each run into one mesh per side (M1). Wall:
  `mossy_wall_fragment_*` (meshy-mossy-stone, CC0) at 1.2-1.4 high with a capstone row and a drift along the wandering
  line (a built wall may be straight-ish; a field wall follows the land); fence: two rails at 1.3. Gaps only at exits.
- **Cost.** ~6-10 pieces -> 1 draw per side. **Validation** borders_smoke reads metas off the batch. **Effort** S.

### 2.3 Big bulky rock masses between rooms
Three drawing options, used by situation:
- **(a) Land first, for free sides (nothing across, 38% of mountain and 30% of hill sides).** Put a rock mass in the
  bake: the `ROCK_MASS` / `ROCK_EDGE` machinery (bake/mountain.py:66-69) as a stand area seeded on free closed
  sides, or a taller ridge class in surface_borders.py BORDER_KIND (:28). The land then is the rock (the user's rule,
  "the land itself is the cliff"), drawn with the land's rock look, zero props, baked colour near the camera. Cost: one
  gated bake release; no runtime cost.
- **(b) Procedural rock masses for sides with a room across.** Generate a rock as a displaced, flat-faceted icosphere or
  a convex hull of jittered points cut by 2-3 planes (strata-like flat tops), 4-8 m, built from a seed; generate 12-24
  variants per palette once (on a worker, cached in a static dict or saved as .res under storage) and instance them
  rotated and uniformly scaled (never the non-uniform `crag()` stretch). Draw them with a **rock prop shader** that
  samples the same `rock_albedo_height` picture biplanar in world space and the same M5 palette/strata as the land, so a
  boulder and a cut face read as one rock (today's Kenney flat colour is the "pasted on" look, ROCKS.md section 2.5).
  2-4 texture reads per pixel, but rocks are a small screen share. Mass layout: 1-3 big pieces overlapping 20-40%
  per 16 units, half buried, smaller ones wedged at the foot (scree apron, Pebble_* from megakit-rocks), the mass
  centred 0.5-2 units inside each room's edge so the two rooms share it.
- **(c) Rock-wall strip along the wandering line** for cliff/crag words on level land (the 351 uncut word cliffs):
  extract the faceted-column code of `RoomCliffs.build_cliff` (room_cliffs.gd:454, SurfaceTool at :765) into a pure
  function `RockWall.mesh(line: PackedVector3Array, tops: PackedFloat32Array, seed) -> arrays`, callable from M2/M3.
  One mesh per side, broken top, cleft at exits.
- **Kit combinations** (megakit Rock_Medium_1/2, boulder_round_*, rocks_large) are the cheap first step: 3-5 overlapping
  pieces as one cluster, merged per side, before (b) exists.
- **Cost.** Today ~12 rocks a side as nodes; a mass is 2-4 pieces of 300-800 tris merged: 1 draw a side, ~3k tris.
  **Validation** captures facts-boulders room 13124, hills 117781; probe rows `borders_off`. **Risk** (b) medium (the
  look must match the land; mesh generation bugs), (a) bake risk. **Effort** a M, b M-L, c M. **Deps** M1, M5 for the
  shader; (a) needs a bake slot.

### 2.4 Cliff and bank faces: grey rock vs sandstone-earth
- **Tag.** Per face a kind (BANKS.md option a): rock for hard words, MOUNTAINS, massifs, word_cliffs; earth/sandstone
  otherwise. Carry it per cell in M5's G channel (resolution of a cell is enough with noise blending at the edge;
  a cut-resolution tag is not needed, and cuts.bin's 8 bits are all used, world_terrain.gdshader:412-416).
- **Material (live on faces).** In `face_rock()` and the LAND_SAMPLED face branch: palette row from the strata ramp
  (ochre-orange, horizontal bands with contrast 0.6-1.15), height warped by a low-frequency noise so strata tilt
  slightly, dark bands where `up` sits at a stratum line (fake undercut shadow), 2-3 small dark hollows from a cellular
  noise thresholded on face pixels, a darker wet streak below the lip. The grass lip already exists (`FACE_LIP`, :707);
  widen it on earth faces and let it hang 0.3-0.8 down in tongues. Gate everything by `live_face` and the tag (a
  constant branch per quad), no new pictures: Rock030 tinted ochre with the ramp reads as sandstone at game distance.
  If a picture is wanted: ambientCG search terms "Rock" sandstone/layered sets and "Ground" dry-earth sets (verify ids;
  CC0); Ground068 (moss and red-brown earth) is already in the ground array for the foot and lip.
- **Geometry (undercuts, roots, trees).** A heightfield cannot overhang. Where a face is drawn by `build_cliff`, add an
  undercut band to its columns: the bottom 15-30% inset 0.6-1.5 m with a dark under-surface (vertex colour AO), the
  stratum above it as a ledge. Roots: 6-15 generated tapered curves (cylinder chains) hanging 0.5-2 m from the lip,
  merged into the face's mesh (opaque, no alpha cards: alpha-scissor foliage is costly on the Mobile iGPU). Trees on
  top and bushes at the foot: a chunked MultiMesh along the cut lines (M3 layer, read from cuts.bin near the camera),
  `visibility_range_end` 60-90. Debris apron: the bake's talus plus Gravel040 scree (already in assets/mountain) blended
  by `up` near 0, and a MultiMesh of pebbles.
- **Cost.** Shader: ~10-20 ALU + 1 ramp read on face pixels only; under the land bake the lip/apron colour on non-face
  pixels is baked. Before perf/land-shader lands the same code is live on all ring-0 pixels behind the face mask
  (still gated). Geometry: one more strip per face side, a few hundred tris.
- **Validation** captures banks-*.jpg rooms 118776, 261, 18533; frame_cost_probe `--alt-shader` A/B at 7014 and at a
  bank room. **Risk** medium. **Effort** shader M, geometry M. **Deps** M5, ideally perf/land-shader landed (so the
  work goes into the new face branch only once).

### 2.5 Water edges
- Water sides stop being "rock" (closed_kind :936): an earth bank (sandstone/earth face kind for steep, a 0.5-1.5 m mud
  bank otherwise), reeds and willows as the barrier. Reeds (32 tris) as MultiMesh in dense clumps of 15-40 along the
  line, `visibility_range_end` 60. Shore colour: wet darkening is ground data (layer 8 Ground106 wet soil), baked.
  **Effort** S-M. **Deps** M1.

### 2.6 Marsh and reeds
- Read marsh/reed/bog words; draw a reed bed 3-5 deep (MultiMesh, instance colour for dry/green), standing water
  patches via the existing marsh class, mist per 2.7. Cost: reeds are the cheapest piece we have; cap ~150 per side.
  **Effort** S.

### 2.7 Mist and darkness
- Reuse `MazeMist` (maze_mist.gd): taller, denser sheets for "mist" words (151 rooms) and closed sides of dark woods;
  the module is already one mesh per window and discovery-aware. No FogVolume (Mobile and Compatibility do not have
  volumetric fog). Darkness = a dark ground decal colour in the room grounds (data) plus darker instance colours in the
  growth band, not a light. Overdraw is the cost: keep 2 sheets, unshaded, depth-write off (as now). **Effort** S.

### 2.8 Mountain colour and form variety
- **Colour.** M5's B channel picks a palette row per region (regions.json) or per word (red, ochre, dark, pale, snow-
  capped): applied in `mountain_rock()` and `face_rock()` as a ramp tint and in the strata contrast. Zero reads extra
  on the far rings (the texel is already read), baked near. **Form.** Per region bake knobs instead of the one global
  set in bake/mountain.py (RIDGE_AMP, CRAG_AMP, PROFILE_POWER, GULLY_K): a table by region (jagged Misty
  Mountains, rounded Barrow-downs-like hills, tabular sandstone mesas with flat strata tops for earth country). Bake
  only. **Effort** colour S-M, form M (bake round). **Deps** M5; form needs a bake release.

### 2.9 Chasms (drawing side only)
- The Canyon Trail case is a layout/bake question (fall rooms drawn at trail height, walked sides skipped, FACTS 2.1).
  For drawing: once the cells are lowered or left as open land (country_image already skips deathtraps, world_terrain.gd
  :1016), the walls are ordinary cut faces with the face material of 2.4; a shaft liner (shaft_liner.gd) or sea-cliff
  strip covers what the heightfield cannot. Advice: the deathtrap cells should be carved as a trench in the bake,
  never drawn as rooms. Out of this note's scope beyond that.

## 3. Performance summary
| Change | Where it helps | Expected | Measure |
|---|---|---|---|
| M1 batches | room.sides build (node creation, add_child), render CPU (draws, cull, shadow draws) | 10-20x fewer border instances | long_frames_probe room.sides; frame_cost_probe `draws`, `objects`, `borders_off` |
| M2 worker plan | room.sides placement share | most of the remaining border build time off-frame | room.sides.plan label |
| M3 edge layer | duplicates removed, room build freed, per-frame budget | halves instances again; build spread over frames | as M1, plus chunk ms |
| M4 preload | kit.load / kit.mesh hitches | the 3.7 s kit.mesh class mostly gone | kit.load label |
| visibility ranges | far small pieces | scrub/reeds/pebbles end 60, trees per trial_range, masses 120 | draws at zoomed-out views |
| M5 data, ramp | shader variety at ~0 reads | +1 small read on face pixels only | `--alt-shader` A/B in pairs |
| bake masses (2.3a) | no props on free sides | runtime cost 0 | bake release, map tier once |
Not a win: impostors for barriers (pieces are already low-poly; the cost is count, not triangles). HLOD only if the
M3 layer is far-reaching: a coarse merged silhouette strip as `visibility_parent` of the detail batch.

## 4. Work packages, in order
| WP | Goal | Size | Kind |
|---|---|---|---|
| WP-D1 | Measurement hooks: FrameBudget sub-labels for borders/plan/kit.load; `borders` class + `borders_off` row in frame_cost_probe; a baseline walk and A/B at 3 rooms | S | enables all |
| WP-D2 | Batch side accents (M1): plan/commit split, merged mesh per side for rocks/hedge/fence/wall, MultiMesh for trees/reeds, instance colour for shade/tone, metas kept, smokes updated | M | **perf win alone** |
| WP-D3 | Kit preload and warm-up (M4): threaded preload of barrier pools, post-processing on a worker, new materials in ShaderWarmup | S | **perf win alone** |
| WP-D4 | Plan on WorkerThreadPool (M2), after checking the ground callable is thread-safe | M | **perf win alone** |
| WP-D5 | Growth barrier look on D2 (with Track A): layered band, XXX lean/cross rule, generated sticks/thorns/roots, rule tests; branch screen less square | M | look (cost-neutral on D2) |
| WP-D6 | Rock masses: kit clusters now, then procedural rocks + rock prop shader matched to the land; free sides pushed outward | M-L | look |
| WP-D7 | Rock look as data (M5): world_country RGBA, strata ramp, face kind tag from the bake, palette rows per region | M | look; **best after perf/land-shader lands** |
| WP-D8 | Sandstone-earth faces: face branch material, build_cliff undercut band, roots, lip/apron; trees/bushes along faces via chunk MultiMesh | M-L | look; **needs D7, perf/land-shader landed** |
| WP-D9 | Water edges, reeds, marsh, mist on D2 and MazeMist | S-M | look |
| WP-D10 | Edge layer (M3): barriers per edge in chunks, drawn once, reaching into free land; discovery and fade handled | L | **perf win** + enables reach-behind |
| WP-D11 | Bake: rock masses on free sides, per-region mountain form knobs (one gated release) | M | look, runtime-free |
Order: D1, D2+D3 (cheap wins, unblock everything), D5 (Track A on the new batch), D6, D9, D4, then D7/D8 when
perf/land-shader lands, D10 when the room-side version is judged, D11 batched into one bake release.

## 5. Own ideas
- **One barrier per edge, seeded by edge_key, with a "look" field** (thicket, deadwood, hedge, wall, rock mass, earth
  bank, reeds, mist) chosen from terrain + words + region + hash: the variety mechanism of STUDY approach 7 becomes data
  that a test can count ("no forest uses one look on more than 60% of its edges").
- **Barrier strength from the words**: impassable/impenetrable/dense/tangle (~700 rooms) get the tallest, darkest,
  deepest band - the clearest NO WAY is where the text says so.
- **Silhouette test**: a rule test that renders nothing but measures each built side's coverage profile (max gap,
  min height along the line) from the plan data - cheap, independent of the map state.
- **Cache generated meshes by seed** (rocks, stick heaps, root curtains) in a static LRU; the same 20 variants cover
  the map when rotated and scaled.
