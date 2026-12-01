# Outdoor draw-path inventory for the "distance dial"

Read-only study of the main checkout on branch `main` as checked out (2026-11-16). Cover-detail files come from
`git show feat/cover-detail:PATH` and are marked **[branch]**. Paths are under `src/runtime/` unless they start with `bake/`
or `data/`. Line numbers are of main at the time of reading.

How the outdoor world is put together today (needed to read the table):

- **Land / water / roads / hills / mountains**: one clipmap of 8 rings (`WorldTerrain`), heights from the bake (`height*.bin`,
  `cuts.bin`, `faces.bin`, `paint*.bin`, `classes.bin`, `water*.bin`). Colour, road lines, cover (snow, wet), "ground cover"
  look are shader work, no per-piece geometry.
- **Sides (hedge, wall, fence, boulder rows, banks, tree lines, openings)**: baked into `data/world/side_pieces.bin`, drawn by
  `SideDraw` as one MultiMesh per mesh per 64-unit tile. Where `RoomBuild.drawn_by_bake()` is true the old per-room builders
  (RoomSides / RoomBorders / RoomBands / BarrierBatch) stand down.
- **Room dressing (trees, bushes, rocks, tufts, props)**: still made at run time per room (seeded by room id) for rooms near the
  player, mostly as MultiMesh batches.
- **Far**: `MapHorizon` (one flat tile per mapped cell), `HorizonView` (relief + landmark parts from `data/landmarks.json`),
  `MapFiller` (forest band past forest rooms).
- **Rooms already carry a content scale**: `MapLayout.scale_of(id)` (`shared/map/map_layout.gd:346`, hand `scale` else
  sqrt(area) up to 1). Walls, props and doors are built at that scale; miniatures (towns, caves drawn in place) are the same rooms
  drawn small in their own frame under `MapLayout.frame_transform()`.

Class key: AREA, LINE, POINT, STRUCTURE, LANDMARK, FIXED, CRITICAL, SCREEN, INDOOR. A trailing `?` means unsure.
Hardness: easy = instance transforms set in one place; medium = per-piece nodes or several sites; hard = baked/merged mesh with
no per-piece origin.

## Table

### A. Land, water, roads, far map

