---
id: "PERF.36"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
stage: "gate"
branch: "perf/36-trees"
---

# PERF.36 — Baked room geometry as streamed tiles: one tile store and loader for caves, rooms and interiors
Depends on: PERF.1 (the load test tour). Starts from FEAT.212 (the cave shell, branch poc/cave-shell-v2).
## Goal and scope

Geometry of rooms that never moves is made once by the bake, stored in compressed tiles, and loaded round the player on
worker threads. Stepping into a room then builds no walls, floors or ceilings on the main thread, and what is far from
the player takes no memory. One format, one loader and one owner for every kind of room, not a private copy per system.

The cave shell (FEAT.212) is the first user and the proof. This ticket lifts its file format and loader into a shared
store, then moves other room geometry onto it, one kind at a time, each kept only if the tour shows a gain.

Candidates, to be ordered by the tour's numbers:

- Cave interiors and their dressing (room.dressing, the largest main-thread item in PERF.34's findings).
- Indoor rooms and instances: floors, walls, ceilings (room.build, room.sides).
- Roofs and ceilings that stay code-made until PERF.28 replaces them.
- Side pieces (`side_pieces.bin`): already baked and tiled, but a frame is unpacked whole. They keep MultiMesh copies;
  only their reading moves to per-tile blocks.

Stays live, outside the store: doors and anything with a state, trees (seasons), discoveries, figures, and rooms edited
since the last bake, which are drawn by today's path until the next bake.

## Acceptance

- One tile format and one loader; a system that moves onto them deletes its old drawing path in the same change.
- Per tour view, with and without: main-thread ms of a room step, worst frame, draw calls, nodes, memory, GPU ms.
- A kind of room whose numbers do not improve does not move, and the ticket records that.
- Pictures equal before and after, with no visible gap while a tile loads and no crack at a tile edge.
- A world without the store draws as it does today, until the wave that replaces the old path.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; captures of each
moved kind; quick gate.

## Decisions and evidence

The user, 2026-11-23, on the cave shell's streaming and batching: "Will streaming and batching be used for other rooms?
Perf ticket? We should!"

What the cave shell's pilot measured (Old Orc Caves and the dragon's cavern, 69 rooms, 178,486 triangles, arch):

- File: 4,499 KB raw, 298 KB packed, about 4.3 KB a room. Header 5 KB, the only part kept in memory while idle.
- Format: tiles of 128 units, each zstd-packed on its own; positions in 1/64 unit so neighbouring tiles share exact
  points; octahedral normals; delta-coded byte planes.
- Batches: up to 5 a tile, one per look; the map camera draws at most 3.
- Load: worst tile 15.9 ms on a worker, 1.4 ms of mesh creation on the main thread.
- Not measured yet: the tour, draw calls in play, a walk across tile edges, release of a left cave, a visible gap on entry.

Relations, so that nothing is done twice: PERF.23 merges geometry per area for release and adds the far version, and
should write into this store rather than a second format. PERF.14 moves room building off the main thread; this removes
the build for what is baked. PERF.20 and PERF.16 count nodes and batches; a tile is two nodes today and could become
rendering-server instances. PERF.22 can take its occluders from the same tiles. PERF.10 and PERF.13 stream models, not
this geometry. PERF.28 and the other model tickets replace code-made pieces: a piece they replace is not moved here.

Open design calls, for a Fable adviser (PERF.34): tile size per kind of room; merged meshes against placed copies for
repeated pieces; how a room edited since the bake hides its baked tile geometry.

The user's answers to the 2026-12-10 design (storage perf/tiles-1210/DESIGN.md section 8, verbatim):
1. Download size: "download for the users? I'd say yes. is that archived size?" Accepted. The figures are packed sizes
   (zstd 19 per tile, as stored in the pack and downloaded); a generic archive gains little on top.
2. Extra trees: "yes, what matters is final look, not exact spots. Possibly leaving the player area open is one
   requirement". Accepted, with a requirement: placement keeps the player's area open (no tree or extra on the walking
   area, ways, exits and doors of a room, at any preset); the placement rows are filtered by it in the bake.
3. Laptop round D: "Ok": the next laptop round runs from main.

## Handoff / resume

Updated: 2026-11-23
Commit: ticket only; the pilot's code is on poc/cave-shell-v2
Implemented: the format and loader for the cave shell only (FEAT.212)
Validation: pilot captures and timings above; no tour
Next action: finish the cave shell's tour numbers, then choose the first other kind of room from the tour
Blockers / unverified: PERF.1 tour numbers; the cave shell is not landed

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. Follows its parent in PERF.50's order.
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### Slice 1 (2026-12-10): the store (branch perf/36-tile-store)

