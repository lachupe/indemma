---
id: "PERF.36"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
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

See [Disposition, 2026-12-16](#disposition-2026-12-16) for current scope, prototype holds
and required verification. Earlier slices below record the implementation history.

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. Follows its parent in PERF.50's order.
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

## Ownership (2026-12-11)

Owned by the perf session, which runs PERF.36 with its own workers (notes: `<storage>/perf/tiles-1210/`).
It holds the folded tickets PERF.89 (props: session 4) and PERF.13 (per-zone model lists: the tile header's model keys);
PERF.23 is answered by it. The user, 2026-12-11, on finding two sessions in the same area: "It seems like there is double work".

### Slice 1 (2026-12-10): the store (branch perf/36-tile-store)

- `TileStore` (src/shared/map/tile_store.gd, `CaveShellFile` renamed and deleted) and `bake/tiles/pack.py`: one magic
  `TIL1`; a tile is sections G (geometry batches by room and material index, a per-room record in its header), I (instance
  rows over a model table), P (placement groups and rows); byte planes + delta, zstd 19 per tile. Format in
  docs/current/bake-steps.md ("The tile store format"); facts row `tiles.store`.
- The cave shell is its first user: its batches are G batches whose material index names `cave|floor` .. `cave|bed`
  (header `materials`); `CaveShellMeshes.batches_of()` reads and decodes a tile on a worker, `meshes_of()` makes its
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

### Slice 7 (2026-12-11): room tiles on the piece store (branch perf/36-tiles-store)
- Steps 8t produce (Godot shards produce only rooms whose stamp differs from `room_tiles.in`; Variant hand-over through
  `paths.handover`, put per chunk of 256), 8tp packed (Dirty, changed tiles only, per-tile K keys), 8te export
  (`room_tiles.bin` RTL1: binary sorted tables, no JSON). Ground and trees (perf/36-trees-bake merged in) are families.
- The game reads a room when the file's code stamp holds, the room's overlay digest is the game's and the player's
  knowledge answers the producer's recorded questions alike (RecordingKnowledge); trees also need the dial stamp.
- Deleted: bake/room_tiles/step.py, rooms.py, RoomSink.to_dump/dump_line, the JSON-lines scratch; forbidden in facts.json.
  Cave shell's TIL1 header: PERF.97.
- Trial (whole map, one shard, scratch store): cold produce 593-759 s, packed 64 s, export 2 s, 27.4 MB; no change: produce
  50-86 s (every room gathered, none produced), packed and export nothing; one room changed: 3 families produced, 1 tile
  packed, 50 s in all. Probe: every stored ground and every dressed room (full and light) read; 213/213 place the stored rows.

### Static prop placement plans (2026-12-15, perf/36-approach-plans)

The user asked to start moving more static props and edges to the bake, alongside the C++ trial.
Agreed the file boundary with Bake reshaping. This slice changes the room tile producer only, leaving
the props_room contract, recipe, queue and step runner alone. PERF.108 covers the separate side index.

Step 8t writes pinned poses and ordered approach and corner candidates into the ground record.
The room stamp includes the actual plan. RoomEmit owns prop.static_slots and uses the shared placement functions. The same functions supply
the runtime fallback for an absent plan or changes to the openings, anchors, reach or random state.
A hit resumes the same random sequence. The view keeps the plan past ground attachment. The cache
keeps its own mesh array slots when RoomSink clears unused material channels on a local copy.

Occupancy, spacing between rooms, player knowledge, final model selection, lights, seeded accents
and node attachment remain live. A wall arrangement can replace a lamp before placement. Do not
count a planned entry as a displayed model. A full static scene cannot be inferred from these slots.

Test machine, current stored map, headless. Of 125 rooms around Bree, 35 yielded plans (38,116
uncompressed bytes). All 45 ordered lists, including 17 lamp entries, matched on-demand positions
and final random state using their actual rule footprints. Twelve sample rooms passed through emission,
Python packing and Godot reading. Probes in `<storage>/perf/room-decode-1215/`, prop-bree2.gd and
prop-bench.gd. In the first microbenchmark 500 ten-position lists took 5.50 ms to generate, 5.27 ms
including decoding stored lists, 1.94 ms reusing already decoded lists. These are tiny costs. Measure
the total bytes, time to visible detail and blocked frames again after the package rebakes room tiles
before extending this representation. PERF.113 covers the tile read itself.

## Current work 2026-12-15

The approach plans through `d28cc872c5` and PERF.108 index through `a9b5ef3028` are on main. Performance retains the holds on `perf/36-props` and `perf/36-props-bake`. Check one room with matching world and native library, then measure detail arrival and blocked frames before extending placement.

### Final prop placement, 2026-12-15

The user wants placement decisions made during the bake, retaining runtime placement for live edits.
Use the store and change detection, parallelize production and minimize work for a small edit. Prefer Python.
Keep the existing Python queue, store transactions and export. Use shared placement math in the existing
headless shards to preserve the editor's random sequence. Check final poses, occupied space, openings,
edit invalidation, picking metadata and the amount of work after one change. The seven laptop bypass
runs reproduced the long draw stall even with props disabled. This change targets routine room work.

Step 8t now saves a selected slot instead of a list of candidates. A prop record has its own stamp and
slot in the existing tile, including rooms without ground. The Python queue handles look changes through
any existing family, or through look-only field history for the first prop in a previously empty room.
It also queues indexed readers. Unknown history and structural changes retain the conservative rebuild.
Step 8tp repacks changed tiles. No alternate Python implementation of placement math is needed.

Supported slots include pins, exact wall and floor anchors, edges, quadrants, corners, approaches and
flat walls. Reuse requires compatible openings, lane constraints, anchors, retained blockers and a usable
spot. Live edits can still search. The view still handles spacing, model fit and seating, ceiling height,
water, hosts, scatter, generated items and interaction nodes. Measure these separately before moving more.

Private test store, two shards, full room producer only, 2026-12-15 (storage/perf/prop-final-1215).
29,875 rooms, 70,981 families, 267.986 s cold. Unchanged 0.204 s, no shard. Replacing a lamp with a
mailbox in the private Bree 117089 input took 6.286 s. One room and four families ran on one shard.
Only the prop payload changed along with input metadata. The next unchanged pass took 0.201 s.
After the edit, 15,391 rooms held 23,345 poses, including 10,329 rooms without ground. A stored
pose is not a measured runtime hit. The full tour, laptop and visual checks remain open.

## Disposition, 2026-12-16

Keep PERF.36 open. Final static slot selection landed in e74c9accb3 with c1700d64ed
and 2711681fec. No package is waiting for the old prop experiments. Keep both held
and out of the landing queue.

- `perf/36-props` at 2ae7064443 is superseded. The instance row experiment did not
  replace the live producer. The per-room batching trial increased node count and cost.
- `perf/36-props-bake` at c568aaa02b is superseded. Retain its dependency findings.
  Its broad timing category included room finishing work. Use the current room store,
  shared slot solver and separate measurements from PERF.112.

The landed pack on the 24-room Bree route used 14 saved slots and 31 search calls
including retries. The lamp in 117089 used the stored approach slot with no search.
All 32 records per pass and holder snapshots matched the same rooms with plans disabled.
Two balanced warm repeats totalled 40.324 ms without plans and 40.027 ms with plans.
This does not demonstrate a speedup. In one first-use sample in 117064, node construction
and dressing occupied 21.836 ms and ordinary slot checks 0.273 ms. Headless results in
`<storage>/perf/quiet-1216/pack.log`. These timings exclude the final frame draw.

Remaining proof covers scene creation and model readiness, memory on eviction, tile
boundaries, edits, picking and visual parity, and a matched laptop tour. Keep live
decisions for state and edits. Evaluate further static families against the tour.
Route the results for independent review against the original acceptance criteria
before proposing closure.

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch perf/36-shell-bake copied 2026-12-16; branch deleted. Slice 6c measurements of 2026-12-11 (the side record that its plan names then landed on main as 678e0d09ab "Index side records in the bake", PERF.117; the numbers are the value):

#### Slice 6c (2026-12-11): the room shell and sides into the bake — measured, nothing to bake as geometry (branch perf/36-shell-bake)
- Tour own time (perf_tour gpu, laptop preset): room.shell about 1.0 s and room.sides about 0.8 s a tour (s6a, s6b runs);
  side_draw 2.2-2.7 s draws side_pieces.bin, which is already baked data.
- Headless, every 10th drawn room (2,997): the four side pieces 1.66 ms a room, raise_walls 0.47, dress 0.18. Of the sides,
  build_side is 0.46 (arches, place fronts, scramble, sea cliffs, choice, rock faces 0.04), exit markers 0.38 (live), the
  rest decisions (cave masonry 0.21, kits, closures, buildings beside, side plans). raise_walls is ceiling outlines looked up
  for the room, its building and the rooms across (0.42) to raise 157 of 11,800 sides.
- The shells hold 4 empty holders and 0.23 code meshes a room: the walls are the bake's side pieces (drawer bake or open for
  11,980 of 11,988 sides). So no G batches: a producer would carry nothing and add a second path beside the wall-group nodes
  that the window's side owners, wall art, chamber fades and raise_walls read. No code moved.
- What the bake can hold for this family is a side record (per side the decided boundary facts, raise target and doorway
  choice, per room the ceiling outline) under the room's input stamp, shared with the props producer (6b reads the same
  facts). Its inputs reach RoomCeiling, RoomDoors, KnownExits' closures, RoomMaterials' kits, BuildingIndex and Discovery's
  buildings drawn; gain up to about 1.3 ms a room if the gather stays cheap. Plan and the cheaper root causes on the way
  (MapLayout.beside 0.33 ms a room, outlines recomputed per neighbour): storage perf/tiles-1210/SESSION6C.md.