| # | What the player sees | File and function | How drawn | Who decides position/size | Where | Count | Class | Hardness |
|---|---|---|---|---|---|---|---|---|
| 1 | The land itself, hills, mountains, snow caps, road and path colours | `world/world_terrain.gd` (rings, `LEVELS=8`, `GRID_FINE=192`); `world/ring0_tiles.gd:build` (ring 0 tiles) | Generated clipmap meshes, heights lifted in shader `world_terrain.gdshader` | Bake: `height.bin`, `height_fine.bin`, `cuts.bin`, `faces.bin`, `classes.bin`, `paint*.bin`, `surface_mask.bin`, `sea_mask.bin` | Outdoor | 8 rings, fine ring 384 units across | FIXED | hard (shader on one clipmap; no pieces) |
| 2 | Land colour baked near camera (cheaper shading) | `world/land_bake.gd` (3 levels 64/192/512 units, `LEVEL_UNITS`) | Shader baked to textures round the camera | Game at run time from same bake inputs | Outdoor | 3 texture levels | FIXED | hard (screen of textures) |
| 3 | Mountain rock / scree / snow surface, region rock colour | `world/shaders/mountain_surface.gdshaderinc`, `world/region_rock.gd` | Shader on rings 1 | Bake classes + `data/overlays/regions.json` | Outdoor | n/a | FIXED | hard (shader) |
| 4 | Land cover look: crops, scrub, forest floor, accent patches as flat colour/noise | `world/shaders/ground_cover.gdshaderinc`, `ground_surface.gdshaderinc`, `cover_codecs.gdshaderinc`; `shared/map/cover_codecs.gd` | Shader only (no geometry) on main | Bake `bake/cover_codecs.py` (cover bytes) | Outdoor | n/a | FIXED? (flat texture today; geometry arrives with row 5) | hard (shader) |
| 5 | **[branch]** Crops in rows, accent plants, low tufts near camera | `world/cover_clutter.gd` (`feat/cover-detail`), plan `world/cover_plan.gd`, shader `cover_clutter.gdshader` | MultiMesh per piece mesh per 2x2-cell chunk, planned on workers from `cover.bin` | Bake bytes + land noise; game sets on ground. Caps near: 3500 clump kind, 80 model kind, totals 12000 clumps / 220 models | Outdoor | up to 12000 clumps + 220 models per view | AREA | easy (per-instance transforms + already a distance-shrink shader) |
| 6 | Snow / frost / wet on ground and on props | `world/ground_cover.gd` (`COVER_REACH=64`), `render/` palette shader | Shader parameters, a texel map of rooms | Game: MUME weather lines | Outdoor | n/a | FIXED | hard (shader) |
| 7 | Rivers, lakes, sea sheets, rapids | `world/water_reaches.gd:build` (chunks of 8 cells, `REACH=3`, `BUILD_PER_FRAME`), `shaders/water_reach.gdshader` | Generated sheet meshes per chunk | Bake: `water.bin`, `water_sheet.bin`, `water.json` | Outdoor | one mesh for sheets + one for falls per chunk | FIXED | hard (merged chunk mesh) |
| 8 | Waterfalls and spray at their foot | `world/waterfalls.gd:705,964`; `world/water_crash.gd` | Generated sheet/hole/face meshes + crash mesh; `SHEET_REACH=140`, `SPRAY_REACH=60` | Game: `data/overlays/readings_water.json` + drawn ground | Outdoor | handful per view | POINT | medium (generated per fall) |
| 9 | Sea of an instance's surround, sea round ships | `world/surround_sea.gd` | Generated sheet | Game: `SeaLevel` + frame | Both (instance surround) | 1 | FIXED | hard |
| 10 | Distant map: one flat coloured tile per mapped cell (all levels), tile per space footprint | `world/map_horizon.gd:488` (`new_batch`), `world/shaders/horizon.gdshader`; build in `shared/ground/ground_model.gd` batch worker | MultiMesh of 16x16 planes, colour/custom data per cell | Game from catalogue terrain classes; heights in shader from surface | Outdoor | up to 29,713 instances on level 0 | FIXED | easy (one MultiMesh; transforms in one table) |
| 11 | Distant ranges (relief) and named landmarks (Fornost, towers, ruins) | `world/horizon_view.gd` (`relief` mesh, one mesh per landmark part), `map/horizon_landmarks.gd` | Generated height-field mesh + merged parts, shader ramp 200..600 units | `data/landmarks.json` + map heights | Outdoor | 1 relief + a few parts per landmark | LANDMARK | hard (merged parts, shader ramp) |
| 12 | Land and water for instances with several storeys (frame land) | `world/frame_land.gd`, `rooms/frame_land_file.gd` | Baked mesh data read as-is, drawn terraced | Bake: `data/world/frame_land.bin` | Instance (drawn with local frame) | 1 per frame | FIXED | hard (baked mesh) |
| 13 | Surround of an instance: rock walls, ground, mid/far skirt past the rooms | `world/instance_surround.gd` (`FINE=4`,`MID=8`,`COARSE=16`, `SKIRT=3000`), `surround_mesh.gd:make`, `surround_faces.gd`, `surround_field.gd`; world copy at `instance_surround.gd:863` (MultiMesh of ground tiles) | Generated meshes on worker; MultiMesh of tiles | Game from frame rooms | Instance | 3 detail rings | FIXED | hard |
| 14 | Tufts and small stones round an instance's rooms | `world/surround_cover.gd:69` (`COVER_REACH=40`, `COVER_STEP=3.2`, `COVER_SHARE=0.32`) | MultiMesh per kind; shader sinks tufts by distance | Game: tile hash + share of green near anchor | Instance | ~(40/3.2)^2*0.32 per focus ≈ 50 sites | AREA | easy (already per-tuft distance sink) |
| 15 | Distant sea / sky: sky dome, sun, moon, stars | `render/sky_dome.gd`, `render/sky_model.gd`, `shaders/sky.gdshader` | One dome mesh + shader | Game: clock, weather | Outdoor | 1 | FIXED | hard |
| 16 | Rain and snow falling near camera, lightning | `render/weather_view.gd:64,65` (`REACH=40`, `NEAR_FADE=(3,10)`) | Two CPUParticles3D following the character | Game: MMapper weather | Outdoor | 2 emitters | SCREEN? (camera-attached particles, not scenery) | easy |
| 17 | Mist veils in the maze (Old Forest, Midgewater) | `world/maze_mist.gd:build` (`REACH=2`, `NEAR_FROM=4`,`NEAR_TO=16`) | Generated two-sheet ridge meshes, shader | Game: rooms with RANDOM exits (109) | Outdoor | 109 rooms | AREA? (area effect, fades by distance already) | medium |
| 18 | Mist, dark and rubble of a vast place's envelope (cave seas, Mirkwood-like places) | `world/place_envelope.gd:1147,1155` (`DRESSING_MOST=96`, `DRESSING_EYE_FAR=320`), `place_envelope.gd` apron mesh | Generated apron mesh + capped MultiMesh batches, darkened by distance | Game from `data/overlays/places_envelopes.json` | Both (mostly caves/vast interiors) | up to 96 dressing pieces per place | INDOOR? (vast underground places) | medium |

### B. Sides, borders, openings

