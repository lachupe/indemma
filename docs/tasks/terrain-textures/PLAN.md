# Terrain textures for every ground: plan (not built)

Status: PLAN, 2026-10-21, branch `poc/mountain-surface`. The user, after the mountain-surface POC: "Can we add more
textures like this for other terrains and room types?" Nothing below is built. The POC's
`src/runtime/world/shaders/mountain_surface.gdshaderinc` shows what works: a CC0 picture (colour + height, normal map),
greyed and pitched to the palette's colour, sampled in world space with noise-mixed scales, its normal bending the
land's own relief light (the land and the room floors are drawn unshaded and lit by `slope_light` / `lit_as_rooms`).

## What draws the ground today

| Path | Shader | Who | What chooses the look |
| --- | --- | --- | --- |
| The land (between and under the rooms, the solved surface's owned cells) | `world_terrain.gdshader` + `land_paint.gdshaderinc` + now `mountain_surface.gdshaderinc` | `WorldTerrain` rings | baked classes (`world_classes`: forest, marsh, water, roads), paint classes (`world_paint_classes`: forest, marsh, stony, brush; grass the rest), `world_country` (mountains), the near window's paint (plates, ways and their kinds trail / road / cobbles, wet) |
| A room's floor built in detail (plates, towns, indoors, the rooms the land does not own) | `terrain.gdshader` / `terrain_land.gdshader` / `terrain_cliff.gdshader`, all `terrain_body.gdshaderinc` | `MapTerrain.lay_floor()` | `terrain_type` (GroundEdges.TYPES: 0 grass for FIELD, HILLS; 1 forest for FOREST, BRUSH; 2 rocky for MOUNTAINS, TUNNEL, CAVERN; 3 stone for CITY, INDOORS; 4 water, 5 shallow, 6 rapids, 7 underwater), `floor_kind` for paving (RoomMaterials / MaterialRule: 0 flags, 1 planks, 2 earth, 3 rushes, 4 cobbles, 5 tiles, 6 marble, 7 rock, 8 sand, 9 broken paving), `elven_floor` (the one picture there is today), road styles (trail, dirt, gravel, paved) |
| The distant ranges | `horizon_relief.gdshader` | `HorizonView`, `InstanceSurround` | procedural only (POC: strata and snow by share of height); too far for pictures |
| Cave and dungeon walls | kit models (`assets/cavekit`, `assets/dungeonkit`, wall kits) | `RoomBands`, `WallKitRule` | their own glTF textures; out of scope here |

## Proposed pictures (CC0; ids are candidates to look at side by side before choosing)

All ambientCG (CC0 1.0) unless noted; Poly Haven (CC0) as the second source. 1K, packed as the POC packs them.

| Ground | Where it is drawn | Candidates |
| --- | --- | --- |
| Grass / field / hills (type 0, the land's grass, meadow) | land; floors type 0 | Grass004, Grass001, Grass005 (only as a normal and a soft variation: the palette's greens stay the colour, a picture's green is too bright for the muted look) |
| Brush (paint class a, BRUSH) | land; floors type 1 | Ground037 (grass with soil), Grass008 |
| Forest floor (type 1, class r) | land; floors type 1 | Ground078, ScatteredLeaves008, Ground023 |
| Stony ground, scree (class b, rocky type 2 on low land) | land; floors type 2 | Gravel040 (in the POC), Ground111, Gravel043 |
| Mountain rock, cliffs, cave rock floor (type 2, floor_kind 7) | land; floors type 2; `terrain_cliff` | Rock030 (in the POC), Rock035 (darker cave rock), Rock051 (layered) |
| Snow | land; every floor's `cover` | Snow006 (in the POC, normal only) |
| Marsh, mud, wet ground, puddled paths (class g, paint a) | land; floors' marsh share | Ground109, Ground106, Ground071 |
| Sand, beach, shore (floor_kind 8, the land's shore) | land shore band; floors | Ground054, Ground080, Ground093C |
| Earth trail, dirt road, ruts (paths: trail, road; road style dirt) | land paths; floors' `track()` | a packed-earth Ground set (still to find: the API search "dirt road" returned none), Ground079S |
| Gravel road (road style gravel) | floors' `track()` | Gravel023, Ground079S |
| Cobbles, setts (paths: cobbles; floor_kind 4; road style paved) | land paths; floors | PavingStones046, PavingStones119, PavingStones051 |
| City paving, flags (type 3, floor_kind 0, 9 broken) | floors | PavingStones138, PavingStones128, PavingStones142 |
| Planks (floor_kind 1) | floors (indoors, decks) | WoodFloor043, Planks037A |
| Earth floor, rushes (floor_kind 2, 3) | floors | Ground087 + ThatchedRoof001A as straw strewn over it |
| Tiles (floor_kind 5) | floors | Tiles074, Tiles078 |
| Marble (floor_kind 6) | floors | Marble012, Travertine009 |
| Elven paving | floors | keeps `assets/elven_floors/paving.jpg` |
| Water, rivers, sea | `water.gdshaderinc` | none: the water's own waves stay procedural |

## How they fit the sampler budget

- **Forward+ / Mobile:** 16 samplers a stage is the guaranteed minimum on some Vulkan drivers, though most desktop ones
  give far more; Godot's own limit for a spatial shader is higher. The land already declares about 20 (plus the 4 of the
  POC). So the pictures go into **Texture2DArray**s, one sampler each:
  - `ground_albedo_h`: one layer per ground, RGB colour + A height (the POC's packing), 1024 x 1024, ~15-18 layers,
    mipmapped, lossless or BPTC (BC7) for VRAM (~1.4 MB a layer at BC7 with mips).
  - `ground_normals`: one layer per ground, RG the normal's x, y (BC5 / RGTC2: exactly two channels; z rebuilt); BA free
    for a roughness-like "wetness" or AO if wanted.
  - Two samplers in all for every ground, in both shader families (land and floors): a layer index per class
    (a `const int` table in a shared `ground_textures.gdshaderinc`), so the land and a room's floor sample the same
    layer for the same ground and agree across the wandering line where they meet (the rule `slope_light` follows).
- **Compatibility (web):** the land is at its limit already. Two choices: a single small atlas array in place of
  something it no longer needs there (the POC's `#if CURRENT_RENDERER` gate keeps it off for now), or the pictures
  only on the room floors (terrain_body has room: 2 samplers today). Decide after measuring on the web build.
- **Cost:** a ground blends at most two or three classes at a point, so the shader reads only the layers whose weight
  is over a threshold (a branch on a weight is uniform enough over a pixel quad; use `textureGrad` with the
  un-branched derivatives to keep the mips right). Flat ground needs one projection, not three: triplanar only where
  the slope passes ~0.4 (rock, cliffs, banks). About 4-8 reads a pixel for the common case, against ~12-20 for the
  POC's mountains.
- **Tiling:** every picture at two scales mixed by a broad noise (the POC's rock), or stochastic (hex-tile) sampling
  for the flat ones, so no repeat reads as a grid from the orbit camera.

## One material, both paths (the coordinator, 2026-10-21)

- **One shared include, no copy.** `mountain_surface.gdshaderinc` (and the later `ground_textures.gdshaderinc`) is
  included by both `world_terrain.gdshader` and `terrain_body.gdshaderinc`. What it needs from its host today
  (`noise_map`, `land_height()`, the palette uniforms, `rock_line` / `snow_line`) becomes its parameters or a small
  shared uniform set, so a room's floor and the land beside it compute the same rock, strata and snow at the same
  world point and meet with no seam. Today the POC lives on the land only. That is enough for now because a mountain
  room the surface owns has no floor of its own (`MapTerrain.lay_floor()` returns early for `room.surfaced`; the land
  draws it). Only unsurfaced rooms (plates, instances, cave and tunnel rooms) still draw `terrain_type` 2 floors with
  the old flat rock.
- **Mountains apart from caves and tunnels.** `GroundEdges.TYPES` gives MOUNTAINS, TUNNEL and CAVERN the same
  `terrain_type` 2. Give MOUNTAINS a sub-kind (a `ground_kind` uniform beside `terrain_type`, or a value of its own,
  8, that every `terrain_type == 2` test also accepts), so an open mountain floor takes the mountain surface (snow by
  height, the sky's light) and a cave floor takes cave rock (Rock035, darker, no snow, damp).
- **Every branch reads its layer of one array.** Each `terrain_type` / `floor_kind` / road-style branch in
  `terrain_body` (`land()`, `track()`, `paving()`, `built_floor()`) and each class in `world_terrain` / `land_paint` reads its
  layer of the shared `ground_albedo_h` / `ground_normals` arrays by one table of layer indices. Nothing samples a
  picture of its own.

## Steps (each its own branch, captures before and after)

1. `ground_textures.gdshaderinc` + a pack script (`tools/` Python: download list, packing, `Texture2DArray` built in
   Godot from the layers, a manifest with the source ids, licence and sha256; the downloads under
   `../assets/downloads/`, the arrays in the store, not git).
2. Move the POC's rock, scree and snow onto the arrays (no visual change; the sampler count goes down by 2).
3. The land: grass/meadow/brush normals, forest floor, marsh/mud, sand/shore, earth paths and cobbles in `land_paint`.
4. The floors: `terrain_body`'s `land()`, `track()`, `paving()`, `built_floor()` take the same layers per
   `terrain_type` / `floor_kind` / road style.
5. Measure: `tools/frame_cost_probe.gd` on the desktop and the laptop iGPU, Forward+ and Compatibility; the web export.

## Open questions for the user

- Muted palette first (pictures as grain and relief, colour from the palette) or the pictures' own colours?
- Is the web/Compatibility build to get them in this round?
