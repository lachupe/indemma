# 0169 — The client keys rooms by MUME's server id; MMapper's map sync is not trusted
Status: superseded by 0473
Date: 2026-11-29   Decided by: the user via the coordinator
Tags: mmapper, protocol, architecture   Tickets: none (branch feat/server-id-rooms)

## The user's words
> should be mainly using the server ID… I do not trust MMapper's sync much anyways. Move all checks to server ID.

(As the coordinator relayed them, 2026-11-29; the ellipsis is the relay's.) On a small client-side position tracker
for rooms MUME gives no id, the user said "if needed".

## Context
The user is moving MMapper to a stripped "core backend" (MMapper branch `exp/core-backend`, its `CORE-BACKEND.md`):
MMapper keeps networking, GMCP and parsing; its map and its position syncing go. The core backend's
`MMapper.Map.Position` carries only `serverId` (left out when MUME gives none), `name`, `area`, `terrain` and
`exits` `{dir: {serverId?, hidden?}}`; `id`, `externalId`, `fingerprint`, `layout` and `ridable` are gone, as are
`externalId` in `MMapper.Room.Contents` and `MMapper.Weather.Ground` and the map identity (`mapLoaded`, `mapName`,
`mapRooms`, `mapGeneration`) in `MMapper.Session.State`. Until then the client fell back to MMapper's map id and its
fingerprint for rooms without a MUME id, and compared MMapper's map with the loaded export.

## Decision
- A live position names its room by `serverId` alone, resolved in mume3d's own baked map (`MapMatch.resolve_room()`).
  A position without one places no body: the body stays unconfirmed in the room it was last placed in until MUME
  names a room again.
- The client reads none of `externalId`, `fingerprint`, `layout`, the session `id`, or MMapper's map identity, from
  either backend; architecture_smoke "mmapper_map_identity" forbids the field names in src/ and tools/ (ratchet 0).
- Whatever the client needs of a room comes from its own map by that id: riding (the `ridable` field of the room and
  of the rooms behind its exits) included.
- Positions without an id are still told apart for bookkeeping (`MumeLink.room_token()`: a hash of what the position
  shows), never resolved to a map room by it.

## Why
MMapper's map sync is not trusted, and the map belongs to mume3d now; MUME's own id outlasts every export.

## Consequences
- The client works against both backends: the older one's extra fields are ignored.
- Rooms of the map without a MUME id (958 of the 30,035 of the store's 2026-11-25 export) cannot be placed live. A client-side tracker (last
  placed room + the move made + the map's exits) is the remedy if needed; not built.
- The baked map's own keys (`mume:`, `fp:`, `local:` in overlays and profiles, RoomKey) are unchanged: they name rooms
  of mume3d's map, not MMapper's live state.
- The Log's troll-sunrise and cloud lines arrive ranked regardless of outdoors in the core backend; the client does not
  judge outdoors for them yet.

## Sources
MMapper `exp/core-backend` CORE-BACKEND.md; src/runtime/session/map_match.gd; src/runtime/session/mume_link.gd;
docs/specs/mmapper_frontend_protocol_spec.md (section 12.5 and the Changes line); the coordinator's brief, 2026-11-29.