| # | What the player sees | File and function | How drawn | Who decides position/size | Where | Count | Class | Hardness |
|---|---|---|---|---|---|---|---|---|
| 19 | Boulder rows, rubble, stones on a closed side | `world/side_draw.gd:build_tile` (475), `poses_of`; `SMALL_RANGE=45` | MultiMesh, StandIns `rock` mesh per 64-unit tile, instance colour | Bake `data/world/side_pieces.bin` (pos, yaw, footprint, height) | Outdoor | tiles within `REACH` 130/190/250 | LINE | easy (poses table per tile) |
| 20 | Hedge / thicket / tuft / scree / bramble line on a closed side | `side_draw.gd:build_tile`, KIND_OF "thicket","tuft","mound"; thicket model `urgent_forest_edge_thicket_dark` | MultiMesh (stand-in or model) per tile; `UNDERGROWTH` colour lift | Bake side_pieces.bin | Outdoor | same | LINE | easy |
| 21 | Walls, fences, logs along a side | `side_draw.gd` KIND_OF wall/fence/log, `LINEAR` | MultiMesh stand-ins stretched along yaw | Bake side_pieces.bin | Outdoor | same | LINE | easy |
| 22 | Earth banks, gully/ditch lips, dunes as one soft mesh | `world/bank_mesh.gd:build`, `side_draw.gd:build_banks` (541) | One generated mesh per tile from mound pieces (height field over a lattice) | Bake side_pieces.bin (`mound` pieces) | Outdoor | 1 mesh per tile, tile + 8 neighbours' reach | LINE | hard (merged lattice; pieces blended into one surface) |
| 23 | Trees on a forest line / tree side | `side_draw.gd` TREES (`TREE_RANGE=120`), per-model MultiMesh, hash picks model | MultiMesh per kit tree model per tile | Bake side_pieces.bin | Outdoor | `tree` pieces per tile | AREA? (tree line is a LINE of trees but trees are a forest kind) | easy |
| 24 | Reeds, snow, ice, crown clumps, limbs, lintel, step, cobble, recess | `side_draw.gd` KIND_OF/THIN, `crown_material`, `MODEL_OF` | MultiMesh stand-ins/models | Bake side_pieces.bin | Outdoor | same | LINE? (parts of borders and openings) | easy |
| 25 | Openings through sides: enclosure, frame, lintel, ford, cave mouth parts | `side_draw.gd` + `SidePieces.entrance_of/look_of`, `rooms/room_doors.gd` for the leaf | Same MultiMesh path; door leaf is a node in the room | Bake side_pieces.bin (frame) + game leaf | Outdoor | per entrance | LANDMARK? | easy for frame, medium for leaf node |
| 26 | Kit walls on the land: cave rock walls, house and dressed-stone walls, corner posts | `world/side_kit_draw.gd:build` (235), `FADE_REACH=48` | One MultiMesh per edge/mesh/look/shade under a node per edge; wall fade | Bake `side_pieces.bin` header `kits`, `bake/side_kits.py` | Outdoor | per edge | STRUCTURE? (walls of buildings/caves) / LINE | easy (poses per module) |
| 27 | City walls/gates/entrances of towns seen on the land | bake `building_fronts.py` -> `data/world/mouth_seats.json` `buildings`; `world/building_front.gd` | Model at a baked seat via PortalIcon | Bake | Outdoor | one per way in | LANDMARK | medium (model node scale/pos set in PortalIcon) |
| 28 | Old per-room side/border: hedgerow, bank, boulder line, fence, trees on a closed side (stands down where bake draws) | `rooms/room_sides.gd:build_side`, `rooms/room_borders.gd:build_land_border`, `room_bands.gd:build_band`, `band_growth.gd`, `band_kit.gd:band_flush` (166, MultiMesh 184), `barrier_batch.gd:commit` (115,128), `barrier_rocks.gd`, `low_wall_run.gd`, `palisade_ring.gd`, `wall_pieces.gd`, `growth_barrier.gd`, `room_hedges.gd` | MultiMesh batches (BarrierBatch, band_flush) + MeshInstance3D for walls | Game: run time from side kind + readings | Both (mostly instances and rooms bake does not draw) | tens per side | LINE | medium (poses kept via `BatchPoses`; several builders) |
| 29 | Steep-side scree line / low scrub mark | `rooms/room_marks.gd:114,120` (`MARK_REACH=3`) | MultiMesh | Game | Outdoor | few per side | LINE | easy (`BatchPoses`) |
| 30 | Thorn / branch / bush doors on open country | `rooms/growth_doorway.gd`, `growth_stems.gd`, `growth_barrier.gd` | MeshInstance3D pieces | Game: door leaf kind from bake door look | Outdoor | per door | LINE? (hedge-like blocker) | medium |
| 31 | Field gate and palisade gate in a fence | `rooms/fence_doors.gd` | MeshInstance3D + models | Bake door look, game geometry | Outdoor | per gate | POINT? (gate in a LINE) | medium |
| 32 | Doors in walls: leaves, arches, hatches | `rooms/room_doors.gd` (16 sites), `door_arch.gd`, `room_arches.gd`, `inlay_door.gd`, `burrow_door.gd`, `mouth_frame.gd` | MeshInstance3D + kit models | Bake decides look; game state (open/locked) | Both | per entrance | POINT | medium (many builders) |
| 33 | Cave mouth: cut rock opening in a hill, inset door | `rooms/cave_mouth.gd`, `rooms/mouth_frame.gd`, `PortalIcon.build_cave_mouth` (671), `build_inset` (737) | Model `.glb` (bake picks) + generated dark inset | Bake `mouth_seats.json`, `bake/mouth_frames.py` | Outdoor | one per mouth | LANDMARK | medium |

