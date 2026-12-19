---
id: "PERF.99"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "mapper drawing session"
---

# PERF.99 — Long frames on a play walk: side_draw.index 474 ms + shell 235 ms in one frame; room.attach 306 ms
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>


### Laptop run 2026-12-17 (evidence)

The user, 2026-12-17, on the same run: "Interesting finds were the mouse pointer taking time, sounds files i guess too. Details props etc taking time too".
The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Report: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, render scale 0.7, BALANCED power mode, ~10 fps, GPU-bound: gpu p50 88 ms, frame p50 98 / p99 639).
long frames on the laptop (balanced): 2250: 616 ms (props.nodes 335, props.slot 121, kit.mesh 61); 192: 375 (props.nodes 212, props.slot 105); 2442: 372 (crowd 212); 1013: 322 (kit.mesh 232, blocked 227 on futex); 128: 391 (room.shell 207, kit.load 107); 2585: 354. props.slot averaged 54 ms in 19 frames (1.0 s), props.nodes 0.58 s, crowd 0.51 s over the 449-frame sample. Runtime-built tickets PERF.138-143 (branch records/runtime-built-1217, not yet on main) cover the props and kit.mesh sources; add these numbers there when it lands.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Seen 2026-12-12 (the user, playing main ca67ec5aba)

    Long frame 135: 1018 ms (work 1004 ms): side_draw.index 474 ms, side_draw.shell 235 ms, surround 87 ms, place_cover 40 ms, minimap 32 ms, place_particles 24 ms; memory +71 MB; main thread ran 920 ms, blocked 96 ms, longest on lock_mm_and_find_vma 72 ms
    Long frame 145: 513 ms (work 504 ms): room.attach 306 ms, side_draw.kits 86 ms, room.ground 76 ms, render.shader_warmup 18 ms; nodes +100; blocked 109 ms on futex_do_wait 92 ms
    LandBake: the shader variants compiled in 4749 ms

room.attach overlaps PERF.36 (stand-in renew); side_draw.index/shell are new here.

## Slice 1 (2026-12-12): map-wide work moved off the first play frame

