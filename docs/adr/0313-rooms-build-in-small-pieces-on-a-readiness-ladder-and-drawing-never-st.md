# 0313 — Rooms build in small pieces on a readiness ladder, and drawing never stops the game's input and output
Status: accepted; its queue order (decision 1) superseded by 0317
Date: 2026-12-10   Decided by: the user
Tags: perf, streaming, rooms, link, architecture   Tickets: PERF.88, PERF.89, PERF.90, FIX.993

## The user's words
Earlier on 2026-12-10, on how rooms are built while walking:
> "I thought we decided to have this async building, async object loading etc. When we have cheap stand-ins. So, yes, building should be split in tine slits and if frames are slow, this will spread it out into frames."

> "we should have different "readiness" shapes probably. We already have actuallly with the far ring and closer rings."

Answering the room-building study's proposal (a readiness ladder inside a room: 2a shell, 2b cover, 2c props, 2d full; one
queue; an adaptive frame budget; rooms built detached; fixed caps deleted):
> "Why is it like that? What takes time? Can we do some pre-loading? We do know which props will come up - we have the zone data, so a background job pre-loading and caching props could help? Is it placing the props? Can we do something additionaly? I'd like to go for this proposal of yours. This solves my issue with the network being pulled and transcript lagging behind, possibly. This make sure we have a heartbeat and none of the graphics slowness completely freezes the UI, log & transcript and input/output."

## Context
On the laptop preset the walk held the main thread 35 ms a frame (median; ADR 0251 asks under about 15). Room streaming took
20-40 ms of a filling frame, three times its 12 ms cap, because a room is built whole in one frame, one room a frame is always
forced, and many side slices run outside the cap. The worst props part of one room was 36.7 ms in the frames still logged. It
did no model loading: the files are already read on threads and asked ahead (KitLoad, KitWarmer). The socket, MMapper's
core and the transcript run on the main thread after the window's streaming, so a long frame (2.6 s on a relocation) also
stops the game's input and output. Study and design: tickets PERF.88-90.

## Decision
1. **Readiness ladder.** A room near the body is built in rungs: 2a shell (ground, sides, walls, doors, collision), 2b cover
   (own trees, rocks, undergrowth), 2c props, 2d full (extras, feature dressing, labels). Each rung is a job in one queue,
   ordered by rung first and then the walk's distance. The body's room is at 2a before the body arrives. The far ring stands
   in until 2a attaches: never both, never neither. One owner: `room.readiness`, `RoomLadder.rung_of`.
2. **Small pieces, adaptive budget, nothing forced.** All room streaming takes from one per-frame slice that follows the
   measured frame (`FrameBudget.stream_slice`: target held minus the base held time, between a floor and a cap). When frames
   are slow, the work spreads over more frames and rooms stay at coarse rungs longer. No room is built whole in a frame
   because it is due. A piece's main-thread part is meant to stay under about 4 ms. That is measured and warns, never fails.
   The structure (pieces, no forced room) is what the tests enforce.
3. **Built detached, heavy work on workers.** A room's nodes are made out of the tree and attached once. Placement (trees,
   props) is computed on the worker threads, and the main thread only makes what the plan lists. Plain repeated pieces are
   rendering-server instances or MultiMesh buffers, not node trees.
4. **Props ahead.** The models a queued room needs are asked for when the room enters the queue. Its props rung waits for
   them, and a model that arrives late swaps only its own pieces, never rebuilding the room.
5. **The heartbeat.** MUME's socket and MMapper's embedded core run on the link's own thread, whatever the frames do. The
   link's drain to the transcript is the first work of every frame. Drawing and building may make frames slow, but they
   never stop the game from reading and writing MUME, and the Log is never left behind by them. One owner: `link.heartbeat`,
   `LinkThread`.
6. **Counts are not decided here.** How many trees and extras each preset draws is the per-preset detail curve's (the
   distance dial and DrawReach). The ladder decides only when each part is built.

## Why
The user wants a heartbeat: "none of the graphics slowness completely freezes the UI, log & transcript and input/output". Cheap
stand-ins exist so that building can be "split in tine slits" and spread over frames when they are slow. The far ring and the
closer rings are already readiness shapes; the ladder adds the shapes inside a room.

## Consequences
- These are deleted: the fixed caps by mode, the forced room a frame, the separate slice constants and per-frame counts
  outside the budget, the main-thread plan path for the body's room, and the whole-room rebuild when a stand-in's model
  arrives (PERF.88, PERF.89).
- The `room.level` fact is amended: level 2 begins at rung 2a.
- Refines ADR 0251 (held frame under about 15 ms), ADR 0298 decision 7 (no more than a 30 fps frame of input or output
  delay), and ADR 0223 (the link's per-frame limits stay; they now apply to the drain from the link's thread).
- The HUD's per-frame polling (action buttons, target bar, about 5 ms a long frame) is its own fix, FIX.993.

## Sources
PERF.88, PERF.89, PERF.90, FIX.993, PERF.64 (input and output delay path map), PERF.43 tour run of 2026-12-10, the
room-building study and design (storage, perf/room-build-1210).