### C. Room dressing: trees, bushes, rocks, tufts, cover

| # | What the player sees | File and function | How drawn | Who decides position/size | Where | Count | Class | Hardness |
|---|---|---|---|---|---|---|---|---|
| 34 | Forest trees + undergrowth in a forest room | `rooms/terrain_dressing.gd:dress_forest` (543), `lay_groups` (393, MultiMesh) | MultiMesh per kind per room (`batch.visibility_range_end=NatureKit.trial_range()` for kit trees) | Game: seeded by room id; `int((7+biome_density*9)*density)` trees from 64 candidate points | Outdoor | ~7-16 trees per room + shrubs/ferns | AREA | easy (poses in `lay_groups`) |
| 35 | Deep wood (Mirkwood, dark woods): tall close-set trees, crowns overhead | `terrain_dressing.gd:dress_deep_forest` (615), `close_canopy` (754, MultiMesh 770), `crown_mesh` (789) | MultiMesh + generated crown mesh; Palette.canopy see-through | Game | Outdoor | per room dozens | AREA | easy |
| 36 | Webs, vines, glowing eyes in dark woods | `terrain_dressing.gd:hang_webs` (815, 856), `watch_eyes` (955, 959) | MultiMesh with generated meshes; eye batch `visibility_range_end=60` | Game: patch data `cobwebs`, `eyes` | Outdoor | counts from region patch | AREA | easy |
| 37 | Trees/crowns of a room under a closed roof of leaves, lone big trees | `rooms/canopy_wood.gd:dress` (134, 142) | MultiMesh | Game; Fable's 2026-11-14 look: closed 10-14 trunks, shaded 8-10, lone 1-3 | Outdoor | 3-14 trees + 1-5 crowns per room | AREA | easy (`BatchPoses`) |
| 38 | Field grass, tufts, flowers, thickets, stones | `terrain_dressing.gd:dress_field` (1002), `scatter`, `thicket` | MultiMesh via `lay_groups` | Game | Outdoor | grass 9-14 x density, 2-3 thickets of 6-10 | AREA | easy |
| 39 | Scrubland: shrub thickets, ferns, tufts | `terrain_dressing.gd:dress_brush` (1021) | same | Game | Outdoor | 2-5 patches x 5-9 shrubs + 8x density tufts | AREA | easy |
| 40 | Hills/mountains: boulder groups, crags, scree stones, grass drifts | `terrain_dressing.gd:dress_high_country` (1045), `group_spots` | same | Game (not on hand massifs) | Outdoor | 1-2 groups of 3-5 boulders + stones | AREA? (groups of rocks; could be POINT) | easy |
| 41 | Marsh reeds, stream stones, rapids rocks, underwater reeds | `terrain_dressing.gd:build_details` match SHALLOW/RAPIDS/UNDERWATER, `reed_beds` (1282) | same | Game | Outdoor | reeds 8-22, stones 1-7; rapids 10; underwater 8 | AREA | easy |
| 42 | Feature dressing: boulders, boulder fields, scree, outcrops, spires, ruined walls, standing stones, lone trees named by the words | `rooms/feature_dressing.gd:dress` (batches "Feature_"), `COUNTS` | same, `lay_groups` | Game from `data/world/features.json.gz`, seed per entry | Outdoor | per class counts | POINT? (named items) / AREA for fields | easy |
| 43 | Accent patches (flowers, reed beds as accents) | `terrain_dressing.gd:accent_draws` (203) then props | MultiMesh/prop | Game from region patch | Outdoor | few per room | AREA | easy |
| 44 | Ground cover bits: leaves, needles, stones, bones, twigs, dry grass; soft patches (snow, mud, blood...) | `world/place_cover.gd:308,311` (`DETAIL` 20/36/60 rooms, reach 70/110/160, `MOST_PER_FAMILY=1500`) | One MultiMesh per family for the whole window | Game from `data/overlays/readings_ground.json` (hash of room) | Outdoor | up to 1500 per family | AREA | easy (one per family; pieces measured once) |
| 45 | Forest band past the forest rooms (3 to 5 cells of trees, crown masses further) | `world/map_filler.gd:444,447` (`DETAIL` band 3/5, reach 150/200/240, caps 1500/2500 per kind, `CHUNK=8`) | MultiMesh per kind per 8x8-cell chunk, `visibility_range_end=reach`, crown masses far out | Game: `ForestBand` rule on room/region data | Outdoor | up to 2500 per kind | AREA | easy (chunk pieces `[key, Transform3D, cell]`) |
| 46 | Cave rubble, pillars, stalagmites | `terrain_dressing.gd:build_cave_details` (38), `colonnade`, `stalagmites`; `batch` (156) | MultiMesh | Game | Indoor | per cave room | INDOOR | easy |
| 47 | Room up a tree: trunk, crown, deck, steps | `rooms/room_trees.gd:256,264`, `tree_leaves.gd` | MultiMesh crown + meshes | Game | Outdoor | few rooms | POINT? (one tree room) | medium |
| 48 | Trees on cliffs and steep hillside | `rooms/band_growth.gd` (steep hillside trees/scrub/boulders) | via band flush | Game | Outdoor | per side | AREA | medium |

