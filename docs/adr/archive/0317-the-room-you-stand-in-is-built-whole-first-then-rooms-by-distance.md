# 0317 — The room you stand in is built whole first, then rooms by distance
Status: superseded by 0476
Date: 2026-12-10   Decided by: the user
Tags: perf, streaming, rooms   Tickets: PERF.95, PERF.88

## The user's words
After a laptop play test of the room ladder (PERF.88), 2026-12-10:
> "But, what wonders me - even when i am about fully zoomed in, the room I am in take like 30 seconds to be fully rendered. May it be that the queueing is not quite right? We should give first priority to my room, then to the rooms right next to it. SO, prio 0 to all properties of the room I stand in, then the rest"

## Context
ADR 0313 ordered the ladder's queue "by rung first and then the walk's distance": every room of the window got its shell
before any room got its props, so the body's own props waited behind the shells of the whole window (on the laptop about 30 s).

## Decision
The ladder's next piece is the nearest room's next rung: the queue is ordered by distance from the body first (the body's
room at 0), and by rung within one distance. The room the body stands in is built through every rung before any other
room's piece; then the rooms right beside it; then outward. Rooms ahead of the walk stay behind the window's rooms.
The land under everything comes before any room: while the distant map builds the level the body stands on, the land is
hidden, so its making takes the frame's slice before the ladder (PERF.88 had dropped its share, and the land stayed hidden
for seconds at start). This
supersedes only the queue order of ADR 0313's decision 1; the rest of 0313 stands. One owner: `RoomLadder` (`_piece`).

## Consequences
- The body's room is whole early; a ring further out may show the far ring's stand-in longer while nearer rooms finish.
- `room_ladder_smoke` checks the rule: no room's piece is built while a nearer room of the window still has a rung to go.
