class_name RoomKey
extends RefCounted

# The one place that says how a room is named by a key, and which key serves which purpose (ARCH.12). The keys
# are `mume:<server id>` and `mm:<MMapper id>` (the overlay's for a room MUME gave no id, MapCatalogue.unserved_key(),
# FIX.915), `local:<map id>` (the profile's and the knowledge's: see profile_id()), and the
# map's own id. The overlay's old `local:<export's hash>:<map id>` is gone (FIX.915): it named a room
# only in one file, so any edit of any room turned its lines off; MapCatalogue.room_of_key() answers it with nothing, loudly. A reader asks here for the kind of a key, makes a room's key for a purpose, and
# resolves a key against a map; it writes no prefix and parses no key itself (tests/architecture_smoke.gd, `room_id`
# and the cross-checks of tests/overlay_keys_smoke.gd). The same rules in Python are bake/shared/keys.py; the fixture
# tests/fixtures/room_keys.json holds both to the keys, and MMapper's RoomFingerprint to the fingerprints.
#
# Threads: nothing here keeps state; the catalogue's own locks are the only ones taken (MapCatalogue.room_of_key()).

## What a key names its room by.
enum Kind {
	## The map file's own id (a bare number), or anything that is none of the others.
	MAP_ID,
	## `mume:<server id>`: MUME's own id, which outlasts every export.
	SERVER,
	## `local:<id>`: the profile's (profile_id()).
	LOCAL,
	## `map:<id>`: the geometry editor's word for a map id, typed by hand and never stored.
	MAP_WORD,
	## `mm:<MMapper id>`: the overlay's key of a room MUME gave no id, good within the map's lineage
	## (MapCatalogue.unserved_key(), check_lineage(), data/world/map_lineage.json).
	LINEAGE,
}

## Where a stored key was written, which decides whether an `mm:<MMapper id>` key binds (FIX.941, ADR 0255 addendum): the
## same text names two rooms on a map not of data/world/map_lineage.json's lineage. MapCatalogue.room_of_key() is the one
## reader of it; a load says it per layer (OverlayIO.key_source()).
enum Source {
	## The shipped data (MapOverlay.DEFAULTS, every other res://data file): its `mm:` keys are of the lineage file's lineage
	## and bind only on a map checked to be of it (MapCatalogue.lineage_state "same"); on any other ("other", "unchecked":
	## a test's made-up map) they name nothing, loudly. The default wherever the key's source is not said.
	SHIPPED,
	## A file of the loaded map itself (a test's own layers, a user's own file): its `mm:` keys are that map's ids and bind
	## whatever its lineage.
	OWN,
}

## What a key is for.
enum Purpose {
	## Held in memory by the layout and the overlay once read: the game's id where there is one, else the map id.
	MEMORY,
	## Written in a file that has to outlast an export of the map (`mume:`, else MapCatalogue.unserved_key()).
	PORTABLE,
	## The profile's and the knowledge's: `mume:<id>` where there is one, else `local:<map id>`, without the hash.
	PROFILE,
}

## How a room key names the game's own id.
const SERVER_PREFIX: String = "mume:"
const LOCAL_PREFIX: String = "local:"
const MAP_PREFIX: String = "map:"
const LINEAGE_PREFIX: String = "mm:"

static func kind_of(key: String) -> Kind:
	if key.begins_with(SERVER_PREFIX):
		return Kind.SERVER
	if key.begins_with(LOCAL_PREFIX):
		return Kind.LOCAL
	if key.begins_with(MAP_PREFIX):
		return Kind.MAP_WORD
	if key.begins_with(LINEAGE_PREFIX):
		return Kind.LINEAGE
	return Kind.MAP_ID

static func is_room_key(text: String) -> bool:
	return kind_of(text) in [Kind.SERVER, Kind.LINEAGE, Kind.LOCAL] and text.find(":") < text.length() - 1

static func every_key(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var keys: PackedStringArray = []
	if catalogue == null or not catalogue.rooms.has(id):
		return keys
	var server_id: String = str(catalogue.rooms[id].get("server_id", ""))
	if not server_id.is_empty():
		keys.append(server(server_id))
	if catalogue.lineage_state == "same":
		keys.append(MapCatalogue.lineage_key(id))
	keys.append(LOCAL_PREFIX + id)
	keys.append(id)
	return keys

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
## MapCatalogue.unserved_key() (MapCatalogue.stable_key() is the one maker; FIX.915: never the map file's hash).
static func of(catalogue: MapCatalogue, id: String, purpose: Purpose) -> String:
	var server_id: String = str(catalogue.rooms[id].get("server_id", "")) if catalogue.rooms.has(id) else ""
	match purpose:
		Purpose.PORTABLE:
			return catalogue.stable_key(id)
		Purpose.PROFILE:
			return SERVER_PREFIX + server_id if not server_id.is_empty() else LOCAL_PREFIX + id
	return memory(server_id, id)

## The map id the profile's `local:<map id>` (or a bare map id) names; "" for a `local:` with a colon after it (the
## overlay's old `local:<hash>:<id>`), which is rejected here, not read as an id with a colon in it.
static func profile_id(key: String) -> String:
	var id: String = key.trim_prefix(LOCAL_PREFIX)
	return "" if id.contains(":") else id

## The map id `key` names in `catalogue`, or "". `local:` is the profile's (`local:<map id>`) for PROFILE; for PORTABLE and
## MEMORY it is the overlay's old `local:<hash>:<id>`, which names nothing now (MapCatalogue.room_of_key() says so).
## `mm:<map id>` is the overlay's, resolved by the catalogue as `source` binds it (MapCatalogue.room_of_key()). A bare key
## is a map id for MEMORY and PORTABLE, and names nothing for PROFILE.
static func resolve(catalogue: MapCatalogue, key: String, purpose: Purpose = Purpose.PORTABLE, source: Source = Source.SHIPPED) -> String:
	if catalogue == null:
		return ""
	match kind_of(key):
		Kind.SERVER:
			return str(catalogue.server_ids.get(key.trim_prefix(SERVER_PREFIX), ""))
		Kind.LINEAGE:
			return catalogue.room_of_key(key, source) if purpose != Purpose.PROFILE else ""
		Kind.LOCAL:
			if purpose == Purpose.PROFILE:
				var id: String = profile_id(key)
				return id if catalogue.rooms.has(id) else ""
			return catalogue.room_of_key(key)
		Kind.MAP_WORD:
			var named: String = key.trim_prefix(MAP_PREFIX)
			return named if catalogue.rooms.has(named) else ""
	return key if purpose != Purpose.PROFILE and catalogue.rooms.has(key) else ""