### D. Props, buildings, entrances, bridges

| # | What the player sees | File and function | How drawn | Who decides position/size | Where | Count | Class | Hardness |
|---|---|---|---|---|---|---|---|---|
| 49 | Props named by words: well, fountain, statue, barrel, chest, signpost, lamp-post, bench, hedge-prop | `rooms/map_props.gd:place` (796), `build` (35), `arrange`; `kit_piece` (943), `town_piece` (1025); `rooms/prop_slots.gd`; `RoomObjectView` `bodies/object_view.gd` | One holder Node3D per prop with MeshInstance3D / `.glb` children | Game: overlay items `MapOverlay.room_items` + slot rules; sizes by `NatureKit.scale_for` | Both | a few per room | POINT | medium (holder scale; `PropDetail` already per-piece) |
| 50 | Prop models from Meshy / imported packs | `rooms/nature_kit.gd:1123,1196` (`scene.instantiate()`), `NatureKit.mesh/path_of`; `rooms/cave_kit.gd:99,447`; `rooms/town_kit.gd:147` | Node3D from `.glb` or mesh extracted | Game | Both | n/a | POINT | medium |
| 51 | Hand-built props: wells, hearths, beds, lamp-posts, tables | `bodies/object_view.gd` (6 MeshInstance3D sites), `object_variety.gd`, `sign_kit.gd` | Generated primitive meshes | Game | Both | few | POINT | medium |
| 52 | Signposts and road signs at exits | `bodies/sign_kit.gd`; `rooms/room_exits.gd` (`stand_signs`, `ExitSign_`) | Generated meshes | Game from exits | Outdoor | per sign | POINT | medium |
| 53 | Huts, barns, stables, frontages beside a room | `bodies/object_dwellings.gd`; `rooms/room_town.gd:build_town`; `legend_house.gd`, `smial.gd`, `smial_model.gd:198` | Generated + models | Game | Outdoor | per house | STRUCTURE | medium |
| 54 | Town props: crates, benches, woodpile in a street | `rooms/room_town.gd:build_town_props` (39) | MeshInstance3D | Game | Outdoor | few | POINT | medium |
| 55 | Town / village seen from outside as a model on one footprint (walls, towers, roofs) | `rooms/town_model.gd` (11 MeshInstance3D), via `PortalIcon.build` (132) | Few merged parts, one material each | Game seed from space id; footprint from layout | Outdoor | handful of parts per town | LANDMARK (miniature) | hard (merged parts, no per-house origin) |
| 56 | Tower / dark tower / hut / house / cabin / gate / barrow / hobbit hole / waymark / thicket entrance / stair head / shaft rim | `rooms/portal_icon.gd` (`build_tower` 546, `build_dark_tower` 625, `build_house` 572, `build_hut` 897, `build_cabin` 834, `build_barrow` 1204, `build_smial` 513, `build_waymark` 871, `build_thicket` 1003, `build_stair` 611, `build_door` 590) | Kit model nodes + generated meshes, scaled by `tower_size()` | Game from layout footprint; model choice by bake (`entrance_model`) | Outdoor | one per space | LANDMARK | medium (single `place_model` scaling) |
| 57 | Entrance models (ruined arch, keep, skull gate, cave door) | `rooms/entrance_models.gd:chosen`, `PortalIcon.build_entrance` (272), `place_model` (305) | `.glb` instance scaled to fit footprint, `tallest` cap | Bake: portal `entrance_model` look; game fits | Outdoor | one per entrance | LANDMARK | easy-medium (one `place_model`) |
| 58 | Ship moored at a quay | `rooms/ship_model.gd:205` | `.glb` instance | Game | Outdoor | few | FIXED (per task note) | easy |
| 59 | Bridges: plank, stone, rope, log, rock decks, rails, pilings, quays, jetty | `bodies/object_bridges.gd:1000` (and builders), `rooms/bridge_model.gd`, `bridge_arch.gd`, `bridge_abutment.gd`, `rope_bridge_model.gd`; bake `data/props/bridges.json` | Generated meshes + models | Game with bake arch rise (`GroundHeight.deck_arch`) | Outdoor | per bridge | FIXED | medium |
| 60 | Lids over buildings and ceilings | `rooms/map_roof.gd` (11 sites, 450 instantiate), `world/window_roofs.gd`, `rooms/room_ceiling.gd`, `rock_mass.gd` | Generated roof meshes / rock mass | Game | Both (outdoor roofs hide on entry) | one per building | STRUCTURE | medium |
| 61 | Rock a cave drawn in place stands in (seen from outside) | `rooms/rock_mass.gd` (`LocalSpaceRoot.build_cap`) | Generated mesh | Game | Outdoor | per cave | LANDMARK? | hard |
| 62 | Miniature rooms (town, cave drawn small): rooms of the space built at `MapLayout.scale_of` and `frame_transform` | `world/local_space_root.gd:897` (`MultiMesh` patches re-made scaled), `build_cap`, `rooms/map_room_view.gd` | Rooms as MapRoomView nodes with their own dressing batches | Game: layout footprint, scale | Outdoor (as miniature) | per room | STRUCTURE? | medium (scale one place; patches re-made per room) |
| 63 | Cliff faces, lips, rock masses at room corners, sea cliffs, soil skirts, plinths | `rooms/room_cliffs.gd`, `room_faces.gd`, `sea_cliffs.gd`, `soil_skirt.gd`, `room_plinths.gd`, `map_terrain.gd` (floor mesh for rooms the land does not hold) | Generated meshes per room | Game (mostly derived from heights) | Outdoor | per room | FIXED | hard |
| 64 | Ways between rooms: stone paths, steps, ladders, rope ladders, ledges, stairs | `rooms/ground_way_builder.gd` (11 sites), `way_builder.gd`, `room_ways_builder.gd`, `spiral_stair_steps.gd`, `way_openings.gd`, `far_ways.gd` | Generated meshes + kit models | Game from edges + bake | Both | per way | FIXED | medium |
| 65 | Palisade ring round a village | `rooms/palisade_ring.gd` | Generated mesh | Game from settlement footprint | Outdoor | 1 per village | LINE | medium |
| 66 | One-way marks, exit markers and their words | `rooms/one_way_mark.gd`, `room_exits.gd:119` (label `visibility_range_end=65`), `features/far_ways.gd:307` | Label3D + mesh | Game | Both | per exit | SCREEN | easy |
| 67 | Lava pools, ice sheets, inlay doors | `rooms/lava_pool.gd`, `shaders/lava.gdshader`, `ice_coat.gdshader`, `inlay_door.gd` | Generated mesh + shader | Game | Mostly indoor | few | FIXED? | medium |

