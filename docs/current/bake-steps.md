---
status: current
checked: 2026-12-04
---
# The bake, step by step

A plain description of every step of the release bake: what it reads, what it writes, how big a piece it works on,
why it exists and how long it takes. The commands are `bake/release.sh --dry-run`; the details of each stage are in
[the bake pipeline](bake-pipeline.md).

Times are from one full release bake on the test machine, 2026-12-04 (1,935 s in all, 12 cores). They are a picture
of that day, not a promise.

Words used for the size of a piece of work:

- **per room**: one room at a time, no look at others.
- **per side**: one of a room's four edges; looks at the two rooms that share it.
- **per tile**: a square block of cells with a margin round it.
- **per river**: one whole stretch of water, however long.
- **whole map**: one computation over everything; a change anywhere can change the result anywhere.

The map: 30,035 rooms; 20,595 stand on the world's land; 9,440 sit in 1,074 local spaces (caves, houses, towns).
The fine height grid has 8 points a cell, about 52 million points.

## The order

```
found refresh ─► reading facts ─► people ─► bake facts ─► edges
      ─► stage 1: land (story passes, solve, surface, planes)
      ─► ledges, cave shell's rooms, way records        (planned on stage 1's land)
      ─► stage 2: world (notches, planes again, paint, cover, side pieces, cave shell)
      ─► found land ─► manifest ─► verify ─► store push
```

| Step | Seconds | Grain | Cores |
|---|---|---|---|
| found refresh (before the bake) | about 60 | whole map, then per space | 1 |
| reading facts | 6 | per room | 1 |
| people | 1 | per room | 1 |
| bake facts | 23 | whole map layout, then per room | 1 |
| edges | 214 | per side | 1 |
| stage 1: land | 727 | mixed, see below | 1-12 |
| ledges, shell rooms, way records | 25 + 10 + 30 | per face, per room, per way | 1 |
| stage 2: world | 753 | mixed, see below | 1-12 |
| found land | 25 | per space | 1 |
| room tiles | 29 | per room | 3 |
| manifest, verify, push | 6 + 53 + 34 | whole files | 1 |

## Found refresh

- **Reads:** the map, the overlays, the layout code.
- **Writes:** `data/overlays/found.json`: where each local space sits and the `bake` section the world bake reads.
- **How:** lays the whole map out as the game does, then explains every difference from the stored answer by a hand
  entry. One Godot, one thread.
- **Why:** MMapper gives one cell per room. Caves, houses and towns need real places, decided once so that the bake
  and the game agree.
