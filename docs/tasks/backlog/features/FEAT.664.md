---
id: "FEAT.664"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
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
- Shader kinds: PERF.126 part 2 (`static func warm_drawn()`) has not landed on this branch's base; the kinds of each slice
  are recorded here as they are added. Slice 1 adds none (floors keep their materials).

## Handoff / resume

Updated: 2026-12-18 Europe (session 2)
Commit: see branch feat/room-chunks-1217
Implemented: slice 1 (session 1); session 2, on the user's change of plan (Decisions, 2026-12-18): the switch
"Prepare the whole world at start" (graphics setting `prepare_world`, env `INDEMMA_PREPARE_WORLD`, default Off) and,
with it on, made at Loading for every room: floors (slice 1), dressing (`ReadyDressing`: the stored rows laid out, only
the laid MultiMesh buffers kept, per tree kit, tier and dial), the dressing's toned meshes and materials (`DressingLook.of`
through `RoomTone`, shared by rooms of one tone), every cave shell tile's meshes (`cave_shell.bin`, `CaveShellDraw` takes
them ready; the pure tile reading and mesh making live in `CaveShellMeshes`, rooms layer). Off makes each part when its room asks, through the same functions. The per-room decode of a tile's
placements on the dressing job is gone; a room whose dressing is ready skips `DressingSite.of` (slim `laid_of`, same play
area through `DressingSite.anchors_of`/`play_area_of`). FrameCache decision recorded above.
Validation: room_tiles_smoke (both switch states, made once, another dial made again), tile_store_smoke (shells made
ahead equal the asked ones), dressing_rows_smoke, graphics_settings_smoke, props_smoke, feature_dressing_smoke,
foliage_clear_rules_smoke, gpu_readback_smoke; a probe over 62 rooms round 6321 and 117089: the same batches and play
area with the switch on and off. Proof on the scratch world folder (`<storage>/room-chunks-1217/proof2/`, runs g-*,
the tip, Full, Forward+, off screen, on/off alternating, a cold then b warm):
- Whole-world preparation (switch on): 36.5 s warm / 92.0 s cold of Loading wall time beside the other steps (22,150
  dressings, 1.94 M instances, 11,317 floors, 1,485 shell tiles; the main-thread parts in 6 ms slices); off 0.8-3.2 s.
- RAM static at Play: on 4,927-4,982 MB, off 3,789-3,853 MB (+1.1 GB).
- Time to settled (warm b): on 52.4 s, off 91.0 s (one pair; Loading times are noisy, cold a runs 55 vs 98 s to Loading).
- Main thread a leg, on vs off (a / b runs): dressing family (room.dressing + dress.*) Bree 143/100 vs 206/291 ms,
  forest 602/569 vs 1,135/1,471 ms; dress.lay.mesh Bree 0.6/0.5 vs 64/109, forest 4.1/2.1 vs 379/572 ms; its worst frame
  Bree 5.1/3.5 vs 22.5/39.8 ms, forest 8.9/12.6 vs 34.6/84.7 ms. room.ground Bree 168/110 vs 267/309, forest 315/305 vs
  429/354 ms (worst 5.7/3.3 vs 27.7-76 ms). room.sides and room.shell unchanged (not moved).
- Pictures, pixels over 8/255: on vs off (same slot) spawn 0.21/0.10 %, Bree 0.27/0.02 %, forest 1.63/0.16 %; noise
  1.22-1.74 % (forest off a/b 1.49 %). Within the noise.
Next action: the shells of ordinary rooms need slice 3 (the bake's rows, or each builder split into a pure arrays step);
then props (slice 4) and the ring (slice 5).
Blockers / unverified: what stays on the main thread with the switch on: dress.gather 76-263 ms a leg (the play area's
anchors, `RoomAnchors.resolve`, kept for equal props), dress.lay 12-238 ms (MultiMesh nodes and upload: slice 5's ring),
dress.close 1-54 ms (dark-wood crowns, webs, eyes: made from the view's ground); rooms whose asks differ from the
player's knowledge are still produced on the main thread. Room shells (room.sides 240-430 ms, room.shell 170-450 ms a leg)
cannot be prepared with today's runtime code without building every room's nodes (notes). The 6 ms slices make the
whole-world fill long; not measured on the laptop. The landing gate's only reds are FEAT.655's bake-waiting ones
(side_draw_smoke, side_one_drawer_smoke, variance_smoke).
