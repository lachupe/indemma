---
id: "FEAT.664"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "93254969d9 2026-12-18"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.664 — Rooms as baked chunks: every room's static parts made once (bake or Loading), kept in RAM, a ring handed to the renderer; nothing about rooms built on the main thread in play
## Goal and scope

Request (the user, 2026-12-17, in order): "I'd say we build all rooms and keep them, fully ... We start in the room where
the user logs in and keep drawing. But preferably the user waits until we are fully ready ... Instances up to 400 rooms
are one mesh. World zones are one mesh. I mean as long as it fits" / "keep them in memory, but swap in for rendering in
advance" / "Implement it in the simpliest way, but without breaking any bake rules - per-edit should be possible and
cheap! change detection, no unnecessary fan out etc" / "Laptop has 32Gb, throw in more preloads" (video memory limit
ignored for now). After a laptop run the same night: "Basically it was lagging a lot, still. Took some 10-20 seconds
untol every detail loaded. Froze quite a bit" / "I feel like we talk about this and talk about this, then implement
something litte and it never fully works" / on rooms as chunks: "Well, yes? Can we do it?".
Outcome: FEAT.655 did this for the side tiles; this ticket does it for the rooms. Every room's drawn static parts are
made once (the bake for what needs no model, the Loading step for the rest, on workers or in small slices), kept in RAM
for the session, and only a ring round and ahead of the player is handed to the renderer. A thin live layer stays nodes
for the window (door leaves and way covers, way fills, lamps and mouth lights, exit labels and arrows, fade twins,
figures, particles, item state), built from ready parts. During play neither walking nor a relocation builds anything
about rooms on the main thread, and the view opens complete at start and after a relocation.
Exclusions: cover and grass clutter, the map filler, ring-0 land, water reaches and the instance surround stay streamed
round the focus (outside rooms; Fable's design section 5); models' far levels (PERF.138, PERF.128); shared materials
(PERF.143) and the zone map (PERF.142) stay their own tickets.
Folds in: PERF.139 (prop prefabs) as slice 4, PERF.140 (ladder scopes) as slice 3's first measurement, PERF.141
(relocation holds for the arrival ring) as slice 5; those three records are marked superseded by this ticket. PERF.137
(side tiles before the view shows) is FEAT.655's ring and fill. PERF.148's ViewHold and facts row `view.arrival_hold`
(perf/room-build-1217), if landed first, is the relocation hold slice 5 reuses.
Depends on: FEAT.655 (side tiles as chunks: the ring, the fill pattern, ADR 0415).
Constraints: ADR 0428 (this ticket's design, extends ADR 0415 to rooms); ADR 0328 (Python transformers, pieces in the
store, binary exporters at the end; the 8t Godot shards stay a migrating step); ADR 0239 (an edit builds only what it
reaches); ADR 0140 (workers do not bake); ADR 0404 item 6 (Play opens when the start room is final); the architecture
split (the bake never references `src/runtime`). Probe conditions (`<storage>/world-chunks-1217/notes.md`): never merge
unique meshes (the ground and palette shaders read `MODEL_MATRIX`), chunks about 1 MB at most, uploads charged by bytes
and time, storey from the room, per-piece visibility ranges kept.

Fact and owner: new: `room_chunks.ready` (the RAM level of room tiles and the meshes made from them), owner `RoomFill`
(`src/runtime/rooms/room_fill.gd`); the rows stay 8t's (`room_tiles.bin`).

## Acceptance

- No room build on the main thread in play: on the perf tour (halls from room 1, relocation to Bree 117089 and 20 steps,
  relocation to forest 6321 and 12 steps) the main-thread own time of `room.ground`, `room.attach`, `room.dressing`,
  `room.sides`, `room.tail`, `room.shell`, `props.*`, `fill.ladder` and `fill.ahead` after Play is 0 ms for rooms the bake
  holds (today 9-10 s in the forest leg alone).
- The relocation view opens complete: on arrival at 117089 and 6321 the first shown frame holds every room of the
  arrival ring at its final rung, with no stand-in, no missing side tile and no pending room.
- Worst frame while walking Bree 117089, the forest 6321 and over a relocation: no frame over 33 ms on the test machine
  (Full, warm) names a room family; numbers before and after are in the ticket.
- Handing a chunk to the renderer costs under 2 ms on the main thread (p90 and worst reported), charged by bytes and time.
- Pictures at 117089, 6321 and a cave or indoor place (Kizdin's halls, room 1), off screen, same camera: they differ from
  main by no more than the run-to-run noise floor of the same build, measured in the same session.
- A one-room edit on a scratch copy of the piece store re-computes only that room's rows and re-packs only its tiles;
  an unchanged replay computes and writes nothing.
- A discovery (a room seen, a secret found) rebuilds nothing on the main thread: a piece whose ask changed is masked, or
  its room's rows are produced again on a worker and swapped in.
- RAM: the whole world's room chunks held after Loading is reported (laptop 32 GB; the probe's estimate 0.7-2.5 GB);
  Loading time before and after reported.
- No second path: each slice deletes the node builder of what it moved (MapRoomView pieces, ladder rungs, reach preload,
  frame cache entries for moved families).

## Validation

- Python: 8t's producer and packer tests for every new family (stamps, a one-room edit, an unchanged replay).
- Godot: `room_fill_smoke` (every room tile in RAM, floors made, rows used without a decode on the main thread), the
  existing room smokes moved to the ready data.
- Visual: Capture rooms: 117089 6321 1.
- Measurement: the perf tour's owners table per leg (main thread), upload ms a chunk, relocation ring, Loading time, RAM.

## Decisions and evidence

- 2026-12-17 (the worker): inventory of what a room's build makes, which parts read knowledge or models, and where each
  goes: `<storage>/room-chunks-1217/notes.md`. Room tiles today: 3,098 tiles, 29,878 rooms, 121 MB raw (27 MB packed),
  23,436 rooms with knowledge asks; decoded on the main thread through a 16-tile LRU.
- Slices, each ending gated and landable, each deleting the path it replaces:
  1. RAM level: `RoomFill` reads every room tile at Loading on workers, nearest the login room first, keeps it; every
     baked floor's mesh is made at Loading and kept; `RoomAttach.ground` takes the ready mesh. The 16-tile LRU and the
     main-thread unpack for room tiles are deleted. No bake.
  2. Dressing (trees, bushes, plants, rocks): ready MultiMesh buffers per room and tree kit made at Loading, kept; the
     dressing job reads them. No bake.
  3. Shells (sides, boundaries, kit walls, tail, static way pieces, roofs, ceilings): first PERF.140's scopes, then
     model-free rows per room in the bake (a Python step over the piece store or 8t's shards, per-room stamps, packed per
     tile), ready buffers at Loading, knowledge as per-piece asks. Bake needed.
  4. Props: prefabs per kind, look and variety (PERF.139) made at Loading; instance rows per room from 8t's props plan.
  5. The ring: static families handed to the renderer per chunk (RenderingServer, as FEAT.655's SideDraw), room views
     shrink to the live layer, the relocation hold waits for the ring (PERF.141); ladder rungs, reach preload and frame
     cache paths for moved families deleted.
- 2026-12-18 (the worker), slice 1 measured (proof tools, pictures and the full table: `<storage>/room-chunks-1217/notes.md`
  and `<storage>/room-chunks-1217/proof/`): the forest leg's `room.ground` 751 -> 320 ms main thread, worst frame 42.5 ->
  4.4 ms; Bree 151 -> 140 ms (Bree's floors are flat; what stays is `RoomFloor.of`, the room's ground facts, slice 3).
  Pictures main against branch within the noise (spawn 0.21-0.23 %, Bree 0.20-0.27 %, forest 0.07 % of pixels over 8/255;
  noise 1.2-1.7 %). The fill: 3,098 tiles, 11,317 floors, 8.4-9.3 s at Loading beside the rooms step; settled 59.5 s
  against 56.2 s warm (the shader step dominates). Static memory +250 MB. A first version kept the placements decoded
  (329,142 group dictionaries, 688 MB); they are kept as bytes and decoded per room on the dressing job's worker.
- 2026-12-18, the user's decision (through the coordinator): "Ok, lets first create code, which loads everything and
  prepares everything once every startup. Possibly as a on/off option? Can we do it switchable for now?". It overrides
  "no second path" for now: one switch, the graphics setting "Prepare the whole world at start" (`prepare_world`, env
  `INDEMMA_PREPARE_WORLD`, default Off), facts row `room_chunks.ready` (owner `RoomFill`). Off: the room tiles are read
  into RAM at Loading (slice 1's RAM level) and every part is made when its room is built, as before. On: at Loading
  every room of the world gets what can be made ahead from today's runtime code and data (no new bake step): floors,
  dressing buffers; the room's build only takes the ready parts. Both use the same making functions (`RoomFill.ground_sink`,
  `RoomFill.dressing`): Off makes a part when a room first asks for it, On makes them all at Loading.
- 2026-12-18, the user asked whether the room buffer (MapWindow's FrameCache) is what this builds. Decided (the worker):
  two layers, not two caches of one thing. FrameCache holds built windows (a frame's room nodes, detached, ~1.15 MB a
  room, 12-48 frames, evicted by MemoryBudget); `RoomFill` holds the inputs to building (decoded room tiles, floor
  ArrayMeshes, laid MultiMesh buffers), for every room of the world, without nodes. A cached window's nodes reference the
  prepared parts (the same ArrayMesh and the same PackedFloat32Array, copy on write), so the parts are not held twice.
  FrameCache builds nothing itself: every window it keeps was built by the room build, which takes the prepared parts
  when the switch is on. Once slice 5 hands static families to the renderer per chunk, FrameCache holds only the live
  layer (ADR 0428's consequence for ADR 0404 items 1, 2, 5) and its budget shrinks; until then it stays as it is.
- 2026-12-18, the user's decision (through the coordinator), on the walls' facts prepared at start (about 0.4 ms a room
  saved for 485 MB and 13-22 s more fill) and the recommendation to not prepare them and let the fill use most of each
  frame on the loading screen: "Let's implement it, also with a switch. Lets add performance tab in settings, where you
  can switch things on and off, of may be start with just config file switch." Done (session 4): one `[performance]`
  section of the renderer file, owner `PerformanceSwitches` (facts row `performance.switches`), one table of switches
  (key, name, words, default, environment word) that a settings tab can list later; no tab yet. `prepare_world` moved
  there from the graphics settings (its Graphics dialog row removed; `INDEMMA_PREPARE_WORLD` or `--prepare-world=on`
  still override); `prepare_wall_facts` new, default Off (`INDEMMA_PREPARE_WALL_FACTS`, `--prepare-wall-facts=on`):
  On, every drawn room's ShellFacts are made at Loading and kept; Off, the room's build makes them (one function,
  `ShellFacts.of`). The two switches are independent. While the start has not settled (the session waits for the world,
  the loading line's steps run), the window's fill runs after the room stream and takes the frame up to 90 ms from the
  window's turn (about ten frames a second, the window and the progress line keep moving); once settled it keeps the
  6 ms slice before the stream.
- Shader kinds: PERF.126 part 2 (`static func warm_drawn()`) has not landed on this branch's base; the kinds of each slice
  are recorded here as they are added. Slice 1 adds none (floors keep their materials).

## Handoff / resume

Updated: 2026-12-18 late: python reds fixed at feat/room-chunks-1217 @ 66088c3b19. test_fact_owners: the performance.switches forbid row now carries the removed prepare_world names as its sample (it was 210 unmatched over the ceiling 209). test_project_audit, test_agent_eval, test_session_brief were the test-machine worktree's records copy (no generated views until `records.py sync`), not the branch; all four pass there now. Gate --landing on 66088c3b19 (test machine, logs <storage>/tmp/indemma-gate-3776647): python 713 modules passed; tests 18 of 21, red only the 3 FEAT.655 bake-waiting smokes (side_draw, side_one_drawer, variance); test_lab_town passed. Next: fresh review, then PLEASE LAND feat/room-chunks-1217 @ 66088c3b19, NEEDS FEAT.655 first.

Updated: 2026-12-18 evening (laptop session, stopped for tokens)
Commit: feat/room-chunks-1217 @ 0a90e5e6df (pushed): merged origin/feat/world-chunks-1217 @ d2a1879f08 (3d39be194a) and origin/main @ 22f72fed86. Records took main's deletion; the ADR 0428 line missing from the standing summary was published on the ledger (b80f7813bb20). Hand resolutions: CaveShellMeshes takes main's CUSTOM_PARTS; RoomMaterials keeps dress_floor(view, floor) with KEEPS_ITS_WATER; RoomTone.kit_surface takes main's stone path (MapRoomView.in_stone); CaveShellDraw keeps main's PERF.18 warm_drawn/shape_of/warm_piece over CaveShellMeshes.
Gate (test machine, detached worktree ~/mume/mume3d-roomchunks-l, quick_gate --landing, logs <storage>/tmp/indemma-gate-3452825): tests 18 of 21 (only the 3 FEAT.655 bake-waiting smokes: side_draw, side_one_drawer, variance; test_lab_town passed). Python red: test_fact_owners (210 forbid patterns match no line, ceiling 209: a pattern this branch emptied needs its `sample` or removal; likely performance.switches PREPARE_WORLD_ENV/prepare_world_in/live_prepare_world or room.static_geometry), test_project_audit (a rule citation in bake/planes/land_features.py; test_code_cites_no_missing_doc), test_agent_eval and test_session_brief (unknown-column tickets: check whether `records.py ensure` was run in that worktree first; may be environment, not branch).
Review: a fresh reviewer was started on the diff; its findings, if it finished, are in the laptop notes folder review-feat664.md (not acted on).
Next action: run `python3 tools/records.py ensure` in the test-machine worktree, rerun ONE --landing gate, fix the remaining python reds at the root, act on the review, then hand over "PLEASE LAND feat/room-chunks-1217 @ SHA, NEEDS FEAT.655 first". PERF.139 not started on the new tip.
Testing by hand: the switches are in user://renderer.cfg [performance] or the env words INDEMMA_PREPARE_WORLD/_WALL_FACTS/_PIECES/_COVER/_FACES; side pieces need FEAT.655's bake.

Updated: 2026-12-18 Europe (session 5)
Commit: see branch feat/room-chunks-1217
Session 4 (the user's performance switches, Decisions 2026-12-18): `PerformanceSwitches` owns the `[performance]`
section (`prepare_world` moved there, `prepare_wall_facts` new, default Off; environment words and `--prepare-world=on`
style arguments override); no settings tab yet, the SWITCHES table carries name, words and default for one. The start's
fill takes the frame up to 90 ms while the start has not settled, 6 ms after. Measured (`<storage>/room-chunks-1217/proof5/`,
runs j-* and k-*, Full, Forward+, off screen; before = proof4 h-p1 runs, walls' facts on and 6 ms slices, before the main
merge; the machine was loaded by other sessions during the j runs, load 11-16):
- Whole-world fill, prepare_world on, walls' facts off: warm 20.6 s (k) / 39.7 s (j, loaded), cold 17.6 s (j) / 35.1 s
  (k); before 67.4 s warm / 130.6 s cold. Walls' facts on: 34.7 s warm, 60.4 s cold (facts 12.4-18.2 s of it). Main-thread
  slices 111-346 (before 2,292-3,329); the cold fill now waits on the models (kit_waits 60-78), not on frame pacing.
- Time to Play (the session waits for the world: every start step but the shaders done), warm: prepare_world on 38.1 s
  (k; rooms 31.8, models 32.2, tiles 38.1), off 32.9 s (k-p0, rooms and models the last); before ~81 s (settled 81.3,
  the fill the last step). Cold off 44.7 s. Settled (shaders included) warm on 47.9 s, walls on 57.3 s.
- RAM static at the first leg: on, walls off 4,933-4,993 MB; walls on 5,492-5,544; off 3,804-3,865.
Implemented: slice 1 (session 1); session 2 the switch "Prepare the whole world at start" (`prepare_world`,
`INDEMMA_PREPARE_WORLD`, default Off) with floors, dressing, dressing looks and cave shell meshes made at Loading.
Session 3 (slice 3, the room shells' facts): each side builder is split. `ShellFacts.of` (rooms layer, no nodes, no
runtime-only state, so a bake step can call it) reads the layout, the overlay and the knowledge and holds per side the
closure, opening, door, mouth, kit, building, wide, entry and faces flags or each long-side piece's, with the five wear
keys across, plus the room's own wear and floor look. `MapRoomView.build_side_piece` and `RoomSides.build_segments`
only attach; `RoomMaterials.dress` is floor only, from the facts' floor look; the swapped pieces (a whole-world census:
31 in 21 rooms, arches and place fronts only) are dressed at build by `dress_made`. With the switch on, `RoomFill`
makes every drawn room's facts at Loading on worker threads (`close_some`, chunks sized to the fill's slice, the main
thread waiting so the knowledge stands still; the `DiscoveryPolicy` exits memo is locked); a room whose knowledge
changed and its neighbours are made again (`DiscoveryNeighbours` moved to the rooms layer). Off, the same function
runs at build. Deleted as dead: `RoomSides.raise_walls` (raised 0 walls over all 29,987 rooms) with its RISEN marks,
`drawn_through`, `under_place_dark`. Fixed: the swapped pieces got a (0,0,0,0) culture tone because dress ran after the
build had cleared the view's catalogue.
Validation: room_tiles_smoke fill_prepares_shell_facts (prepared, taken, equal to the on-demand facts, made again on a
secret found and on new knowledge), place_envelope_smoke, unclaimed_strips_smoke, ceilings_smoke, murals_smoke,
architecture_smoke; a parity probe over 1,275 rooms round 117089, 6321 and 1 (base 2099b89 against the branch): side
arrays, long sides and floor parameters identical, only the 44 tone lines of the fix differ; workers equal serial for
every room of the world (two rounds, discovery off and half visited). Proof (`<storage>/room-chunks-1217/proof3/`,
`proof4/` runs h-*, Full, Forward+, off screen, on/off alternating, three pairs):
- Facts cost: 770 us a room serial (928 with discovery on), 23.1 s for the world; on 12 busy threads 10.9 s. Side_of
  is 81 % of it. Memory 485 MB for the world (651 before the wear dictionaries were slimmed).
- Fill with the switch on: 130.6 s cold, 67.4 s warm; read 5.4-11.3 s; main-thread slices 2,292-3,329, of which facts
  12.7-22.2 s, looks 3.8-9.1, floors 0.3-0.6, shells 0.4-0.5. The rest of the wall time is frame pacing (the fill takes
  its 6 ms slice of ~30-36 ms frames), not disk or decoding.
- Time to Loading done: equal (cold 60.3 on vs 50.1 off; warm 16.6/13.8 on vs 15.8/13.7 off).
- Main thread a leg, clean warm pair c (fill done before the tour): fill.ladder, which holds begin_build, Bree 423 on vs
  538 off, forest 1,066 vs 1,285 ms (-0.4 ms a room). room.sides unchanged (214/276 on vs 202/266 off: the facts were
  never in it); room.shell 17-59 ms in every run, down from 170-450 before this slice (the dress walk is gone).
  Pair b (fill still running on workers during the legs) was slower on: the blocking chunks compete.
- RAM static at the first leg: on 5,493-5,673 MB, off 3,794-3,857 MB (all prepared parts).
- Pictures, pixels over 8/255, on vs off: spawn (halls, indoor) 0.18-0.44 %, Bree (roofs) 0.07-1.59 %, forest
  0.08-0.22 % (one 4.4 % canopy shimmer in h-p1-ab against all runs); noise 0.12-1.79 %. Within the noise.
Next action: the doorway parts (arches, fronts, scrambles: 180 ms a forest leg); the rock faces of sides cut in pieces
(9 of 195 Bree faces still made in the build, see Slice 6). The walls'
facts are a switch, default Off (session 4); a bake step calling ShellFacts.of with the asks recorded would make them
free. Then props (slice 4) and the ring (slice 5).
Slice 5.1 (session 5, per-part timing): `RoomSides.build_side`'s unread BuildClock laps became FrameBudget scopes inside
`room.sides`: `side.shaft`, `side.seacliff`, `side.face` (faces and cliffs), `side.lips`, `side.scramble`, `side.arches`,
`side.fronts`. Cold run, prepare_world on (`<storage>/room-chunks-1217/proof6/`, s1): side.face Bree 131.7 ms a leg
(worst 3.5 ms), forest 5.1; doorways (arches, fronts, scrambles) Bree 44.5, forest 146.8 (worst 5.3); room.sides' own
rest 55/116; cover.settle forest 725.5 ms (worst 96.2), grass.settle 328.4 (worst 23.3).
Slice 5.2 (session 5, side pieces made once): new switch `prepare_pieces` ("Make the side pieces at start",
`INDEMMA_PREPARE_PIECES`, default Off). On, `RoomFill` makes in its main-thread slices, after the models are in, every
`WallPieces` piece and course of every look (`WallPieces.prepare`), every cave formation shape of the shell store
(`RoomFill.formation`, kept with the fill; `CaveFormationDraw` takes them from there) and, per way row and face, the kit
cover cut to its window, the gate leaf and the cloth sheet (`WayObject.prepare`, the same `cover_cut` and `gate_leaf` the
room's build calls) plus the woven and web materials. Gate leaves (`leaf_model`, `gate_mesh`) are now made once per size
(they were made again for every leaf). Off, the same functions make each piece when a room first asks.
Validation: room_tiles_smoke fill_makes_the_pieces.
Slice 5.3 (session 5, ground cover off the main thread): `CoverSettle` (src/runtime/world/cover_settle.gd) works out a
planned cover row's place (ground, slope, water, paths, footprints), look and pose from the layout and the surface's
images alone; the look table (models checked on disk once per tree kit, not once a row) is made once by each cover layer. New switch
`prepare_cover` ("Lay the ground cover on worker threads", `INDEMMA_PREPARE_COVER`, default Off): on, the plan job settles
the whole chunk on its worker and makes the new clump arrays there; the main thread applies the budgets and hands the
batches over. Off, the same `settle_row` runs on the main thread in the old slices. The arrival hold (PERF.148's
ViewHold) is not in this branch, so the arrival chunks are not held for.
Measured slices 5.2 and 5.3 (`<storage>/room-chunks-1217/proof6/`, series t, prepare_world on in both, the two new
switches off vs on, cold a and warm b, c alternating; notes.md "Session 5"): forest leg cover.settle 512-585 -> 244-320
ms (worst 36-69 -> 27-46), its rows on the main thread 615-719 -> 198-227 ms, grass.settle 269-318 -> 70-83 ms (worst
13 -> 3-7); before this session the cover took 725-1,084 ms a forest leg with frames of 92-148 ms. Cave formation shapes
in the Bree leg 130-343 ms (worst 36-227 ms in one frame) -> 0. Faces, arches, fronts unchanged (not moved). Loading
unchanged within noise (tiles done 31.6-56.8 s off vs 33.0-54.1 s on); the fill's pieces take 1.6-1.8 s of its
main-thread slices (80,424 pieces); RAM static +15-20 MB. Pictures off vs on within the noise (0.04-0.24 % against
0.20-1.76 %). Rock faces (the brief's step 2) are not done: 102-132 ms a Bree leg (worst 3.2-16.8 ms), 5 ms in the
forest; what the split needs and the plan are in notes.md ("Step 2").
Slice 6 (session 6, rock faces as a pure arrays step): `RoomFaces.face_rows` / `RoomCliffs.cliff_rows` read only a
`FaceInput` (id, catalogue, side steps, ground facts, cave field, floor mesh, ground segment, piece) and return
`FaceRows` (mesh arrays, holder metas, hips, face-rock inputs); `RoomFaces.attach` wraps the ArrayMesh, sets the material
and adds the holder. The side steps come from one static `MapRoomView.steps_of`, the floor from one
`DrawnGround.relief_floor`. Knowledge enters as the step's content (`RoomSides.unseen`: a hidden climb;
`RoomSides.held_by_wall`: walled, set only when true); the fill makes each variant that can occur and the build picks
its own by `RoomFill.face_key`. New switch `prepare_faces` ("Make the rock faces at start", `INDEMMA_PREPARE_FACES`,
default Off, with prepare_world): on, `RoomFill.faces_of` makes every room's rows on FanOut workers; off, the build runs
the same `face_rows`. Measured (`<storage>/room-chunks-1217/proof7/`, series u, prepare_world/pieces/cover on, faces off
vs on): side.face a Bree leg 107-123 ms (worst 3.9-5.7) -> 35-37 ms (worst 2.2-2.5; 67 in a run whose fill was still
going), forest 5 ms unchanged (no face built there). 3,798 rows, arrays 38 MB, RAM static +30-70 MB; the fill's faces
take 84-142 ms of main-thread slices, Loading within the run-to-run swing. Parity: every built view's faces recomputed
and compared with the fill's rows, 174/174 equal; pictures off vs on within the noise (Bree 0.09-1.61 % against
0.23-1.76 %; spawn's only difference is the loading bar). Sides cut in pieces are keyed by their piece frame and still
made in the build (9 misses a Bree leg). Validation: room_tiles_smoke (faces switch), cliff_face_smoke.
Blockers / unverified: not measured on the laptop. The landing gate's only reds are FEAT.655's bake-waiting ones
(side_draw_smoke, side_one_drawer_smoke, variance_smoke).

## Carried over from PERF.129 (2026-12-21)

Open check: a laptop run under memory pressure shows no rebuild and no long stall when swapped pages return. The user: "this last bit with construct, prepare and keep models ready should work well even if memory gets swapped out".

## Carried over from PERF.109 (2026-12-21)

Check: perf_quick at room 85 (loaded_to_settled), the Halls loop: the start place is drawn when Play opens.

## Audit 2026-12-21

The open check on memory pressure: in play on 2026-12-17 with 7.2 GB of the game in swap, 131 frames over 250 ms cost 92 s, 66 s of it blocked, mostly on the disk; two sessions with nothing in swap had 1 and 4. Start memory with all six switches is 12.1 GB. Under measurement: sharing equal wall facts between rooms (probe/facts-memory-1221), which keeps every switch on. Evidence: <storage>/perf/audit-1221/REPORT.md.

## Audit 2026-12-21, allocations

A headless start with all switches holds 41.0 M live allocations: 6,681 MB of heap for 5,487 MB that Godot counts, 1.2 GB of it overhead. 15.1 M are 96-byte chunks, by size most likely Dictionary entries (1,381 MB). So prepared data kept as fewer dictionaries saves more than Godot's own count shows. Evidence: <storage>/perf/audit-1221/REPORT.md item 4.

## Independent review

Reviewer: a fresh reviewer, 2026-12-19. Handed over at 0ecb187073; the message names no separate SHA for the review. It contains the landed commit 93254969d9. Verdict: PASS. The branch is the one with the performance switches; earlier slices are not named in it. Original: status board, message a7406b34616b, from agy-perf-1219.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