- **Intended rule:** found.json holds nothing that depends on the baked land; placement on the land is `found land`,
  after the bake. On 2026-12-04 this did not yet hold for `bake.levels[].offset` (it includes the baked relief at the
  space's front room) and the portal spots: they change after a bake with no map edit.

## Reading facts

- **Reads:** the map, the rooms' text readings. **Writes:** `data/world/reading_facts.json` (about 68,000 facts).
- **How:** per room, turns words ("the path rises north", "a peak") into small facts. Looks only across an exit.
- **Why:** the height solve needs numbers, the map has words. **Time:** 6 s.

## People

- **Reads:** the map, regions, place culture, readings. **Writes:** `people.json`: who built each room.
- **How:** per room, a lookup. No neighbours. **Time:** 1 s.
- **Why:** doors, walls and houses differ by people; one answer for every later step.

## Rooms layout (3l)

- **Reads:** the map, the shipped overlay layers, found.json, people, the props pieces. **Writes:** the `layout_*` pieces (each
  room's frame, cell, rect and floor; spaces, stairs, storeys, land, elevation) and `front_stairs.json`.
- **How:** in Python (`bake/layout_rooms/transform_layout_rooms.py` over `bake/layout_py`): reads every layer and stops on the
  first entry the game would refuse (`overlay_check.py`, OverlaySchema's checks), lays out spaces, heights and paths, then emits.
  A room's look fields (path course, boundaries, props) come through its terrain, region and own patch, one resolver
  (`room_facts/overlay.py` Inheritance) for the bridges, the decks and the paths. **Time:** about 60 s.
- **Why:** every later room step reads where a room stands from these pieces, not from a layout of its own.

## Bake facts

- **Reads:** the map, overlays, found.json, people. **Writes:** the settle input (natural places, house floors,
  decks, bridges, deathtraps of the land rooms) and the census (each room's frame, cell and rectangle).
- **How:** one whole-map layout in Godot with the story off, then per-room lists. **Time:** 23 s.
- **Why:** the Python bake cannot run the game's layout code; Godot writes down what the layout decided.

## Edges

- **Reads:** the map, overlays, people, the layout. No land. **Writes:** `edges.json.gz`: about 75,000 edges and
  5,800 doors.
- **How:** per side: what stands on it (closed, open, opening, door, way up or down), by which rule, with its wall
  kit and door model. Looks at the two rooms of the side. One GDScript thread. **Time:** 214 s.
- **Why:** the land, the side pieces, the cave shell and the game must agree on every side. Deciding it once removed
  "a wall in the bake, an opening in the game".
- **Rooms mode:** `--rooms=ID,ID` bakes only the sides of those rooms into a patch.

## Stage 1: the land without ledges

One `tools/world_bake.py` run. It runs its first stages three times: two story trial passes, then the real pass.

### Read and fit

- **Reads:** the recipe, the map, found.json's `bake`, Arda's height data. **Writes:** the rooms in memory, and the
  warp that bends Arda onto MUME's cells (kept in a cache).
- **Grain:** per room; the warp is whole map. **Time:** under 1 s on a cache hit.
- **Why:** the land's large shapes come from Tolkien's map bent to MUME's grid.

### Solve (room heights and the story)

- **Reads:** rooms, exits, reading facts, the knowledge layer, the hand's height statements.
- **Writes:** one floor height per land room; the story (ways up and down, storeys).
- **How:** one whole-map solve: each room is pulled toward the prior and toward what its exits say; then the
  story's rules as inequalities. One core. **Time:** 38 s.
- **Reach:** whole map in principle; measured, an edit moves floors within about 6 cells.
- **Why:** rooms have no heights in MUME. Here "the path climbs" and "a cliff to the east" become numbers that agree.

### Story trial passes

- **What:** read, fit, solve, land and the stamp run twice with the surface off. Each pass writes only floor shifts
  for the next. **Time:** 62 + 65 s, one core. Kept in a cache when nothing they read changed.
- **Why:** rivers and decks move floors after the solve, and moved floors change the solve. Three rounds settle it.

### Land (coarse)

- **Writes:** the coarse land (2 texels a cell), ground colours and land classes. **Grain:** per area and texel.
  **Time:** 12 s. **Why:** the ground between and around the rooms, before detail.

### Fine field: stamp, surface, water

- **Reads:** floors, settle input, edges, hand floors. **Writes:** the fine height grid, cuts, plates, the water.
- **How:**
  - coarse bodies: hills behind closed edges (6 s);
  - stamp: each room flat on the fine grid (16 s, per room);
  - surface: plates, corridors and cuts become constraints; about 890 tiles of 8 cells (4 of overlap, a smooth wandering blend: ADR 0261) are solved in parallel
    (12 processes) and leave as land blocks of 8 x 8 cells on the 1/1024 grid; then borders, rivers and water (per river), crags and blades over the whole grid (100 s);
  - side compose: the plan of what stands on each closed edge (14 s, per side).
- **Reach:** a tile reads its margin; water reads its whole river.
- **Time:** 142 s. **Why:** the land the player walks on: smooth between rooms, flat on plates, cut at cliffs.

### Write

- **Writes:** `height_fine.bin`, `height.bin`, `heights.json`, `ground.bin`, `classes.bin`, the surface files,
  `world.json`. Whole files. **Time:** 12 s.

### Planes and faces

- **Reads:** the written world, side facts, land features, massifs, word cliffs, edges.
- **Writes:** the world's files again with cliffs, banks, beds and cave mouths; `faces.bin`, `water_sheet.bin`,
  `sea_mask.bin`, `side_kinds.json`, `mouth_seats.json`.
- **How:**
  - room planes: one solve over all rooms (21 s, whole map, one core);
  - tiles of 16 cells in 9 colours (ADR 0322), each solved on the land the tiles of earlier colours near it left, in up to BAKE_JOBS processes;
  - massifs and word cliffs (10 s);
  - the join: steps between waters, pits filled, door thresholds, banks, valleys, side land, cave mouths, decks
    (124 s, one core, over the whole grid);
  - face kinds and closing (14 s).
- **Reach:** a tile reads 10 cells round it (`planes_faces.READ_CELLS`, its window 3); faces, banks and steps reach a few cells.
- **Time:** 311 s. **Why:** the surface is smooth; this stage makes it match the descriptions: a cliff where the
  text says cliff, a bank at the river, no pit that would hold water.

## Ledges, the cave shell's rooms, way records

- **Ledges** (Godot, 25 s): per steep face with a way, a zigzag path planned on stage 1's land. Writes `ledges.json`.
- **Shell rooms** (Python, 10 s): per room, whether the cave shell draws it.
- **Way records** (Godot, 30 s): per way (door, arch, ford, stairs, hole), its kind and its spot on the room's plate.
  Writes `ways.json.gz`.
- **Why:** these need real land to be planned on, and the game must put them where the bake did.

## Stage 2: the world with ledges

Starts from stage 1's kept land. Reads the surface back, cuts a notch under each ledge, writes, and runs the planes
stage again (264 s). Then the steps only stage 2 runs:

- **Paint** (24 s, per tile, parallel): which ground is path, plate, worn or wet. `paint.bin`, `paint_ways.bin`.
- **Cover, roads, desolation** (15 s, per room with a look at neighbours): what grows or lies on each room.
- **Side pieces** (about 150 s, per side, parallel): the wall modules, rocks and hedges along each side, on the land
  under it. `side_pieces.bin`, about 550,000 pieces.
- **Cave shell** (191 s, per space, 12 processes): the caves' meshes. `cave_shell.bin`, a tile store (below). Reads no
  land. Tasks are kept in a store by content.
- **The tile store format** (PERF.36, `bake/tiles/pack.py` writes, `TileStore` reads; facts row `tiles.store`): magic
  `TIL1`, u32 length of a JSON header, the header (`tile` units, `materials` keys, per frame and storey the tile cells as
  [offset, packed, raw]; the cave shell adds its rooms, doors, halls, formations, secrets and fields), then the blocks,
  each zstd 19 on its own. A tile is a run of sections, each u8 tag and u32 length: **G** geometry (u32 record count, per
  record u16 room, u32 length, JSON: the room's batches' records in order, each its part and the material's per-room
  parameters, place and visibility; then batches: u16 room (0xFFFF the whole tile), u16 material index, u8 layer bytes,
  u8 flags (1: uvs, 2: uv2), u32 points, u32 indices, 3 x i32 base in 1/64 unit, [2 x i32 uv base], [2 x i32 uv2 base],
  then delta-coded byte planes: x, y, z (u16), octahedral normal (2 bytes), tone (3 bytes, 128 a 1.0), the layer bytes,
  [u, v (u16, 1/4096)], [u2, v2 (u16, 1/1024)], indices (u16)); **I** instance rows (u32 rows, 3 x i32 base; planes of room, model key index,
  position u16 x3, turn 4 bytes (yaw u16, or a quaternion 4 x i8 with flag 1), scale u16 x3 (log2 x 4096 + 32768),
  colour 3 bytes, flags (1 tilted, 2 behaves, 4 pick target, 8 shadow)); **P** placement rows (u32 groups of u16 room,
  kind, own, extra; u32 rows, 3 x i32 base; planes of position u16 x3, yaw u8, scale u8 (log2 x 32 + 128), colour 3 bytes,
  class u8, rank u16, start u8 (255 a 1.0)). The cave shell's tiles hold G only; its formations and fields stay blocks of
  their own in the same file. A worker reads and unpacks a tile (`CaveShellDraw.batches_of()`); its meshes are made on
  the main thread (`meshes_of()`): the headless dummy renderer is not safe for meshes made on workers (PERF.36 slice 1).
- **The room tiles** (`room_tiles.bin`, PERF.36; facts row `room.static_geometry`): RTL1, binary sorted tables then the
  tiles' zstd blocks (`bake/tiles/pack.py write_rooms_file()`, read by `TileStore.read_rooms()`): a string table, the stamps
  (each producer script's sha256 and the distance dial's), tiles sorted by (frame, storey, tx, ty) with offset and sizes,
  rooms sorted by id (tile row, index in the tile, families: ground, trees full, trees light; 8 bytes of the room's overlay
  digest; its questions), and the questions (way unknown, way shown, sees room: the answer the bake's knowledge gave). A
  tile holds a **K** section (its own material and placement kind keys), G (each room's record: Variant bytes, one slot a
  family) and P (the trees). `RoomTiles.usable_row()` reads a room when the code stamp holds, its overlay digest is the
  game's and the player's knowledge answers its questions alike.
- **Why two stages:** the ledges are planned on the finished land of stage 1, and their notches change that land.

## Found land

- **Reads:** the new world, found.json. **Writes:** `found_land.json`: each space's exact seat on the new land.
- **How:** per space, a search on the land under it. One Godot. **Time:** 25 s.
- **Why:** placement that depends on the land is an output of the bake, never an input of the next one.

## Room tiles

Three steps, one owner each (PERF.36 session 7, the piece store):
- **8t produce** (`python3 -m bake.room_tiles.produce WORLD --map=MAP`): headless shards (`bake/room_tiles/produce.gd`,
  `RoomEmit`) read the release's baked world as the game does (BakedWorld) and gather every drawn room's ground and trees
  inputs; a room family is produced only when its stamp differs from its `room_tiles.in` piece (or the producer's code
  changed). Hand-over through `paths.handover("room_tiles")` (Variant bytes, chunks of 256 rooms put as they come: a kill
  loses at most the chunks in flight). **Writes:** pieces `room_tiles.in` (`<room>|<family>`: stamp, code, frame, storey,
  cell, overlay digest, questions), `room_tiles.ground` (`<room>`), `room_tiles.trees` (`<room>|<kit>`), `room_tiles.file`.
- **8tp packed** (`python3 -m bake.room_tiles.packed`): a Dirty over those kinds; redoes only the tiles holding a changed room
  (and a moved room's old tile). **Writes:** `room_tiles.tile` (`<frame>|<storey>|<tx>,<ty>`), `room_tiles.tile_of`.
- **8te export** (`python3 -m bake.room_tiles.export WORLD`): `room_tiles.bin` from the pieces; nothing written when the
  pieces' digest and the file are as recorded (`room_tiles.export`).
- **Why:** the game reads a room's ground and trees instead of making them; a room the player knows otherwise, or whose
  overlay entry changed, is made by the producer as before.

## Manifest, verify, store push

- **Manifest** (6 s): `manifest.json`: the sha256 of every input, code file and output.
- **Verify** (53 s): reads every output back as the game will and checks sums, flat floors, doors, ledges, pits.
  Only a verified world is published.
- **Push** (34 s): the world pack goes to the store.

## How a bake knows what to redo

- `bake/needs.py` compares the bake's manifest with the tree and names the steps a change wakes (NEEDS BAKE).
- Every step runs in every release and replays from the piece store what its inputs did not move; nothing is kept between releases.
- `bake/reach.py` names the rooms a change reaches where the input is read room by room; `bake/shared/touched.py` turns
  moved floors into the tiles to solve again. Code changes are not bounded.
- Intended rule for every input of the bake: no number taken from a previous bake's land, so that a bake is a
  function of the map, the hand layers and the code. Known exceptions on 2026-12-04: the settle input's `land`,
  found.json's `bake.levels[].offset` and portal spots, the desolation record the coarse bodies read.