### E. Figures, markers, effects, labels

| # | What the player sees | File and function | How drawn | Who decides position/size | Where | Count | Class | Hardness |
|---|---|---|---|---|---|---|---|---|
| 68 | Player, other players, mobs: rigged bodies | `bodies/entity_view.gd`, `body_model.gd:39,54,70` (`HEIGHT=1.7`), `retargeted_body.gd`, `rig_pool.gd`, `world/room_mobs.gd`, `room_occupants*.gd` | `.glb` Node3D, animated | Game: Room.Chars, ring placement | Outdoor | room's occupants | CRITICAL | medium (node scale, rigs) |
| 69 | Rings at feet, spirit see-through, bleeding drips, conditions | `bodies/body_marks.gd` | Generated meshes | Game | Outdoor | per figure | CRITICAL | easy |
| 70 | Things they carry: staff, hat, weapon, shield, cloak, crown | `bodies/body_props.gd`, `weapon_props.gd:493`, `saddle_lock.gd` | Meshes on bones | Game | Outdoor | per figure | CRITICAL | easy (on bones) |
| 71 | Name over head | `bodies/nameplate.gd:51,53` (Label3D `label`,`mark`), `steady_label.gd` | Label3D scaled by camera distance (constant pixels, fades past `FADE_NEAR`/`FAR`) | Game | Outdoor | per figure | SCREEN | easy (already distance-scaled) |
| 72 | Pile of loot on floor, herb patch, little item pictures | `bodies/ground_items_view.gd` (`MAX_ICONS`, Sprite3D 320, Label3D 331, herb model 251) | Mesh shapes + Sprite3D + Label3D | Game from MMapper contents | Outdoor | per room | CRITICAL | easy |
| 73 | Containers (chest etc.) in room | `features/container_view.gd:535` | `.glb` instance | Game from MMapper | Outdoor | few | CRITICAL | easy |
| 74 | Fire: torches, campfires, braziers, candles (flame, glow, sparks, smoke) | `bodies/fire_view.gd:97,127` (reach 110/70/45/60) | Quad meshes + CPUParticles3D, `visibility_range_end` | Game | Both | per fire | POINT | easy (already reach per part) |
| 75 | Socials stamp over head, dust trail | `bodies/social_billboard.gd:405,419` | Sprite/MultiMesh dots | Game | Outdoor | transient | SCREEN | easy |
| 76 | Blows, floating damage text, tethers between fighters, sparks | `world/combat_blows.gd:206`, `combat_tethers.gd`, `bodies/floating_text.gd`, `bodies/cast_ring.gd` | Label3D / meshes / CPUParticles3D | Game | Outdoor | transient | SCREEN | easy |
| 77 | Flee-risk plates over doorways | `world/flee_marks.gd` (Nameplate) | Label3D | Game | Outdoor | per exit | SCREEN | easy |
| 78 | Place names on the far map | `world/place_label_view.gd` (SteadyLabel, screen-height pixels) | Label3D | Game from `PlaceLabels.choose()` | Outdoor | one per chosen place | SCREEN | easy |
| 79 | MMapper long-jump exit lines | `world/exit_lines.gd` (`FAR_REACH=11`,`FAR_FADE=0.45`) | Generated line meshes | Game | Outdoor | few | SCREEN | easy |
| 80 | Moving air: drips, spray, drifting leaves, embers, motes, snow, ash | `world/place_particles.gd:197` (`AMOUNT_MOST=16`, `DRAWN=55`, 20/36/60 rooms by detail) | One CPUParticles3D per room | Game from `readings_ground.json` | Outdoor | up to 60 emitters | AREA? (area effect, already range-cut) | easy |
| 81 | Lamps, lanterns, sun and moon lights | `rooms/map_room_view.gd:534,574,632,673`, `render/map_lighting.gd:260,894` | OmniLight3D / SpotLight3D | Game | Both | few | SCREEN? (lights, not geometry) | easy |

