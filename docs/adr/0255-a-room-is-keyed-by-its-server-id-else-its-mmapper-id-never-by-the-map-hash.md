# 0255 — A room is keyed by its server id, else its MMapper id; never by the map file's hash or the room's words
Status: accepted
Date: 2026-12-05   Decided by: the user via the coordinator
Tags: overlays, keys, mmapper, architecture   Tickets: FIX.915

## The user's words
> This is wrong. We are only tied to inputs and one and the same game and it's server IDs. inputs are coordinates, facts about rooms. terrains etc. Specific facts we get as inputs. We should never reference the map hash. Well, this will also change when we "seed" the map data soon. And it will be internalized. May be we should do this already.

> Ok, this gets the highest priority.

> For them we write down current mmapper ID, if that works. It will break if someone will load another map, but alas. No other way around.

## Context
94 hand entries (found.json 65, the White Ship's layout, murals, Pandora's drafts) named 31 rooms by
`local:<sha256 of the map file>:<map id>`: any edit of the map file turned them off silently (storage bake-model/PROOF.md
finding 6). 927 more rooms MUME gave no id were keyed `fp:<fingerprint>`, their own words, exits and neighbours' names, so an edit
of those renamed them (Fable's review, storage bake-model/FABLE-REVIEW.md). Whole layers (found.json, readings_light.json,
readings_materials.json) are stamped with the map file's sha256 and dropped on any other file.

## Decision
- A file names a room by `mume:<server id>`; a room MUME gave no id by `mm:<MMapper id>`. One maker: MapCatalogue.stable_key()
  (unserved_key() for the id-less rooms), mirrored by bake/keys.py overlay_keys().
- Never by the map file's hash, never by the room's content. `fp:` and `local:<hash>` are read nowhere (the user: "no old ways should stay"); only
  tools/fix915_rekey.py, the one-off rewrite, knows them.
- `mm:` keys hold within the map's lineage (data/world/map_lineage.json: anchors {map id: server id}). A map of another lineage,
  MMapper's `map compact-ids` (which renumbers every room) and File > Merge (merged-in rooms take new ids) break them: such a key is
  reported unplaced (MapCatalogue.unresolved_keys, a warning in the load; a failure in the overlay check,
  tests/hand_edits_hold_smoke.gd keys_resolve(), tests/test_hand_room_keys.py), never silent.
- No new code or data refers to the map file's hash (tests/test_room_key_stable.py, a ratchet that only shrinks). found.json and
  found_land.json name no map: their answers apply to whatever map their keys bind in, and which answers an edit changes is the
  found refresh's question, never the load's. Stored answers carry no input stamps (the user, 2026-12-05: "results do not have to
  know which inputs exactly caused them"): change is detected at the input and at the result.

## Why
The user: the project is tied to its inputs and the one game and its server ids; "We should never reference the map hash".
MMapper keeps a room's id across saves and exports of one map: XmlMapStorage writes each room's own ExternalRoomId (`id`) and reads
it back; the .mm2 the same; a new room takes the next free id (Remapping::addNew). The two stored exports compared (2026-09-20 and
2026-11-25) keep all 29,991 ids, 29,971 with the same words.

## Consequences
- 18,537 keys in 250 files rewritten once (tools/fix915_rekey.py); procedural looks of the 958 rooms are seeded from their new key.
- Reading another player's map, or after `map compact-ids`, the `mm:` lines are unplaced and listed; tools/map_rekey.py re-keys an
  export of the same map grown (rooms gaining server ids move to `mume:`).
- Open: the per-file stamps (found.json, readings_light, readings_materials, and the code listed in tests/test_room_key_stable.py)
  go with the per-entry stamps of stored answers. The space-id rule (an id given once, stored, matched only exactly) is the user's
  too and is Bake reshaping's to record.

## Sources
FIX.915; storage bake-model/PROOF.md (findings 6, 7), bake-model/FABLE-REVIEW.md; the coordinator's notes, 2026-12-05.

## Addendum 2026-12-05 — a key's source decides whether an `mm:` key binds (FIX.941)
Decided by FIX.915's owner via the coordinator, from the user's words above ("It will break if someone will load another map, but
alas"). Seen: a test's made-up map (too few anchors to check, "unchecked") bound the shipped layers' `mm:3`, `mm:4`, `mm:12`,
`mm:13` (Blue Mountains rooms) to its own rooms 3, 4, 12, 13 and pulled them into space:dum-khazdul (body_scale_smoke red).
- The same `mm:` text names two rooms on a map not of the lineage, so the key's source is said where it is read: RoomKey.Source,
  the one parameter of MapCatalogue.room_of_key() (and SpaceIds.bound_key(), RoomKey.resolve(), OverlayKeys' bind_*()).
- SHIPPED (MapOverlay.DEFAULTS and every other res://data file; the default where no source is said): its `mm:` keys bind only
  on a map check_lineage() found of data/world/map_lineage.json's lineage ("same"). On "other" and on "unchecked" they name
  nothing and are reported in MapCatalogue.unresolved_keys.
- OWN (a file of the loaded map itself: a test's own layers, a user's file): its `mm:` keys bind to that map's room of the id,
  whatever its lineage.
- A load says the source per layer in one place, OverlayIO.key_source() (shipped stack or not), used by OverlayIO.merge_layer()
  and OverlayProvenance (the found tool asks it for its found file). A key still stored after the merge is read as SHIPPED, so a post-merge reader never binds what the
  merge left unbound. bake/keys.py resolver(own=) mirrors it. Tests: tests/overlay_keys_smoke.gd, tests/test_room_keys.py.