## Runtime-built study 2026-12-17 (numbers for the room-tile families)

Source: indemma-knowledge `studies/loading-1216/runtime-built.md` (the user's question, 2026-12-17: "Are there any other parts, that we do not load, preload and fully draw on the main thread? What about all the proceduraly generated models? Can we also prepare them beforehand?"; the standing goal: "I want everything to be loaded before we actually let player in"). Raw runs `<storage>/loading-1216/runtime-built/`; one cold and one warm run of the three-leg tour (halls, Bree 117089, forest 6321), Full, test machine under a bake.
- Per-room geometry cannot all be kept at run time: the census suggests 0.15-0.3 MB of meshes and 60-100 nodes a room, so all 22,838 rooms is about 5-7 GB and two million nodes. It belongs in the room tiles (this ticket) plus the constructed-rooms cache (PERF.129), built around the arrival point before the view shows (PERF.141).
- Families the tiles should carry, by main-thread cost per tour (warm): room shell and ladder 7.3 s (ladder own 3.4 s, scoped shell 1.3 s, bookkeeping 2.6 s; worst 60 ms, 100 ms at spawn); room ground and dressing 2.0 s (forest 1.6 s; one ground mesh a room of 7.5 KB, 2-20 multimeshes; 284 ground meshes in the forest, 2.1 MB; `room.attach` 229 ms at spawn); roofs 87 meshes / 0.3 MB in the forest (small); way objects 34 code meshes / 7 MB; cover and grass 1.8 s (placements); map filler 0.4 s (poses); water 0.07 s.
- Ready ground meshes and dressing multimesh buffers (dressing 2,764 code nodes, 67 unique meshes, 2.1 MB; derived 1,895 nodes, 9.1 MB in the forest), side records and roof meshes are the families to try first; a family whose numbers do not improve stays out, as this ticket already says.
- Before choosing, PERF.140 splits the ladder's unmeasured own time. Related new tickets: PERF.138 (far levels and copies from the Loading step), PERF.139 (prop prefabs), PERF.141 (arrival hold), PERF.142 (land tiles from the bake), PERF.143 (material sharing).

## Rescued 2026-12-22 (Orga)

From branch perf/36-prepared-props @ 5b48425bb5 (Codex, 2026-12-16; one commit, not on main, never reviewed or gated; board requests 11eadae8bb34, 8637b5293301, a50bde0e8b96). It moves distance-mesh clustering (FarLevels) into the Fast rooms native code as an optional mirror, and lets KitWarmer preload the models a room really chose. Headless pairs on 20 models, single runs: 123.0 ms in script against 8.9 ms native in ModelMeshes.leveled, with all 20 level hashes the same; first MapProps.build over 24 rooms 277 ms against 102 ms. Probes: <storage>/perf/prep-1216. Not frame or laptop timings; no visual check. Open: Performance revives it on current main or drops it. The branch stays until then.

## Refresh 2026-12-22

Split since FEAT.664 (the world prepared at start, ADR 0428): this ticket keeps the tile store and its file; how the static parts are handed to the renderer is FEAT.664 slice 5.

## Prepared props branch: what is kept, 2026-12-22

The native half of 5b48425bb5 is revived, the rest of that branch is dropped. Read on main today: FarLevels still clusters in script on the main thread at the first use of each model (ModelMeshes.leveled), GpuReadback included. The branch measured 123.0 ms script and 8.9 ms native over 20 models (longest 21.2 and 1.3 ms), equal level hashes, and the first MapProps.build over 24 Bree rooms 277 and 102 ms (longest 42 and 14 ms): single pairs, headless. That is the first-visit half of jerky walking, beside PERF.188. Dropped: the KitWarmer part, main has its own order of reads since. Order: first the root, keep the importer's own levels where NatureMeshes.centred_by rebuilds a mesh (FEAT.321, Vegetation holds nature_meshes.gd) and count which models still need levels made in play; then the native clustering for those, or their levels made on the prop kit's import (PERF.172). Starts when PERF.168 has left the bench. Not measured on today's main.

## Smaller than thought in play, 2026-12-22

PERF.205's reading of the drawn walk's four logs corrects the note above: making distance levels is at worst 2 to 3 ms a frame in Bree and 8 to 13 ms in the forest; its 1 to 2.7 s fall in Loading. So the native clustering shortens Loading rather than the first visit, and it stands behind PERF.205 and PERF.206.
