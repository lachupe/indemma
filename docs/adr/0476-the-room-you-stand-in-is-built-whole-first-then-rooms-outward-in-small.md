# 0476 — The room you stand in is built whole first, then rooms outward, in small pieces
Status: accepted, revised in part by 0532
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-10 and 2026-12-11)
Tags: perf, streaming, rooms   Tickets: PERF.88, PERF.95, PERF.98, FEAT.664

Note: Accepted (merges four accepted decisions, two in part; no new rule); narrowed by 0428.

## Evidence
- 2026-12-10: "building should be split in tine slits and if frames are slow, this will spread it out into frames."; "we should have
  different "readiness" shapes probably." (0313)
- 2026-12-10: "prio 0 to all properties of the room I stand in, then the rest" (0317)
- 2026-12-11: "Preloading the start zone's models: load them up front, so the room you stand in draws in detail sooner." (approved
  proposal, 0325); "May be prioritize loading of house and similar entrance models when drawing the map? They are seen from afar
  and bring a lot" (0329)

## Decision
**Rungs**
1. A room near the body is built in rungs: 2a shell (ground, sides, walls, doors, collision), 2b cover (own trees, rocks,
   undergrowth), 2c props, 2d full (extras, feature dressing, labels). The far ring stands in until 2a attaches: never both,
   never neither. Owner: `room.readiness`, `RoomLadder.rung_of`. (from 0313)
2. Under [0428](0428-rooms-become-baked-chunks-every-room-s-static-parts-made-once-kept-in.md) the ladder stays for the live
   layer only; each family moved into baked chunks leaves it.

**Order**
3. The land under everything comes before any room. (from 0317)
4. The queue is ordered by distance from the body, then by rung within one distance. The body's room is built through every rung before
   any other room's piece, then the rooms beside it, then outward. Rooms ahead of the walk stay behind the window's rooms. (from
   0317) The body's room is at 2a before the body arrives. (from 0313)
   Narrowed by [0532](0532-the-rooms-stepped-into-next-pass-the-window-s-queue-up-to-their-shell.md) (the Performance session): the rooms
   the next steps go into pass the window's queue, up to their shell.
5. Once the body's room is whole, the next piece is the nearest waiting space whose files are read (a house, hut, chapel, tower, town
   gate, a cave's or door's entrance piece), before any other room's shell or props, whether or not the room its way leads in
   from is built. Never in a step's own frame. Landmarks among a room's props keep the room's order. (from 0329)

**Files** (`KitWarmer`, the one reader ahead of `KitLoad`; fact `kit.read_order`)
6. On an arrival (the start, a relocation: a new body room while not walking) the files of the body's room and the ring beside it (the
   first `ARRIVAL_ROOMS` pending rooms, nearest first) go to the very front, asked in the arrival's own frame. (from 0325)
7. Then the files of the spaces waiting to be built, nearest first by the walk's distance of their way in
   (`LocalSpaceRoot.model_files()`). (from 0329) Then the rooms' files, then the whole kit's sweep. (from 0325, 0329)
8. The models a queued room needs are asked for when it enters the queue. Its props rung waits for them. A model that arrives late swaps
   only its own pieces, never rebuilding the room. (from 0313)

**Building** (from 0313)
9. A room's nodes are made out of the tree and attached once. Placement (trees, props) is computed on worker threads; the main thread
   makes only what the plan lists. Plain repeated pieces are rendering-server instances or MultiMesh buffers, not node trees.
10. No room is built whole in a frame because it is due.
11. How many trees and extras a preset draws is the per-preset detail curve's (the distance dial, DrawReach), not the ladder's.

## Why
A whole-room build held the main thread for tens of milliseconds, and ordering by rung first left the body's own props behind every
shell of the window for about 30 s. Houses and entrances are seen from afar and bring a lot.

## Consequences
- How much time a frame gives the ladder: ADR 0463.
- `room_ladder_smoke` checks that no room's piece is built while a nearer room of the window has a rung to go; `kit_warmer_smoke`
  checks the read order.
- The fact `room.level`: level 2 begins at rung 2a.

## Replaces
- 0313: decisions 1 (its queue order by 0317), 3, 4, 6 here; 2 and 5 are in ADR 0463. Dropped: the list of deleted caps (done).
- 0317: all carried (3, 4).
- 0325: decision 2 here (6, 7); decision 1 is in ADR 0463.
- 0329: all carried (5, 7).

## Sources
ADRs 0313, 0317, 0325, 0329, 0428; `src/runtime/world/room_ladder.gd`; docs/current/world-streaming.md.
