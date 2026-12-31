class_name RoomKey
extends RefCounted
const LapSpy_room_key = preload("res://tools/lap_spy.gd")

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
	LapSpy_room_key.lap("room_key:60")
	if key.begins_with(SERVER_PREFIX):
		LapSpy_room_key.lap("room_key:61")
		return Kind.SERVER
	LapSpy_room_key.lap("room_key:62")
	if key.begins_with(LOCAL_PREFIX):
		LapSpy_room_key.lap("room_key:63")
		return Kind.LOCAL
	LapSpy_room_key.lap("room_key:64")
	if key.begins_with(MAP_PREFIX):
		LapSpy_room_key.lap("room_key:65")
		return Kind.MAP_WORD
	LapSpy_room_key.lap("room_key:66")
	if key.begins_with(LINEAGE_PREFIX):
		LapSpy_room_key.lap("room_key:67")
		return Kind.LINEAGE
	LapSpy_room_key.lap("room_key:68")
	return Kind.MAP_ID

static func is_room_key(text: String) -> bool:
	LapSpy_room_key.lap("room_key:71")
	return kind_of(text) in [Kind.SERVER, Kind.LINEAGE, Kind.LOCAL] and text.find(":") < text.length() - 1

static func every_key(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	LapSpy_room_key.lap("room_key:74")
	var keys: PackedStringArray = []
	LapSpy_room_key.lap("room_key:75")
	if catalogue == null or not catalogue.room_table.has(id):
		LapSpy_room_key.lap("room_key:76")
		return keys
	LapSpy_room_key.lap("room_key:77")
	var server_id: String = catalogue.room_table.server_of(id)
	LapSpy_room_key.lap("room_key:78")
	if not server_id.is_empty():
		LapSpy_room_key.lap("room_key:79")
		keys.append(server(server_id))
	LapSpy_room_key.lap("room_key:80")
	if catalogue.lineage_state == "same":
		LapSpy_room_key.lap("room_key:81")
		keys.append(MapCatalogue.lineage_key(id))
	LapSpy_room_key.lap("room_key:82")
	keys.append(LOCAL_PREFIX + id)
	LapSpy_room_key.lap("room_key:83")
	keys.append(id)
	LapSpy_room_key.lap("room_key:84")
	return keys

## The key of the room MUME knows as `server_id`.
static func server(server_id: String) -> String:
	LapSpy_room_key.lap("room_key:88")
	return SERVER_PREFIX + server_id

## The server id a `mume:` key holds; the key itself where it is not one.
static func server_id_of(key: String) -> String:
	LapSpy_room_key.lap("room_key:92")
	return key.trim_prefix(SERVER_PREFIX)

## A room's key in memory: its MUME id where it has one, else its map id.
static func memory(server_id: String, id: String) -> String:
	LapSpy_room_key.lap("room_key:96")
	return SERVER_PREFIX + server_id if not server_id.is_empty() else id

static func of(catalogue: MapCatalogue, id: String, purpose: Purpose) -> String:
	LapSpy_room_key.lap("room_key:99")
	var server_id: String = catalogue.room_table.server_of(id) if catalogue.room_table.has(id) else ""
	LapSpy_room_key.lap("room_key:100")
	match purpose:
		Purpose.PORTABLE:
			LapSpy_room_key.lap("room_key:102")
			return catalogue.stable_key(id)
		Purpose.PROFILE:
			LapSpy_room_key.lap("room_key:104")
			return SERVER_PREFIX + server_id if not server_id.is_empty() else LOCAL_PREFIX + id
	LapSpy_room_key.lap("room_key:105")
	return memory(server_id, id)

## The map id the profile's `local:<map id>` (or a bare map id) names; "" for a `local:` with a colon after it (the
## overlay's old `local:<hash>:<id>`), which is rejected here, not read as an id with a colon in it.
static func profile_id(key: String) -> String:
	LapSpy_room_key.lap("room_key:110")
	var id: String = key.trim_prefix(LOCAL_PREFIX)
	LapSpy_room_key.lap("room_key:111")
	return "" if id.contains(":") else id

static func resolve(catalogue: MapCatalogue, key: String, purpose: Purpose = Purpose.PORTABLE, source: Source = Source.SHIPPED) -> String:
	LapSpy_room_key.lap("room_key:114")
	if catalogue == null:
		LapSpy_room_key.lap("room_key:115")
		return ""
	LapSpy_room_key.lap("room_key:116")
	match kind_of(key):
		Kind.SERVER:
			LapSpy_room_key.lap("room_key:118")
			return catalogue.room_table.by_server(key.trim_prefix(SERVER_PREFIX))
		Kind.LINEAGE:
			LapSpy_room_key.lap("room_key:120")
			return catalogue.room_of_key(key, source) if purpose != Purpose.PROFILE else ""
		Kind.LOCAL:
			LapSpy_room_key.lap("room_key:122")
			if purpose == Purpose.PROFILE:
				LapSpy_room_key.lap("room_key:123")
				var id: String = profile_id(key)
				LapSpy_room_key.lap("room_key:124")
				return id if catalogue.room_table.has(id) else ""
			LapSpy_room_key.lap("room_key:125")
			return catalogue.room_of_key(key)
		Kind.MAP_WORD:
			LapSpy_room_key.lap("room_key:127")
			var named: String = key.trim_prefix(MAP_PREFIX)
			LapSpy_room_key.lap("room_key:128")
			return named if catalogue.room_table.has(named) else ""
	LapSpy_room_key.lap("room_key:129")
	return key if purpose != Purpose.PROFILE and catalogue.room_table.has(key) else ""