- `TileStore` (src/shared/map/tile_store.gd, `CaveShellFile` renamed and deleted) and `bake/tiles/pack.py`: one magic
  `TIL1`; a tile is sections G (geometry batches by room and material index, a per-room record in its header), I (instance
  rows over a model table), P (placement groups and rows); byte planes + delta, zstd 19 per tile. Format in
  docs/current/bake-steps.md ("The tile store format"); facts row `tiles.store`.
- The cave shell is its first user: its batches are G batches whose material index names `cave|floor` .. `cave|bed`
  (header `materials`); `CaveShellDraw.batches_of()` reads and decodes a tile on a worker, `meshes_of()` makes its
  meshes on the main thread, as before. Its formations and fields stay blocks of their own in the same file.
- File decision: `cave_shell.bin` stays its own file with the same magic and reader; room tiles (session 5) get their own
  file (two bake steps, each replayed alone; one format either way).
- Proof without a bake: today's CSH7 file converted to TIL1 (storage perf/tiles-1210/s1): every tile and secret patch
  decodes bit-equal, 49.0 MB against 50.1 MB; ground_items_ground_smoke ok on it. Needs the package's bake (NEEDS BAKE:
  until then the shipped CSH7 file is no store and the caves draw no shell).
- Meshes on workers (the design's smoke): 24 tiles' ArrayMeshes made in a WorkerThreadPool group and drawn, 0 errors on
  Forward+, Mobile and Compatibility (the test machine's GPU through headless_gpu_run; the laptop's Mesa not run). On the
  headless dummy renderer the same races on its RID owner ("Initializing already initialized RID", a crash at exit), and
  every headless test draws caves: so mesh creation stays the one main-thread piece (as the design allows), until a
  session decides it per renderer. The probe: storage perf/tiles-1210/s1/tile_mesh_worker_smoke.gd.
- Notes: storage perf/tiles-1210/SESSION1.md.

### Slice 2 (2026-12-10): trees, part 1 — the player area and the prefix rule (branch perf/36-trees)

- The user's requirement (design section 8: "Possibly leaving the player area open is one requirement"; low plants: "2 yea")
  is one rule, `ActiveArea.allows()`, facts row `dressing.player_area`, ADR 0315: nothing over 0.3 on a room's walking area
  or its ways and doors at any preset and rank; grass and flowers up to 0.3 never on a way, a thinned share on the area.
- Deleted: the edge bypass of `TerrainDressing.stand_tall()` (a dark wood's and a canopy wood's trunks), `CanopyWood.stand_named`'s
  append past the rule, the far-rank exception (`DistanceDial.area_start`, `ActiveArea.core()`, `keeps_clear_tree()`).
  Forbids in the facts row stop them coming back. Density holds: an extra's dart is drawn off the area and ways, a canopy
  wood counts only the trees that stood, the named tree takes its next place.
- The prefix rule at run time: `DialRanks.extras` places every class's extras once for `DistanceDial.RICHEST` and a preset shows
  the first N by rank (its budget), starts from the rank within N; each class seeded on its own. Tests: active_area_smoke
  (every rank), distance_dial_smoke `extras_are_a_prefix`, detail_curve_smoke (no preset above the richest).
- Not in this slice (next session, plan in storage perf/tiles-1210/SESSION2.md "Next"): DressingPlan in src/shared, rows as
  P data, 2b buffers from rows, runtime placement deleted, the producer on workers.
- Measured (every 4th outdoor world room, 4,807 rooms, tier far, rows whose point is on the area / a way): extra trees
  2,557 / 846 -> 0 / 0; other extras over 0.3: 22,497 / 19,004 -> 0 / 0; low extras 20,036 / 18,253 -> 3 / 0; own low
  1,272 / 1,087 -> 586 / 0; own trunks on ways -> 0 (193 hung crowns overhead stay, by design). Row counts held (extra trees
  10,681 -> 11,506; Balanced 7,481 -> 7,239). Tour (laptop preset, gpu, warm): no change beyond the noise, as expected (no
  extras on that preset).

### Slice 2b (2026-12-11): trees, part 2 — rows planned on the worker, buffers on the main thread (branch perf/36-dressing-plan)

- `DressingPlan.of()` (src/runtime/rooms/dressing_plan.gd, facts row `room.dressing_rows`) makes a room's rows per kind: own pieces,
  then the extra ranks placed once for the richest preset, keep-outs, the ground under each piece, colour, class, rank and start
  (the P section's fields; P gains a `rise` byte and a wider scale range). Inputs: `RoomDressingFacts`, a plain record taken on
  the main thread when placement ends (SideDressing's state is an object it holds; DressingKeepOuts is a value; the land through
  GroundHeight.frozen()).
- `DressingJob` (a PlanJob): computed on RoomPlans' worker for a room the ladder builds in steps (at once otherwise); laid on the
  main thread as one MultiMesh a kind with `multimesh.buffer` (own + the preset's prefix), BatchPoses.keep_rows, then the closers.
- Deleted: DialRanks.extras, TerrainDressing.settle_on_ground and lay_groups, PiecePlacer.customs_of, SideDressing's static
  forwarders; dress.lay.keep / .settle / .fill. Forbids in `room.dressing_rows` stop them coming back.
- Round trip: tests/dressing_rows_smoke.gd plans a made-up map's rooms on the worker and the main thread (same buffers), checks the
  laid batches are the rows, and packs the real rows with bake/tiles/pack.py and reads them back through TileStore.
- Not in this slice: placement itself (dress.plan) still runs on the main thread reading the view; DressingPlan and its record move to
  src/shared with NatureKit's numbers. Plan: storage perf/tiles-1210/SESSION2B.md "Next".

### Slice 3 (2026-12-11): static geometry, first family the room ground (branch perf/36-static-geometry)

- The room producer writes data, not nodes: `RoomSink` (src/shared/rooms/room_sink.gd: batches of a material key, mesh
  arrays and a record of the material's per-room parameters, place and visibility; `dump_line()` the bake's raw record).
  `RoomAttach` (src/runtime/rooms/room_attach.gd) is the one drawing path, the same for a sink read from the store
  (`RoomTiles.sink_of()`, room_tiles.bin through `TileStore`) and one the producer made just now (no file yet: every room).
- First family moved whole: the room's ground (TerrainSurface). `GroundProducer` (src/shared/rooms/ground_producer.gd)
  makes flat rectangles or relief arrays (relief_arrays/raise_shade moved from MapTerrain; relief_lines stays RoomRelief's) under
  the keys `ground|land`, `ground|cliff`, `ground|water`; the shader's per-room uniforms are the batch's record, made
  into a material by `RoomAttach.KEYED_SHADERS` and `MaterialLibrary.of_shader(shader, params)`. `MapTerrain.lay_floor` keeps the ground facts and the
  producer's input; its two node makers and its material making are deleted. Relief still computed on workers (FloorJob). The three scripts sit in src/runtime/rooms while only the game uses them
  (tests/test_bake_runtime_separate.py: src/shared holds only what both sides use, draws and decides nothing); session 5's
  bake step moves them to src/shared with their reasons.
- Format: G batches gain a UV2 plane (flag 2, 1/1024; the ground's shades); `bake/tiles/rooms.py` packs producer dumps into
  tiles of 8 x 8 cells of one frame and storey, header `rooms` {id: [frame, storey, tile, index]}. The bake step that
  writes the file stays session 5.
- Proof: tests/room_tiles_map_smoke.gd, 12 real rooms (land, land+relief, water, water+relief, hidden sheets): the
  producer's ground dumped, packed by Python, read back and attached equals the producer's own (points within 1/64,
  normals, triangles, shades, shader and parameters, place, visibility, height grid); tests/room_tiles_smoke.gd the same
  on made-up rooms (fast); tests/test_room_tiles.py. Facts row `room.static_geometry`.
- Found: `RoomFaces.cliff_facts()` is a stub returning no cliff, so `ground|cliff` (terrain_cliff.gdshader) is never
  drawn: no real room of the map makes it. Left as it was (not this slice's decision).
- Notes: storage perf/tiles-1210/SESSION3.md.
- Tour (laptop preset, gpu, the test machine, a base worktree at the merge point vs the branch, two runs each): the runs
  are noisier than the change (base 1 vs base 2: walk fps 25.5 / 20.3, held median 20.4 / 28.0 ms; branch 1 vs 2:
  19.1 / 30.9, 30.6 / 14.5 ms). Ground cost before (room.ground) 464 against room.attach 531 after, same order: this
  slice moves the ground to data, it does not make it cheaper yet. The win comes when the bake writes room_tiles.bin
  (session 5) and more families (sides, skirts, lids) move. Nodes per room unchanged (one TerrainSurface).

### Slice 5 (2026-12-11): the room tiles bake step (branch perf/36-bake-step)
- The ground's producer and its inputs live in src/shared: RoomFloor (src/shared/rooms/room_floor.gd, what
  MapTerrain.lay_floor gathered), RoadLines, KnownWays (roads and side facts out of KnownExits), WayKnowledge (the
  Discovery-off answers; DiscoveryPolicy extends it), ImportedPieces, BakedWorld (the game's baked-map read stages,
  shared by BakedMapLoad and the step), and the moved BakedRooms, RoomAnchors, SpaceFloor, SeaRead, LandClasses,
  FrameLandFile, RectCut, RoomGroundFacts, RoomSink, GroundProducer. The step reaches no src/runtime script.
- The step: `python3 -m bake.room_tiles.step WORLD --map=MAP` (bake/room_tiles/, ADR 0314), release step 8t after 8x:
  headless shards (produce.gd) read WORLD's baked map through BakedWorld and run RoomFloor/GroundProducer with
  WayKnowledge for every drawn room; rooms.py packs room_tiles.bin. Manifest GODOT_CODE/STEP_CODE/OUTPUTS rows.
- Freshness: each room's input stamp (sha256 of the producer's key and input) and the header's code stamp (sha256 of
  each script in GroundProducer's reach); RoomTiles.sink_of() reads a room only while both match the game's own, else
  the producer runs (a player's secret exits, unvisited arms, overlay edits, code edits).
- Deleted: RoomBake, tools/bake_rooms.gd, RoomPlans.bake, MapTerrain.lay_floor and its water helpers,
  KnownExits.roads/side_facts, the never-drawn ground|cliff key. Forbid in facts row room.static_geometry.
- Trial (whole map, test machine): 11,261 rooms, 4.1 MB, 29 s; the game's boot reads all 11,261 from the store.
  Tours before/after are within noise: the ground alone gains nothing a player feels (~0.3 ms a room).
- Notes: storage perf/tiles-1210/SESSION5.md. Next: trees' placement to src/shared, P rows in the step, sides;
  then TileStream and relocation.

### Slice 4 (2026-12-11): props, part 1 — prop rows and the props split (branch perf/36-props)

- `PropRows.of()` (src/runtime/rooms/prop_rows.gd, facts row `room.prop_rows`): the I rows of a room's props, one per model piece
  (model key set where MapProps makes the piece, the pose in the room as a turn and a size per axis, the tint, BEHAVES for a piece
  under a fire, a bob or a built shape). TileStore reads the header's model key table. tests/prop_rows_smoke.gd (map tier) builds
  six real rooms with their props: every model piece a row, no pose with shear, the rows packed by bake/tiles/pack.py and read
  back through TileStore.
- Sub-scope `props.nodes` (MapProps.place(): holder, piece nodes, ground, extent, PropDetail) so a tour splits room.props into
  node building and decisions. Headless warm (Bree, 161 rooms): 2.38 ms a room, about 60 % decisions, 40 % nodes; cold 21 ms a
  room (first-met models).
- Tried and taken out (b9ed9a6b7d): plain pieces as per-room MultiMeshes. A room's plain pieces almost never repeat with the
  same mesh, material and reach, so nodes did not fall (2,827 -> 2,869) and the build got slower (4.28 ms a room). Pieces that
  are no node at all (RenderingServer instances, or batches across a tile) need every walker of drawn geometry taught once.
- Not in this slice: placement on the worker, pieces without nodes, per-instance swap of a late model, cover clutter's loop on its
  worker. Plan and numbers: storage perf/tiles-1210/SESSION4.md "Next".

### Slice 6b (2026-12-11): props into the bake — measured, blocked on the families props read (branch perf/36-props-bake)

- Branch = perf/36-bake-step + perf/36-props (merge; facts.json, where-things-are-decided.md and this file: both sides kept).
- Measured (perf_tour gpu, laptop preset, Forward+, the test machine, two runs): room.props' own time 3,255 / 2,994 ms a tour,
  props.nodes 1,737 / 1,640 ms: about 65 % decisions (with the props rung's finish pieces) and 35 % node building. Headless
  warm (slice 4) said 60 / 40. So the bake would save the larger half; nodes need no plan yet.
- Not moved: MapProps' decisions read, and partly write, families that are not data the bake reaches yet: the trees'
  batches (PropSlots.occupied reads them, clear_scatter rewrites their poses, arrange removes the pillar batches,
  DialRanks.thin/mark_landmark), the town's Frontage/TownProps nodes, RoomCliffs, the sides (RoomSides.walled, the view's
  open/wide/boundary/wall-group/kit fields, KnownExits.closure_on, SidePieces), RoomCeiling.height_over and the eaves, the
  ground through the view (Placement.under_ground, GroundField), and the extents of the holders they have just built
  (mounted, top_slot, under_eaves, reach_ceiling, seat). map_props.gd reaches 279 src/runtime scripts.
- Order for the props producer (each one session): (1) after the trees' DressingSite and rows (slice 6a): decide() into a
  PropPlan (holders, pieces with model keys and poses, fates) and lay() from it, extents from the shared NatureKit numbers
  (6a moves them) and a rule per procedural piece, tree rows struck instead of batch poses rewritten; (2) a PropsSite record
  for the sides, ceiling, town and cliff footprints and the frozen ground, decide() and the Prop* helpers to src/shared/rooms;
  (3) the step's props family: I rows with the room's input stamp, RoomTiles' reader, the runtime decide path deleted and
  forbidden. GemStand decides nothing (the bake's socket rows); ZoneDressing.lay becomes a transform on the rows.
- Notes: storage perf/tiles-1210/SESSION6B.md.
