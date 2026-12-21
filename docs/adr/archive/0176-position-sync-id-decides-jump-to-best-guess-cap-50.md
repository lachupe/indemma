# 0176 — Position sync: MUME's id decides; without one the core's sync places the body, jumping to the best guess
Status: superseded by 0473
Date: 2026-11-29   Decided by: the user (asked directly by the laptop session)
Tags: mmapper, protocol, architecture   Tickets: FEAT.414

## The user's words
Not recorded verbatim. The laptop session's notes of the user's answers, 2026-11-29: the library lives in MMapper
`src/sync/`; display: "jump to the best guess" (the body moves to the candidate that matched the most evidence and is
marked uncertain until confirmed; this differs from the ticket's proposal, "never jump"); candidate cap 50; no live MUME
recording for now (generated walks and recordings with the ids stripped). On 0169 the user had said a small
position tracker for rooms MUME gives no id was welcome "if needed".

## Context
0169 keyed rooms by MUME's `serverId` alone, so the body stood still wherever MUME gives no id: in the dark, blind, in
fog, in rooms without a number, and after a portal or a teleport until a lit room. FEAT.414 adds a position sync to
MMapper's core (`mumesync`, MMapper `src/sync/`, Qt-free, its own tests), fed with mume3d's own map, which the core
otherwise does not have (0170).

## Decision
- **The id decides.** A position with MUME's `serverId` is placed by it alone (`MapMatch.resolve_room()`), as 0169 says;
  the sync never overrides it.
- **The sync's map is mume3d's.** The built-in core is given the game's map as a file (`SyncMap`, the format at the top of
  MMapper's `src/frontend/FrontendSync.h`) after each map load (`CoreTransport.use_map()` → `MumeCore.load_sync_map()`);
  its keys are mume3d's map ids. A separate MMapper (the WebSocket) is given nothing and sends no `sync`.
- **How the sync works** (MMapper `src/sync/Sync.h`). From Pandora: a set of candidate rooms; each room display is
  evidence that filters it (evidence shown filters, evidence missing does not); a move advances every candidate through
  its exit that way, a random exit (and every exit of a maze's room) to any of its targets; an empty set starts a new
  round from an index of approximate names and descriptions. From MMapper: terrain must agree; an empty name or
  description is not compared; exits are compared allowing the explained differences (hidden exits, doors); the queue of
  steps sent ahead, its head dropped when MUME refuses a move. A move in an unknown direction (teleport, recall, summon,
  portal) may land anywhere: in the dark it is "searching" until a lit room or an id.
- **What the body does** with `MMapper.Map.Position.sync {how, room, candidates, count, steps}` (`MapMatch.place()`):
  - `confirmed` (MUME named the room) and `tracked` (one room fits since): the body is placed, drawn solid;
  - `guess` (2 to 50 rooms fit): the body jumps to `room`, the candidate that matched the most evidence, drawn as a
    spirit (uncertain) until a later position confirms or tracks it;
  - `searching` (none fits, or more than **50**): the body stays where it stood, no longer sure (a spirit).
- **Lasting records take only confirmed rooms**: visits and Discovery, the profile, the corpse's room and route, doors
  and exits learnt read `BodyView.body_confirmed`, which is true only for `confirmed`. Tracked and guessed rooms place
  and show the body and nothing else.

## Why
The user's choice of display (jump rather than wait) keeps the body near the player in the dark; marking it uncertain,
and keeping it out of every record, keeps a wrong guess from teaching the client anything. The cap keeps a guess
meaningful: past 50 rooms the best match says little.

## Consequences
- Refines 0169: a position without `serverId` may now place the body, through the built-in core's sync over mume3d's own
  map; MMapper's own map and its ids stay unread (architecture_smoke "mmapper_map_identity" unchanged).
- `BodyView.body_how` ("confirmed", "tracked", "guess", "searching", "") beside `body_confirmed`; the body is solid
  where `body_placed()` (confirmed or tracked).
- Open: a live MUME recording to tune the tolerances (the user: not now); the sync for a separate MMapper.

## Sources
FEAT.414; MMapper branch `feat/l-sync-core` (src/sync/, src/frontend/FrontendSync.{h,cpp}); mume3d-knowledge
`proposals/position-sync-2026-11-29/README.md`; the laptop session's state notes, 2026-11-29.
