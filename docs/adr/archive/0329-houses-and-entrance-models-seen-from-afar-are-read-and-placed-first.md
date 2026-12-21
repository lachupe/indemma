# 0329 — Houses and entrance models seen from afar are read and placed first
Status: superseded by 0476
Date: 2026-12-11   Decided by: the user
Tags: perf, streaming, rooms   Tickets: PERF.98

## The user's words
For the release, 2026-12-11:
> "May be prioritize loading of house and similar entrance models when drawing the map? They are seen from afar and bring a lot"

## Context
The models at the ways into places (a house, a hut, a chapel, a tower, a town's gate, a cave's or a door's entrance
piece: a space's root, LocalSpaceRoot, with its PortalIcon) stand for the place from afar, inside the window and in the
far ring around it. Their files were never in KitWarmer's order: each was asked by KitLoad only when its root was built,
so it stood in as a box first and the root was built again when the file came in (StandInRenew). And the roots whose way
in lies outside the window's rooms (the far ring) were built only once the window had no room pending, one a frame, after
every room's shell and props (ADR 0317's queue), so the houses around came last.

## Decision
1. The files of the spaces waiting to be built (LocalSpaces.spaces_waiting, nearest first by the walk's distance of their
   way in) are read first: KitWarmer puts them at the front of the rooms' tier on every pass, before the rooms' files and
   the kit's sweep (`kit.read_order`). Which files a space's model uses is LocalSpaceRoot.model_files(): the place's
   named model, its stairwell model, the bake's front row model and gate, the way's entrance piece.
2. Once the room the body stands in is whole (ADR 0317 stands: its every rung first), the ladder's next piece is the
   nearest waiting space whose files are read, before any other room's shell or props (RoomLadder._piece, the one queue;
   `room.readiness`), whether or not the room its way leads in from is built yet: a space stood before its room's shell
   is the state the far ring always had. The window's separate after-the-rooms slot for spaces is gone. Never in a
   step's own frame (a step still defers the spaces whose room is not built to this queue).
3. Landmarks among a room's props (DistanceDial's landmark kinds) keep the room's order; not part of this decision.

## Consequences
- Houses and entrances around the body stand in their real models early, built once instead of a box then a rebuild.
- Room shells and props further out wait a little longer behind them while the start fills.
- `kit_warmer_smoke` checks a house's model is read before the rooms' files and the sweep, and is not placed before it is in.