### F. Indoor only (listed so the dial can skip them)

| # | What the player sees | File and function | How drawn | Who decides | Where | Count | Class | Hardness |
|---|---|---|---|---|---|---|---|---|
| 82 | Durin's Chimney shaft and distant stairs, ledges | `world/chimney_shaft.gd`, `chimney_depths.gd:181,190` (`REACH=80`) | Generated + MultiMesh | Game (Moria) | Indoor | one place | INDOOR | n/a |
| 83 | Spiral stairs, shaft liner, cave kit walls | `rooms/spiral_stair_steps.gd`, `shaft_liner.gd`, `cave_kit.gd`, `chamber.gd` | Generated / kit models | Game | Indoor | n/a | INDOOR | n/a |
| 84 | Shader warm-up dummies | `render/shader_warmup.gd:1866,1871` | Hidden Label3D/Sprite3D/mesh | Game | Not shown | n/a | INDOOR (not drawn) | n/a |

## Paths that already have a near/far or level-of-detail treatment

- **Land**: clipmap of 8 rings, each ring half as dense (`world_terrain.gd` LEVELS/FINEST); ring 0 adaptive tiles (`ring0_tiles.gd`);
  land colour baked in 3 texture levels (`land_bake.gd`). Distance is built in; the dial must leave rows 1-3 alone.
- **Distant map** `MapHorizon` (`map_horizon.gd`): "Near rooms replace their instances; distant cells never create walls".
  One tile per cell far out; the window builds rooms in detail only inside `MapWindow.EYES_REACH` (5 rooms, 2 inside) / radius.
  The dial agrees with this hand-over distance.
- **Horizon** `HorizonView`: heights ramp from 0 at 200 to full at 600 units, capped at 8 degrees on screen; landmarks collapse
  inside the window. This is the existing far scale of mountains and landmarks (LANDMARK rows).
- **SideDraw**: tile reach 130/190/250 units by small-prop detail; `SMALL_RANGE=45`; `TREE_RANGE=120`; "closes" pieces never cut
  (FIX.505); kit walls fade between camera and player (`FADE_REACH=48`).
- **MapFiller**: band 3 cells (near) or 5 (normal/far), share 0.6/1.0, reach 150/200/240, per-kind caps, crown masses far out.
- **PlaceCover**: 20/36/60 rooms, reach 70/110/160, 1500 per family. **PlaceParticles**: 20/36/60 emitters, drawn within 55.
- **SurroundCover**: tufts sink into ground by distance (`TUFT_NEAR=26`..`TUFT_FAR=42`, eye 130..170) in a shader; this is the
  closest thing to "shrink with distance" in the code today.
- **CoverClutter [branch]**: `cover_clutter.gdshader` shrinks clumps away with distance; per-tier caps; Godot import LOD for models.
- **Props**: `PropDetail.apply` (`prop_detail.gd`): small pieces fade out past 45/70/110 units (+15 margin), cast no shadow.
- **Trees**: kit trees `visibility_range_end = NatureKit.trial_range()`; tree shadows only within `TREE_SHADOW_NEAR=48`; bushes have
  a reduced mesh (`BUSH_LOD_ERROR`, `with_lod`, `rustic-lod` models).
