class_name RoomKey
extends RefCounted

# The one place that says how a room is named by a key, and which key serves which purpose (ARCH.12). The keys
# themselves are older than this file and unchanged: `mume:<server id>`, `fp:<fingerprint>`, `local:<export's hash>:<map
# id>` (the overlay's), `local:<map id>` (the profile's and the knowledge's, a different thing under the same word: see
# profile_id()), and the map's own id. A reader asks here for the kind of a key, makes a room's key for a purpose, and
# resolves a key against a map; it writes no prefix and parses no key itself (tests/architecture_smoke.gd, `room_id`
# and the cross-checks of tests/overlay_keys_smoke.gd). The same rules in Python are bake/keys.py; the fixture
# tests/fixtures/room_keys.json holds both to the keys, and MMapper's RoomFingerprint to the fingerprints.
#
# Threads: nothing here keeps state; the catalogue's own locks are the only ones taken (MapCatalogue.room_of_key()).

## What a key names its room by.
enum Kind {
	## The map file's own id (a bare number), or anything that is none of the others.
	MAP_ID,
	## `mume:<server id>`: MUME's own id, which outlasts every export.
	SERVER,
	## `fp:<fingerprint>`: what the room shows, for a room MUME gave no id.
	FINGERPRINT,
	## `local:...`: the overlay's `local:<hash>:<id>` or the profile's `local:<id>` (profile_id()).
	LOCAL,
	## `map:<id>`: the geometry editor's word for a map id, typed by hand and never stored.
	MAP_WORD,
}

## What a key is for.
enum Purpose {
	## Held in memory by the layout and the overlay once read: the game's id where there is one, else the map id.
	MEMORY,
	## Written in a file that has to outlast an export of the map (`mume:`, `fp:`, else `local:<hash>:<id>`).
	PORTABLE,
	## The profile's and the knowledge's: `mume:<id>` where there is one, else `local:<map id>`, without the hash.
	PROFILE,
}

## How a room key names the game's own id.
const SERVER_PREFIX: String = "mume:"
const FINGERPRINT_PREFIX: String = "fp:"
const LOCAL_PREFIX: String = "local:"
const MAP_PREFIX: String = "map:"

static func kind_of(key: String) -> Kind:
	if key.begins_with(SERVER_PREFIX):
		return Kind.SERVER
	if key.begins_with(FINGERPRINT_PREFIX):
		return Kind.FINGERPRINT
	if key.begins_with(LOCAL_PREFIX):
		return Kind.LOCAL
	if key.begins_with(MAP_PREFIX):
		return Kind.MAP_WORD
	return Kind.MAP_ID

## The key of the room MUME knows as `server_id`.
static func server(server_id: String) -> String:
	return SERVER_PREFIX + server_id

## The server id a `mume:` key holds; the key itself where it is not one.
static func server_id_of(key: String) -> String:
	return key.trim_prefix(SERVER_PREFIX)

## A room's key in memory: its MUME id where it has one, else its map id.
static func memory(server_id: String, id: String) -> String:
	return SERVER_PREFIX + server_id if not server_id.is_empty() else id

## The key of room `id` of `catalogue` for `purpose` (the Purpose values above). PORTABLE is what a file keys the
## room by and what its procedural appearance is seeded from (OverlayKeys.stable_key()): `mume:<server id>`, else
## `fp:<fingerprint>`, else for the few rooms alike even in their neighbours' descriptions `local:<export's hash>:<id>`.
static func of(catalogue: MapCatalogue, id: String, purpose: Purpose) -> String:
	var server_id: String = str(catalogue.rooms[id].get("server_id", "")) if catalogue.rooms.has(id) else ""
	match purpose:
		Purpose.PORTABLE:
			if not server_id.is_empty():
				return SERVER_PREFIX + server_id
			var stored: String = catalogue.fingerprint_key(id)
			return stored if not stored.is_empty() else LOCAL_PREFIX + catalogue.source_hash + ":" + id
		Purpose.PROFILE:
			return SERVER_PREFIX + server_id if not server_id.is_empty() else LOCAL_PREFIX + id
	return memory(server_id, id)

## The map id the profile's `local:<map id>` (or a bare map id) names; "" for the overlay's `local:<hash>:<id>`,
## which is another scheme under the same word and is rejected here, not read as an id with a colon in it.
static func profile_id(key: String) -> String:
	var id: String = key.trim_prefix(LOCAL_PREFIX)
	return "" if id.contains(":") else id

## The map id `key` names in `catalogue`, or "". `purpose` says which scheme a `local:` key is of: PORTABLE and MEMORY read
## the overlay's (`local:<export's hash>:<id>`, which names a room only in the export it was made against), PROFILE
## the profile's (`local:<map id>`). A bare key is a map id for MEMORY and PORTABLE, and names nothing for PROFILE.
static func resolve(catalogue: MapCatalogue, key: String, purpose: Purpose = Purpose.PORTABLE) -> String:
	if catalogue == null:
		return ""
	match kind_of(key):
		Kind.SERVER:
			return str(catalogue.server_ids.get(key.trim_prefix(SERVER_PREFIX), ""))
		Kind.FINGERPRINT:
			return catalogue.room_of_key(key) if purpose != Purpose.PROFILE else ""
		Kind.LOCAL:
			if purpose == Purpose.PROFILE:
				var id: String = profile_id(key)
				return id if catalogue.rooms.has(id) else ""
			return catalogue.room_of_key(key)
		Kind.MAP_WORD:
			var named: String = key.trim_prefix(MAP_PREFIX)
			return named if catalogue.rooms.has(named) else ""
	return key if purpose != Purpose.PROFILE and catalogue.rooms.has(key) else ""
