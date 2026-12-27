# 0473 — MUME's server id places the body; without one the core's sync guesses and marks it uncertain
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-11-29)
Tags: mmapper, protocol, architecture   Tickets: FEAT.414, FIX.1946, FIX.2063

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
- 2026-11-29: "should be mainly using the server ID… I do not trust MMapper's sync much anyways. Move all checks to server
  ID." (0169, as relayed; the ellipsis is the relay's)
- 2026-11-29, notes of the user's answers: "jump to the best guess"; candidate cap 50. (0176)

## Decision
1. **The id decides.** A position with MUME's `serverId` is placed by it alone, resolved in the game's own baked map
   (`MapMatch.resolve_room()`). The sync never overrides it. (from 0169, 0176)
   A `serverId` the map does not hold is looked for by the sync among the map's rooms without a number, and only where
   both have a description that agrees (FIX.2063; the user, 2026-12-27: "sync lin is there exactly for that - to sync when
   ID is missing"). A neighbour that agrees by name only is not enough: the sync keeps searching.
2. The client reads none of `externalId`, `fingerprint`, `layout`, the session `id` or MMapper's map identity, from either
   backend; `architecture_smoke` "mmapper_map_identity" forbids the names in `src/` and `tools/` (ratchet 0). (from 0169)
3. What the client needs of a room (riding, for the room and the rooms behind its exits, included) comes from its own map by
   that id. (from 0169)
4. Positions without an id are told apart for bookkeeping by `MumeLink.room_token()`, a hash of what the position shows,
   never resolved to a room by it. (from 0169)
5. **The sync's map is the game's.** The built-in core gets it as a file (`SyncMap`, the format at the top of the core's
   `FrontendSync.h`) after each map load (`CoreTransport.use_map()`); its keys are the game's map ids. A separate MMapper
   over the WebSocket is given nothing and sends no `sync`. (from 0176)
6. **How the sync works**, in the core's `mumesync`. (from 0176)
   - A set of candidate rooms. Each room display filters it: evidence shown filters, evidence missing does not.
   - A move advances every candidate through its exit that way; a random exit, and every exit of a maze's room, to any of
     its targets.
   - An empty set starts a new round from an index of approximate names and descriptions.
   - Terrain ranks rooms and never takes one of a few out; it filters only when more than 50 are left (FIX.1946; the user,
     2026-12-26: "Only apply terrain, if otherwise no data is available"). This replaces "Terrain must agree".
   - An empty name or description is not compared. Exits are compared allowing hidden exits and doors; MUME's ids of the rooms
     behind them place a room too (FIX.1946).
   - A followed room with one contradiction is kept, in doubt, when no single room fits better and its name, its
     description or the id behind an exit agrees.
     A room found for a `serverId` the map lacks, away from where the step led, is in doubt too. The doubt ends when MUME names
     the room, or when a step shows evidence that tells every room left from every room before; a look ends only the doubt
     of a contradiction (FIX.1946).
   - The queue of steps sent ahead drops its head when MUME refuses a move.
   - A move in an unknown direction (teleport, recall, summon, portal) may land anywhere: in the dark it is `searching`
     until a lit room or an id.
7. **What the body does** with `MMapper.Map.Position.sync {how, room, candidates, count, steps}` (`MapMatch.place()`). (from 0176)
   - `confirmed` (MUME named the room) and `tracked` (one room fits since, not in doubt): placed, drawn solid.
   - `guess` (2 to 50 rooms fit, or a single room in doubt): the body jumps to `room`, the candidate that matched the most evidence, drawn as a spirit
     until a later position confirms or tracks it.
   - After a login or a teleport, one room that fits a `serverId` the map lacks is `tracked`: no step speaks against it.
   - `searching` (none fits, or more than 50): the body stays where it stood, drawn as a spirit.
   - **The builder's reading, not the user's word (FIX.1946, 2026-12-27):** that a contradiction or a room away from the step
     makes a single room a `guess`, what ends that doubt, and that one room after a login or teleport is `tracked`. The user
     decided that terrain does not knock rooms out and that the sync looks when the id is missing; the user has not been asked
     about these three.
8. **Lasting records take only confirmed rooms.** Visits and Discovery, the profile, the corpse's room and route, doors and
   exits learnt read `BodyView.body_confirmed`, true only for `confirmed`. Tracked and guessed rooms place and show the
   body and nothing else. (from 0176)

## Why
MMapper's map sync is not trusted, the map is the game's, and MUME's id outlasts every export. Jumping keeps the body near
the player in the dark; marking it uncertain and keeping it out of every record keeps a wrong guess from teaching the client
anything. Past 50 rooms the best match says little.

## Consequences
- `BodyView.body_how` holds "confirmed", "tracked", "guess", "searching" or ""; the body is solid where `body_placed()`
  (confirmed or tracked). (from 0176)
- The map's own keys are a different matter: [0255](0255-a-room-is-keyed-by-its-server-id-else-its-mmapper-id-never-by-the-map-hash.md).
- Rooms without a MUME id (958 of 30,035 in the 2026-11-25 export) are placed only through the sync.
- Open: a live MUME recording to tune the tolerances (the user: not now); the sync for a separate MMapper. (from 0176)

## Replaces
- 0169: carried in 1-4. Dropped: "a position without one places no body" and "a client-side tracker ... not built" (0176
  places the body through the core's sync); the list of fields the core backend no longer sends (the protocol spec has it).
- 0170: only its rule that every room check keys on MUME's server id (1-3); the rest is in ADR 0470.
- 0176: all carried (1, 5-8, open points). Dropped: nothing.

## Sources
ADRs 0169, 0170, 0176; the MMapper frontend protocol spec; `src/runtime/session/map_match.gd`, `src/runtime/session/sync_map.gd`,
`src/runtime/features/body_view.gd`; `tests/position_sync_smoke.gd`.