Measured on the test machine (headless probe, real map, 712,924 side records): side_draw.index built the room -> tiles
index of the whole side table on the main thread the first frame SideDraw saw the table, 322 ms there (474 ms in the
user's frame). Cave formation shapes (17 kinds, kit model reads) were made the first frame the shell drew, 77-228 ms.
Both now come from their owner while the map loads, on the loader thread: SidePieces.index_rooms() at read
(tiles_of_room()), CaveFormations.shapes_of(store), memoised on the cave shell store and warmed in the edges stage.
SideDraw keeps no index of its own. Not measured: the rest of side_draw.shell (shell cells, first shell tiles);
side_draw.kits 86 ms; room.attach stays with PERF.36.

## Slice 2 (2026-12-12): every room step redrew every doorway built

The user's frames from the edit machine's Windows play (RTX 5060 Ti, 20 minutes, `<storage>/perf/windows-1212/`): 43 step
frames of 166-238 ms, `step` 145 ms of its own each. On the test machine a headless walk (tools/console_walk.gd) put
62 ms of each step in DoorState's handling of the room's Room.Info and door package (offline and online alike): its
`changed` signal had one listener per WayObject ever followed (1,090 after 20 steps, growing with the room cache: the
user's cache holds about 7,447 rooms), and a step emits it three times. Now DoorState keeps the ways by room key
(watch/unwatch) and refreshes only the ways of the rooms whose doors changed (refresh_ways); `changed` stays for the
action facts. Same walk: 0.7 ms a step for the doors. Rule check in offline_doors_smoke: no WayObject listens to
`changed`. Not done: side_draw.kits cold cost (kit "look" meshes built on the main thread, about 120 ms the first
time over the map's 33 look pieces; files load through KitLoad); a 7.5 s frame entering the Dwarven Halls
(room.build 4955 ms) in the same log, which is a ticket of its own.

## Slice 3 (2026-12-12): kit walls built from code no longer made by the tile that first needs them

side_draw.kits (86 ms in the user's frame 145): a tile's kit walls made their meshes the first time a tile used them, on the
main thread. Headless on the test machine, 40 kit tiles cold: 289 ms, warm 35 ms. The 33 meshes built from code (a wall
look's pieces, 129 ms all told) are made by SideKitDraw.build_looks() a few a frame inside the frame budget
(side_draw.looks) from the moment SideDraw takes the table, kept on the table (built_meshes()); they need MaterialLibrary,
which is main-thread only, so not on the loader. Kit files still come through KitLoad off the main thread. Filed beside
this: PERF.100 (Dwarven Halls, room.build in one frame).

## Slice 4 (2026-12-12): no cave formation shapes on the loader (Neon HOLD on slice 1)

Neon's review of slice 1: CaveFormations.shapes_of() ran on the map loader thread and wrote CaveKit._cache and ModelMeshes'
cache, which are main-thread state with no lock. The loader now touches only the side table's own data (SidePieces.of(),
index_rooms()). CaveFormationDraw makes its shapes itself on the main thread, a kind at a time inside the frame budget
(cave_formations.shapes), once a cave frame is drawn, and asks for formation tiles when all are made; shapes_of() is gone.
SideKitDraw.build_looks() makes at least one mesh a frame, as make_shapes() does, so a spent budget cannot stall either.

## Slice 5 (2026-12-12): the minimap worked out a whole tile of rooms in one frame

Measured on the test machine, off screen on the real map (tools/perf_tour.sh --mode=gpu --preset=full --legs=road_bree_last_bridge,
123 steps; warm caches): a step frame ran 250-330 ms with 127-177 ms in no scope. Timing each statement of the step found the
minimap's place_tiles(): its loop made at least one tile a frame and worked out all 64 rooms of a tile before looking at the clock,
10-30 ms a tile at 51 steps (959 ms over the walk), and view.minimap 150-270 ms on arriving. Now Minimap.look_tile() works the rooms
out one at a time against the frame's 8 ms (tile_budget_usec) and the tile is made when its last room is; the next frame goes on.
Same walk after, two runs: worst walk frame 216 and 228 ms (706 and 247 ms before), frames over 250 ms 0 (4-5 before), p99 74 and 71 ms
(80-105 before). tests/minimap_smoke.gd: with no budget one frame works out one room of a tile and the tiles are all made in the end.
Not done: the first frame after a relocation (step.land 530-740 ms, step.panel 70, other 190: PERF.68), a step's window refresh
(step.surround 30-50 ms), render.shader_warmup 200-680 ms in a filling frame, room.attach 175 ms + room.ground 57 ms in the first
fill after a relocation (PERF.36's stand-in renew). The 200-300 ms kit.swap/kit.mesh frames seen once were disk waits
(folio_wait_bit_common) while other jobs ran, and did not come back.

## Covers

| request | room | words | picture |
|---|---|---|---|
| db0ad6e924d9d7969a7c5b0182f6c9ca | 1490 Tower Hills | "fps drops to 16 here#" | `<keep>/finds/request-pictures/db0ad6e924d9d7969a7c5b0182f6c9ca.webp` |

Arrived 2026-12-12T10:32:27Z from the user's install (10947ad3, client 0.2.0); filed here by the Coordinator's call.

### 2026-12-19 laptop walk in the Lhun Valley (laptop session; the user: profile outside the Blue Mountains)

tools/long_frames_probe.gd off-screen on the laptop (Mobile, 1280x800, warm caches, the probe's fixed render settings,
prepare switches off), --start=local:90 (Worn Trail) --route=90>257>1081, main 0b9adef8c2 + the probe's land-line fix
(fix/probe-land-line-1219). <storage>/perf/lhun-1219c on the edit machine (godot.log FRAME lines, digest.txt).
- 1,748 frames, median 70.4 ms, p90 127 ms, 1,347 over 50 ms, 12 over 250 ms; draw is the largest owner (48.7 s summed).
- No room.attach or room.shell freeze on this land: the 0.9-3.2 s ones on room 1 (Kizdin Crafts) were the first room
  built after loading in the Blue Mountains, a start cost, not that room's.
- Spikes: 2,758 ms at room 247 (fill.ladder 1,384, after.other 1,008); after.other 203-528 ms (unnamed, PERF.149);
  land 335 ms (room 296); cover.settle 298 ms (room 247); audio.steps 159 ms (room 114522); body_room 100 ms (248).

2026-12-19, the 2,758 ms frame at room 247 (Worn Trail, the Lhun Valley) is a disk wait, not that room's work: the main
thread ran 89 ms and was blocked 2,667 ms, "waiting longest on folio_wait_bit_common (the disk), 2670 ms"; the frame
before (cover.settle 298 ms) the same (ran 39, blocked 294 on the disk). The laptop then held 20 of 29 GB swap with
memory pressure stalls (/proc/pressure/memory full avg10 0.35): 13 fff-mcp servers 4.0 GB swap, Chrome 2.8 GB swap +
2.6 GB RAM, 14 Storybook node servers 1.5 GB, warp-svc 1.4 GB, Claude 2.8 GB; the game 4.8 GB RAM + 1.6 GB swap. Under
that pressure the game's pages and its data files are read back from disk as the window builds. Laptop measurements
need the swap freed first; the game's own share (rooms cache 4-5.6 GB from free RAM, PERF.2) is the part the game owns.
