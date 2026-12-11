---
id: "PERF.36"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Perf session"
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

## Ownership (2026-12-11)

Owned by the perf session, which runs PERF.36 with its own workers (notes: `<storage>/perf/tiles-1210/`).
It holds the folded tickets PERF.89 (props: session 4) and PERF.13 (per-zone model lists: the tile header's model keys);
PERF.23 is answered by it. The user, 2026-12-11, on finding two sessions in the same area: "It seems like there is double work".
