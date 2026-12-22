---
id: "PERF.137"
kind: "perf"
status: "superseded"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "The arrival room's side tile is built in the first shown frame at start and after a relocation; the relocation hold adds at most 0.5 s", "scenario": "Play opens with every side tile in reach of the start room built"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "Smoke: when Play opens and when a relocation's arrival view shows, SideDraw.waiting() is empty and the arrival tile is built"
deep_check: "Side probe and full-detail probe: spawn, Bree 117089, forest 6321, Full and Laptop, cold and warm; no side_tile_missing on arrival, mesh_waits 0"
superseded_by: "FEAT.655"
closed: "2026-12-21"
---

# PERF.137 — The side tiles around the start room and a relocation's arrival room are built before the view shows
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue." and, on the first loading build,
"I said, I want everything to be loaded before we actually let player in." (both in
[the loading plan](../../../plan/loading-track.md)). 2026-12-17: "Have you tested, how quickly the rooms get full
detail now?", then "Test it together", then "Aren't side tiles part of the bake? We should be able to fully put them
into static meshes during loading as well anyways, right?"
Outcome: the 64 m side tiles (SideDraw: the land's edge pieces, banks, fences, ruins, side kit walls) that lie within
reach of the start room are built in the Loading step, before Play opens; on a relocation (recall, a portal, a tour
jump) the tiles within reach of the arrival room are built before the arrival view shows. Today both arrive 1.7-4.7 s
after the room is shown and dressed (the room itself is final in about 0.1 s), and all tiles in reach take 2.6-11.9 s.
Walking is not affected (tiles are built ahead) and keeps streaming as now.
Depends on: PERF.127 (the Loading step and its models cache; kit and piece meshes are loaded there).
Constraints: ADR 0404 and the loading plan's topic acceptance ("models may not" finish after Play; shaders may);
ADR 0242 (one start line, the warm-up gate stays); the frame budget's command and transcript priority stays.
Not in scope: building and keeping every side tile of the world (evaluated below; the user's proposal of 2026-12-17,
recommendation pending the user's choice), and baked instance buffers (PERF.128 territory, a later ticket if chosen).

Fact and owner: when the side tiles of a place are built: SideDraw (src/runtime/world/side_draw.gd); no facts.json row
names it yet: new row "side tiles ready at arrival" owned by SideDraw, read by the start monitor and the relocation.

## Acceptance

- On start, the Loading step builds every side tile within SideDraw's reach of the start room; when Play opens the tile
  under the start room and all tiles in reach are built (`SideDraw.waiting()` empty for the start position). The start
  line counts them like the models ("Loading side tiles N / M" or within the models line).
- On a relocation, the arrival view shows only when the tile under the arrival room and every tile in reach of it are
  built; the hold this adds is at most 0.5 s on the test machine (Full, warm), measured, not asserted.
- Mesh facts and kit meshes the side pieces use are ready before Play (learned in the Loading step), so a tile's pose
  never comes back with `missing` names in a normal tour (mesh_waits 0 after Play; today 7-10 per relocation).
- The tiles beyond reach keep streaming as now, and a tile that becomes needed under the player is never behind fill
  work in the turn order (today `side_draw.near` gets a slice in 17-30 % of frames after an arrival).
- Unchanged: walking (rooms final in ~0.1 s, tiles built ahead), discovery rebuilds of a tile, the pictures of the same
  rooms, memory at start within +100 MB of today.
- Forbidden: a timing assertion in a test, a raised slice or ratchet, a hand list of places or tiles, a second side
  draw path beside SideDraw.
- Failure case to show: a cold start on Full (shader warm-up still compiling) and a relocation to Bree 117089 both show
  the arrival room with its side tile in place in the first shown frame.

## Validation

Fast check: a smoke that starts the world headless at a start room and at a relocation target and asserts the state,
not a time: when Play opens / the arrival view shows, `SideDraw.waiting()` is empty and the arrival tile is in `built`.
Deep check: the side probe (`<storage>/loading-1216/sidetrace.gd`, runner `side_run.sh`): spawn, Bree 117089 and forest
6321 on Full and Laptop, cold and warm; DSIDESUM `built` <= the arrival view's first frame, `mesh_waits` 0, and the
full-detail probe (`detail.gd`) shows no `side_tile_missing` on any arrival. Walking legs unchanged (median <= 0.15 s).

## Decisions and evidence

Measured 2026-12-17 on origin/main c52e8a20d8, test machine, Full, a package running (load 2.7-9.7); notes and runs:
`<storage>/loading-1216/side-tiles.md`, runs `runs/side-main-full-*`, `runs/alltiles-main-full-warm-1`.

Why the tile is late (per-frame trace of SideDraw and the frame budget):
1. Nothing is prepared before arrival: SideDraw learns the new position only on its first budget turn after the
   window switched frame (build_near sets `_here`). The arrival tile is first asked 0.34-0.43 s after a relocation and
   0.70-1.13 s after Play opens; at Play opening no tile exists in any run (`built=0`).
2. Round-robin turns: `side_draw.near` asks at PRIORITY_FILL and takes turns with fill.warm, fill.stand_ins, roofs and
   cave_formations.shapes (stream_turns.gd); it had no slice in 68-86 % of frames after an arrival.
3. A second round trip: the worker's pose returns `missing` mesh names, the main thread learns them (builds the piece
   mesh: 45-52 ms in one frame warm, 142-245 ms cold) and asks the pose again; 7-10 trips per relocation.
4. Kit meshes are primed on the main thread inside the slice, one per check: posed to built took 0.8-3.2 s in Bree.
Not the cause: worker lanes (never full), the pose itself (0.4-5.3 ms a tile), reads (the table is in memory), the 64 m
size as such (the arrival tile is asked first).

Arrival tile built (ms after arrival / Play): spawn 2,267-3,906; Bree 1,840-4,733; forest 1,666-3,735. All tiles in
reach: spawn 9 tiles 2.6-5.4 s, Bree 23 tiles 3.2-7.3 s, forest 53 tiles 8.2-11.9 s.

The user's proposal evaluated (every tile built in the Loading step and kept, show/hide by distance), Full, warm:
6,475 tiles (1,831 in the world frame, 4,644 in 1,180 other frames), 708,687 records. Built single-threaded: 21.8 s
(pose 10.8 s that can run on worker threads, node building 5.7 s main thread, kit priming 1.2 s, learning 0.3 s);
about 8 s with the pose threaded. Kept: +634,000 instances in +135,600 MultiMeshInstance3D layers, +175,000 nodes,
RAM +1.45 GB (3.94 to 5.39 GB), render buffers +54 MB; draw calls unchanged (visibility ranges), frame time p50 30 to
34 ms and p95 44 to 49 ms (culling the extra instances; one sample). Discovery rebuilds whole tiles today, so keeping
all would also need edge-level show/hide. Part of it can come from the bake: pose_tile's per-layer instance buffers
depend on the table, mesh facts, the trees kit (preset), looks and dial numbers and the ground, so they could be baked
per preset as ready buffers (~50 MB each), removing the pose and the learning trips; node building stays.

Proposal (not yet decided; the user's choice between this and keeping every tile is open, asked through the
coordinator): build the tiles in reach of the start room in the Loading step and those of a relocation target before
the view shows (9-53 tiles: roughly 0.1-0.3 s of main-thread node building, pose on workers), learn every side mesh
fact and prime every side kit mesh in the Loading step (0.3 s + 1.2 s for the whole table, measured), and give tiles
under the player turns before fill work. No bake. Price: one worker, Opus, medium effort, about half a day, one gate;
the side probe for the measurement.

Forest/Full rooms 6379/6380 left at shell (seen in 2 of 3 runs on 7f49e8f56a at loads 9-21): not reproduced in 6 runs
on c52e8a20d8 at loads 2.7-9.7 (every forest step final in <= 140 ms); not filed.

## Handoff / resume

Updated: 2026-12-17 13:10 CET
Commit: records only (records/side-tiles-1217)
Implemented: nothing; ticket refined from the measurement.
Validation: measurement only, `<storage>/loading-1216/side-tiles.md`.
Next action: the user's choice between the proposal and keeping every tile, then a worker on this ticket.
Blockers / unverified: the user's choice; loads above 10 not measured for the forest shells.

## Superseded 2026-12-21 by FEAT.655

The user chose to keep every side tile in RAM, which was this ticket's open question. Audit 2026-12-21, reviewed by Fable.