- **Fire** parts end at 110/70/60/45; waterfalls at 140/60; exit labels at 65; envelope dressing at 320.
- **Nameplates / place labels**: constant pixel height (scaled by distance), fade near/far (`nameplate.gd`, `steady_label.gd`).
- **Miniatures**: a town is 16 units across ("sixteen units across holds all of Bree"); room contents scale by
  `MapLayout.scale_of`; `LocalSpaceRoot` re-makes MultiMesh patches at the miniature's scale. Entrance models are fitted to the
  footprint with a `tallest` cap (`PortalIcon.place_model`). Cave and tower sizes follow `tower_size()`.
- **Weather**: rain/snow `REACH=40`, `NEAR_FADE`.
- Nothing uses Godot `visibility_range_fade_mode` except `PropDetail` (FADE_SELF, Forward+ only; Compatibility cuts at once).

## Shared choke points

- **`TerrainDressing.lay_groups`** (`rooms/terrain_dressing.gd:333-455`): every run-time tree, bush, rock, tuft, reed, feature item
  and cave rubble batch passes through it (rows 34-43, 46, plus `FeatureDressing`). One hook sets poses and scale per instance.
- **`BatchPoses`** (`core/batch_poses.gd`): keeps `Array[Transform3D]` beside every MultiMesh of room dressing, bands, marks,
  borders (used by `band_kit`, `barrier_batch`, `canopy_wood`, `prop_slots`, `room_marks`, `terrain_dressing`); readers
  `sight_land`, `room_mobs`, `notable_mobs`. "a caller that scales a piece away edits it in place" is already the pattern.
- **`BarrierBatch.commit`** (`rooms/barrier_batch.gd:105-135`) and **`BandKit.band_flush`** (`band_kit.gd:166`): all old per-room
  side/border pieces.
- **`SideDraw.poses_of` / `build_tile`** (`world/side_draw.gd`) + **`SideKitDraw.build`**: every baked side piece; one hook covers
  rows 19-26. Tiles are rebuilt on a budget (`TILES_PER_FRAME=2`) so a per-tile dial rebuild must stay cheap.
- **`MapFiller` `_pieces` / chunk builder** and **`PlaceCover` family batches**: each is one choke point for its own row.
- **`NatureKit`** (`rooms/nature_kit.gd`): `mesh()`, `scale_for()`, `trial_swap()`, `trial_range()`, `is_tree()`, `kit_tree`
  models: where every tree/rock/bush model and its height is chosen (rows 23, 34-45, 49, 50).
- **`Placement.place`** (`ground/placement.gd`): the one function that sets y of everything standing on land (props, doors,
  bridges, models); a scale hook next to it would cover rows 49-59.
- **`MapProps.place`** (`rooms/map_props.gd:796`) + **`PropDetail.apply`** (`prop_detail.gd`): all props and their per-piece
  distance fade.
- **`PortalIcon.place_model`** (`rooms/portal_icon.gd:305`): every entrance/tower/house model fit-to-footprint.
- **`MapLayout.scale_of`** (`shared/map/map_layout.gd:346`): single source of a room's content scale.
- **Palette shader** (`shaders/palette*.gdshader`): draws every tree, rock, wall, roof; a per-instance scale cannot live here but
  snow dusting does (`ground_cover`).
- **`MapWindow`** (`world/map_window.gd`): which rooms are built in detail (`EYES_REACH`) vs. left to `MapHorizon`.

## Not classified or not fully traced

- `bake/` side kits and `mouth_seats.json`: read the code that draws them (`SideKitDraw`, `BuildingFront`, `CaveMouth`) but not the
  bake side; counts per area unknown.
- Which rooms still draw old per-room borders on main versus bake: `SidePieces.drawn_in` decides per edge; the share is not visible
  in code (rows 28-31 may be rare outdoors).
- `data/world/rock.bin`, `corridors.bin`, `steps.json`, `sites.json`: no direct GDScript reader found by name (read through
  `bake_folder.gd` / `world_surface.gd` generically or unused); not traced.
- `rooms/lava_pool.gd`, `ice_coat`, `inlay_door`: shader/mesh details not read.
- `rooms/room_ceiling.gd` ceilings and `place_envelope` apron: seen as indoor/cave only; some outdoor "vast places" may show them.
- Per-view counts for models drawn by `object_view.gd` and `object_variety.gd` (many kinds, one function each) not tallied.
- Lights (`OmniLight3D`/`SpotLight3D`) listed as SCREEN? but are not geometry; shadow casters (sun shadows, `TREE_SHADOW_NEAR`,
  the `Shadows_*` layer in `MapFiller`) also depend on instance transforms and would follow a dial.
- `feat/cover-detail` is not landed; sibling branches `feat/cover-look`, `feat/cover-radial`, `feat/cover-stage` exist and were not
  read; row 5 describes only `feat/cover-detail`.
