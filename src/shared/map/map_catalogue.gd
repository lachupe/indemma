class_name MapCatalogue
extends RefCounted

# No scene nodes or visual coordinates: safe to construct on the loader thread.
var rooms: Dictionary[String, Dictionary] = {}
var server_ids: Dictionary[String, String] = {}
var cells: Dictionary[Vector3i, Array] = {}
var source_path: String = ""
var source_hash: String = ""
var xml_version: String = ""
var error: String = ""
var warnings: Array[String] = []
var load_ms: int = 0
## The natural places' floor terrains by room (PlaceFloor.table()), made once on first asking, under its mutex: the
## build's threads ask it.
var place_floors: Variant = null
## The rooms the overlay the map is laid out for states under the open sky, by map id (MapOverlay.open_skies(), set by LayoutPipeline
## before the spaces): PlaceFloor.natural_terrain() reads it each time (FIX.266), for every layout of the map alike. Empty with no overlay.
var open_skies: Dictionary = {}
## The rooms a hand stands a building model over, by map id: {id: the model's path} (MapOverlay.house_models(), set by LayoutPipeline with
## the open skies). Their floor is the land's, levelled by the bake under the model (GroundHeight.built_floor(), FIX.668). Empty with no overlay.
var house_floors: Dictionary = {}
## The rooms whose own entry, every layer merged, states the walls natural rock (`masonry` "natural": MapOverlay.rock_floors(), set by
## LayoutPipeline with the open skies): their floor is the rock's too, a cavern's, whatever terrain the map gives them (PlaceFloor,
## FIX.537). Empty with no overlay.
var rock_floors: Dictionary = {}
var place_floor_lock := Mutex.new()
## The street rooms of the map's cities (city_street()), made once: {map id: true}. null until asked.
var _city_streets: Variant = null
var _city_lock := Mutex.new()
## A city has at least this many CITY rooms joined by exits (bake/town_houses.py CITY_MIN: the same rule, ADR 0128; Bree 74, Tharbad 100;
## the Dunlending village 22 is no city).
const CITY_MIN: int = 30
## The map's infomarks: labels, lines and arrows a mapper placed on the map rather than in a room, each
## {"type" (TEXT, LINE, ARROW), "class", "text", "angle" (a text's turn in degrees, anticlockwise), "at": pos1 and,
## where the file gives one, "to": pos2, Vector3 in room cells}. MMapper keeps their positions in hundredths of a room,
## measured from a room's south-west corner (its square spans x..x+1, y..y+1); "to" is left out where it equals "at".
var markers: Array[Dictionary] = []
## The MOB infomarks -- "Balrog", "Witch-King", "Treebeard" -- by the room each stands nearest, on
## its own level and within MARK_REACH rooms. Where a notable is usually found; for the editor and
## for matching, never drawn in play.
var mob_marks: Dictionary[String, PackedStringArray] = {}
const MARK_REACH: float = 3.5
## Where each room is drawn and which rooms stand beside it (MapLayout, docs/current/map-layout.md, "Frames and local spaces"). Made
## with the catalogue, on the loader thread, over the catalogue's own rooms and cells, so it holds
## every room indexed later too. With no local spaces it is the identity: MMapper's grid.
var layout: MapLayout
## What the profile has discovered, which is what the views may draw while Discovery mode is on
## (DiscoveryPolicy). The catalogue itself stays the whole map for matching positions and walking.
var discovery: DiscoveryPolicy = DiscoveryPolicy.new()
## Which rooms are a maze's (MazeRule): the one rule the exit lines, the far ways and the exit warnings read, with
## what it worked out kept for this map. LayoutPipeline.commit() tells it the overlay the map is laid out for.
var maze: MazeRule

## A room's fingerprint (room_fingerprint()) names a room MUME gave no id across exports of the map,
## which number the rooms afresh (docs/current/map-layout.md, "The grid and the catalogue"). MMapper computes the same, byte for
## byte, for its export's `fingerprint` attribute and MMapper.Map.Position's `fingerprint`. It is the
## first twelve lower-case hex characters of the SHA-256, over UTF-8, of these joined by line breaks:
## the room's name; its description as the XML holds it, line endings as in the file; its terrain as
## the XML writes it; the directions of its exits as their initials, sorted ("E,N,S,U") and joined by
## commas; and, for each of those exits in that order, the name of the room it leads to, "" where it
## leads to none. A missing description or terrain is "", and the XML's entities are decoded first.
## An exit counts if it is north, south, east, west, up or down and not marked NO_EXIT, with a <to> or
## without; an exit to several rooms names the room of its first <to>, which is the lowest map id.
## MMapper's "unknown" direction is left out. An export whose <room> carries the attribute is taken at
## its word.
const FINGERPRINT_LETTERS: Dictionary[String, String] = {"north": "N", "south": "S", "east": "E", "west": "W", "up": "U", "down": "D"}
const FINGERPRINT_LENGTH: int = 12
## How a room without a MUME id is keyed where a key has to outlast an export (stable_key(), unserved_key()): never by the map
## file (the old `local:<sha256>:<id>` named a room only in one file, so any edit of any room turned its lines off; FIX.915).
## "mm:" and the map id is MMapper's `ExternalRoomId`, written as the XML's `id` and the .mm2's room id, kept across saves and
## exports of one map and renumbered only by MMapper's explicit `_map compact`; good within the map's lineage (check_lineage()).
const LINEAGE_PREFIX: String = RoomKey.LINEAGE_PREFIX
## The lineage the `mm:` keys of data/ are of: {"lineage", "anchors": {map id: server id}} (bake/keys.py LINEAGE_FILE).
const LINEAGE_FILE: String = "res://data/world/map_lineage.json"
## check_lineage(): a map holding fewer anchors than this is too small to judge (a test's made-up map: "unchecked"); of
## those it holds, at least LINEAGE_SHARE must carry the anchor's server id, else the map is of another lineage.
const LINEAGE_MIN_ANCHORS: int = 8
const LINEAGE_SHARE: float = 0.75
## How this map stands against LINEAGE_FILE (check_lineage()): "same", "other" or "unchecked" (no record, a map built room
## by room, or too few anchors in it); and why. The shipped data's `mm:` keys name rooms only on "same" (room_of_key()).
var lineage_state: String = "unchecked"
var lineage_why: String = ""
## Every stored key room_of_key() was asked and could not resolve here, with why: a hand line on it applies to nothing.
## The first UNRESOLVED_TOLD are also pushed as warnings (FIX.915: never silent); tests/hand_edits_hold_smoke.gd fails
## on an `mm:` or `local:` one.
var unresolved_keys: Dictionary[String, String] = {}
const UNRESOLVED_TOLD: int = 8
## How many of the export's rooms carried MMapper's own `fingerprint`, and how the keys of the rooms
## without a MUME id came out (index_fingerprints()): {"rooms", "unique", "extended", "ambiguous",
## "ambiguous_rooms"}, "unique" keyed by their own fingerprint and "extended" by the one with their
## neighbours' descriptions counted.
var fingerprints_carried: int = 0
var fingerprint_census: Dictionary = {}
## The fingerprints worked out or carried, by room; the keys of the rooms without a MUME id, and the room
## each names; and every room by its fingerprint, made the first time a room is looked up by one. Each is
## made again once rooms were added (a map built room by room, as the tests build theirs).
var _fingerprints: Dictionary[String, String] = {}
var _keys: Dictionary[String, String] = {}
var _keys_for: int = -1
var _by_fingerprint: Dictionary[String, Array] = {}
var _by_fingerprint_for: int = -1
## The keys are made on the loader thread and read on the main thread and the editor's worker: made under
## this, and only read after.
var _fingerprint_lock := Mutex.new()

## What readers worked out from this map and keep with it (ARCH.27: RoomWays' ways, RoomFacts' climbed rooms), by table, then
## key. The memo lives and dies with its map, so none holds a freed map's id and nothing is evicted by count; any thread
## fills it, each use behind this one lock (a reading is worked out outside it).
var _derived: Dictionary = {}
var _memo_lock := Mutex.new()

## What `table` kept under `key`, or null.
func derived_get(table: StringName, key: Variant) -> Variant:
	_memo_lock.lock()
	var kept: Variant = (_derived.get(table, {}) as Dictionary).get(key)
	_memo_lock.unlock()
	return kept

## Keeps `value` under `key` in `table` unless another thread kept one first, and answers what is kept: of two threads
## reading the same thing at once the first to keep it wins, and the other hands back what it kept.
func derived_keep(table: StringName, key: Variant, value: Variant) -> Variant:
	_memo_lock.lock()
	if not _derived.has(table):
		_derived[table] = {}
	var memo: Dictionary = _derived[table]
	if memo.has(key):
		value = memo[key]
	else:
		memo[key] = value
	_memo_lock.unlock()
	return value

## Keeps `value` under `key` in `table`, in place of what was there.
func derived_set(table: StringName, key: Variant, value: Variant) -> void:
	_memo_lock.lock()
	if not _derived.has(table):
		_derived[table] = {}
	(_derived[table] as Dictionary)[key] = value
	_memo_lock.unlock()

## Whether a room may be shown on the maps, in the search, the menus and the room panel: always with
## Discovery mode off, and once entered with it on.
func mapped(id: String) -> bool:
	return rooms.has(id) and discovery.mapped(id)

## Whether a room may be built in detail: mapped or just seen, never a deathtrap (2026-11-22: only its land shows; the post stands beside it).
func drawn(id: String) -> bool:
	return rooms.has(id) and discovery.drawn(id) and not deathtrap(id)

func deathtrap(id: String) -> bool:
	return "DEATHTRAP" in ((rooms.get(id, {}) as Dictionary).get("fields", {}) as Dictionary).get("loadflag", [])

## Whether room `id` is a street of a city (FEAT.116, ADR 0128: no small cottages in cities): a CITY room in a group of at least CITY_MIN
## CITY rooms joined by exits, every exit read both ways and secret or not (bake/town_houses.py cities(), the bake's rule for the props and the
## town sides; this is its street part, for what the client's stages decide, DoorLook.entrance_model_of()).
func city_street(id: String) -> bool:
	_city_lock.lock()
	if _city_streets == null:
		_city_streets = _make_city_streets()
	var streets: Dictionary = _city_streets
	_city_lock.unlock()
	return streets.has(id)

func _make_city_streets() -> Dictionary:
	var near: Dictionary = {}
	for id: String in rooms:
		if field(id, "terrain", "") != "CITY":
			continue
		for direction: Variant in (rooms[id].get("exits", {}) as Dictionary):
			for target: String in ExitRule.of_room(rooms, id, str(direction)):
				if target != id and rooms.has(target) and field(target, "terrain", "") == "CITY":
					if not near.has(id): near[id] = {}
					if not near.has(target): near[target] = {}
					(near[id] as Dictionary)[target] = true
					(near[target] as Dictionary)[id] = true
	var out: Dictionary = {}
	var seen: Dictionary = {}
	for start: String in rooms:
		if seen.has(start) or field(start, "terrain", "") != "CITY":
			continue
		var group: Array[String] = [start]
		seen[start] = true
		var at: int = 0
		while at < group.size():
			for next: String in (near.get(group[at], {}) as Dictionary):
				if not seen.has(next):
					seen[next] = true
					group.append(next)
			at += 1
		if group.size() >= CITY_MIN:
			for id: String in group:
				out[id] = true
	return out

## A room's exits as they are drawn and listed: without the secret doors not found yet.
func exits_of(id: String) -> Dictionary:
	if not BuildClock.on:
		return _exits_of_body(id)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _exits_of_body(id)
	BuildClock.leave(&"catalogue.exits_of", clock_at)
	return result

func _exits_of_body(id: String) -> Dictionary:
	return discovery.exits(self, id) if rooms.has(id) else {}

## The rooms an exit leads to as far as the character knows the exit: none through a secret not found.
func known_targets(id: String, direction: String) -> Array[String]:
	return discovery.known_targets(self, id, direction) if rooms.has(id) else []

## The thresholds and word lists the space rules, the layout and the sky rule read (data/world/rule_settings.json),
## read once, when the catalogue is made, and only read after: its layout, the SpaceRules over it and the SkyRule
## asked about it hold this one.
var rule_settings: RuleSettings = RuleSettings.load_file()

func _init() -> void:
	layout = MapLayout.new(self)
	maze = MazeRule.new(self)

const SHARED_WITH_SIBLING: Array[String] = ["rooms", "server_ids", "cells", "source_path", "source_hash", "xml_version",
	"warnings", "load_ms", "markers", "mob_marks", "fingerprints_carried", "fingerprint_census", "_fingerprints", "_keys",
	"_keys_for", "_by_fingerprint", "_by_fingerprint_for", "_fingerprint_lock", "rule_settings", "lineage_state",
	"lineage_why", "unresolved_keys"]

## Another catalogue of the same map, read once: the rooms and what was read with them shared, with a layout, a
## Discovery policy and a maze rule of its own. For laying one map out several ways without parsing the file for each
## (LayoutPipeline.relayout() on it, tools/map_report.gd's load_map_again(): the parse is
## 7 of a load's ~22 s on adra.xml).
func sibling() -> MapCatalogue:
	var other := MapCatalogue.new()
	for field: String in SHARED_WITH_SIBLING:
		other.set(field, get(field))
	# Made again over the shared rooms: _init() made them over the empty tables just replaced, which they keep.
	other.layout = MapLayout.new(other)
	other.maze = MazeRule.new(other)
	return other

const COUNT_EVERY: int = 500

func load_map(path: String, counter: Callable = Callable(), parallel: bool = true) -> bool:
	var started: int = Time.get_ticks_msec()
	source_path = path
	if not MapSeed.is_seed(path):
		return fail("Cannot open map: " + path)
	var head: MapSeed.Parsed = MapSeed.parse_items(FileAccess.get_file_as_string(path.path_join(MapSeed.MAP_FILE)), MapSeed.MAP_FILE)
	if not head.error.is_empty():
		return fail(head.error)
	for item: Array in head.items:
		if item[0] == "version":
			xml_version = item[1]
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	var map_bytes: PackedByteArray = FileAccess.get_file_as_bytes(path.path_join(MapSeed.MAP_FILE))
	_hash_file(hashing, MapSeed.MAP_FILE, map_bytes)
	var markers_path: String = path.path_join(MapSeed.MARKERS_FILE)
	if FileAccess.file_exists(markers_path):
		var marker_bytes: PackedByteArray = FileAccess.get_file_as_bytes(markers_path)
		_hash_file(hashing, MapSeed.MARKERS_FILE, marker_bytes)
		var marks: MapSeed.Parsed = MapSeed.parse_markers(marker_bytes.get_string_from_utf8(), MapSeed.MARKERS_FILE)
		if not marks.error.is_empty():
			return fail(marks.error)
		for marker: Dictionary in marks.items:
			markers.append(marker)
	var files: PackedStringArray = MapSeed.room_files(path)
	var texts: Array[PackedByteArray] = []
	for file: String in files:
		texts.append(FileAccess.get_file_as_bytes(file))
		_hash_file(hashing, MapSeed.ROOMS_FOLDER + "/" + file.get_file(), texts[-1])
	var parsed: Array[MapSeed.Parsed] = []
	parsed.resize(files.size())
	if parallel and FanOut.may_fan_out() and files.size() > 1:
		FanOut.run(MapCatalogue._parse_file.bind(files, texts, parsed), files.size(), "MapCatalogue seed files")
	else:
		for k: int in range(files.size()):
			_parse_file(k, files, texts, parsed)
	for k: int in range(files.size()):
		if parsed[k] == null:
			return fail("Cannot read " + files[k])
		if not parsed[k].error.is_empty():
			return fail(parsed[k].error)
		var block: String = files[k].get_file().get_basename()
		for room: Dictionary in parsed[k].rooms:
			var id: String = room["room_id"]
			if not block.is_valid_int() or int(id) / MapSeed.BLOCK != int(block) or rooms.has(id):
				return fail("Missing, invalid or duplicate local room ID: %s (%s)" % [id, files[k].get_file()])
			if not index_room(room):
				return false
			if counter.is_valid() and rooms.size() % COUNT_EVERY == 0:
				counter.call(rooms.size())
	if rooms.is_empty():
		return fail("The map seed holds no room: " + path)
	source_hash = hashing.finish().hex_encode()
	place_mob_marks()
	# The keys of the rooms without a MUME id, here on the loader thread: about 80 ms for the 2,611 of adra.xml.
	index_fingerprints()
	check_lineage()
	load_ms = Time.get_ticks_msec() - started
	return true

static func _parse_file(index: int, files: PackedStringArray, texts: Array[PackedByteArray], parsed: Array[MapSeed.Parsed]) -> void:
	parsed[index] = MapSeed.parse_rooms(texts[index].get_string_from_utf8(), MapSeed.ROOMS_FOLDER + "/" + files[index].get_file())

static func _hash_file(hashing: HashingContext, name: String, bytes: PackedByteArray) -> void:
	hashing.update((name + "\n" + str(bytes.size()) + "\n").to_utf8_buffer())
	hashing.update(bytes)

func index_room(room: Dictionary) -> bool:
	if not room.has("map_position_enu"):
		return fail("Room has no coordinates: " + str(room["room_id"]))
	var id: String = room["room_id"]
	var server: String = room["server_id"]
	if not server.is_empty():
		if not server.is_valid_int() or int(server) < 1 or int(server) >= 4294967295 or str(int(server)) != server or server_ids.has(server):
			return fail("Invalid or duplicate server ID: " + server)
		server_ids[server] = id
	rooms[id] = room
	if not carried_fingerprint(room).is_empty():
		fingerprints_carried += 1
	var pos: Array = room["map_position_enu"]
	var cell := Vector3i(pos[0], pos[1], pos[2])
	if not cells.has(cell):
		cells[cell] = []
	else:
		warnings.append("Multiple rooms at " + str(cell))
	cells[cell].append(id)
	return true

func fail(message: String) -> bool:
	error = message
	return false

## Files each MOB infomark under the room it stands nearest: on its level, within MARK_REACH rooms.
## A mark nowhere near a room is kept in `markers` only.
func place_mob_marks() -> void:
	mob_marks.clear()
	var reach: int = ceili(MARK_REACH)
	for mark: Dictionary in markers:
		if mark["class"] != "MOB" or str(mark["text"]).is_empty():
			continue
		var at: Vector3 = mark["at"]
		var centre := Vector3i(roundi(at.x), roundi(at.y), roundi(at.z))
		var best: String = ""
		var best_distance: float = MARK_REACH
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var cell: Vector3i = centre + Vector3i(x, y, 0)
				for id: Variant in cells.get(cell, []):
					var distance: float = Vector2(cell.x - at.x, cell.y - at.y).length()
					if distance <= best_distance:
						best = str(id)
						best_distance = distance
		if best.is_empty():
			continue
		if not mob_marks.has(best):
			mob_marks[best] = PackedStringArray()
		mob_marks[best].append(str(mark["text"]))

## The MOB infomarks filed under a room.
func marks_of(id: String) -> PackedStringArray:
	return mob_marks.get(id, PackedStringArray())

static func append_field(fields: Dictionary, key: String, value: String) -> void:
	if not fields.has(key):
		fields[key] = []
	fields[key].append(value)

## Files an exit read from the map under its room: whether it is an exit is ExitRule's (FIX.925).
static func finish_exit(room: Dictionary, direction: String, entry: Dictionary) -> void:
	ExitRule.finish_flags(entry["flags"])
	room["exits"][direction] = entry

func coordinate(id: String) -> Vector3i:
	var p: Array = rooms[id]["map_position_enu"]
	return Vector3i(p[0], p[1], p[2])

func field(id: String, key: String, fallback: String = "") -> String:
	if not BuildClock.on:
		return _field_body(id, key, fallback)
	var clock_at: int = BuildClock.enter()
	var result: String = _field_body(id, key, fallback)
	BuildClock.leave(&"catalogue.field", clock_at)
	return result

func _field_body(id: String, key: String, fallback: String = "") -> String:
	return str(rooms[id]["fields"].get(key, [fallback])[0])

## The rooms around one on MMapper's grid, in rings of cells. The window asks the layout's near()
## instead, which keeps to the room's frame.
func neighborhood(id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	var result: Array[String] = [id]
	var origin: Vector3i = coordinate(id)
	# Concentric rings keep the current room first, even with overlapping coordinates.
	for ring: int in range(radius + 1):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				for candidate: String in cells.get(origin + Vector3i(x, y, 0), []):
					if not result.has(candidate) and result.size() < limit:
						result.append(candidate)
	return result

# --- Fingerprints -----------------------------------------------------------------------------

## What a room says it is, as the text its fingerprint is taken of (see FINGERPRINT_LETTERS). With
## `extended` the descriptions of the rooms its exits lead to follow, one a line in the same order: what
## tells apart rooms whose own words and neighbours' names are alike, on this side only (MMapper sends
## the fingerprint without them). Reads the room's dictionary as the catalogue keeps it, and that of a
## map built room by room with no fields or exits as well.
static func fingerprint_text(rooms_by_id: Dictionary, id: String, extended: bool = false) -> String:
	var room: Dictionary = rooms_by_id[id]
	var exits: Dictionary = room.get("exits", {})
	var letters: Array[String] = []
	var by_letter: Dictionary[String, Dictionary] = {}
	for direction: Variant in exits:
		var letter: String = FINGERPRINT_LETTERS.get(str(direction), "")
		var entry: Dictionary = exits[direction]
		if letter.is_empty() or not (entry.get("flags", []) as Array).has("EXIT"):
			continue
		letters.append(letter)
		by_letter[letter] = entry
	letters.sort()
	var names: PackedStringArray = []
	var descriptions: PackedStringArray = []
	for letter: String in letters:
		var target: String = first_target(by_letter[letter].get("outgoing", []))
		var there: Dictionary = rooms_by_id.get(target, {}) if not target.is_empty() else {}
		names.append(str(there.get("name", "")))
		descriptions.append(first_field(there, "description"))
	var text: String = "%s\n%s\n%s\n%s\n%s" % [str(room.get("name", "")), first_field(room, "description"),
		first_field(room, "terrain"), ",".join(letters), "\n".join(names)]
	if extended:
		text += "\n" + "\n".join(descriptions)
	return text

## The room an exit's fingerprint names: its first <to>, which MMapper writes lowest map id first; the
## lowest is taken, so that a list in any order names the same room. "" for an exit that leads nowhere.
static func first_target(outgoing: Array) -> String:
	var first: String = ""
	for target: Variant in outgoing:
		var id: String = str(target)
		if first.is_empty() or (id.is_valid_int() and first.is_valid_int() and int(id) < int(first)) \
				or (not (id.is_valid_int() and first.is_valid_int()) and id < first):
			first = id
	return first

## A field of a room as the XML holds it, the first where it repeats; "" where it has none.
static func first_field(room: Dictionary, key: String) -> String:
	var values: Variant = (room.get("fields", {}) as Dictionary).get(key, [])
	return str(values[0]) if values is Array and not (values as Array).is_empty() else ""

## The fingerprint of a text: the first FINGERPRINT_LENGTH hex characters of its SHA-256 over UTF-8.
static func digest(text: String) -> String:
	return text.sha256_text().left(FINGERPRINT_LENGTH)

## Whether a value is a fingerprint as written: FINGERPRINT_LENGTH lower-case hex characters.
static func valid_fingerprint(value: String) -> bool:
	if value.length() != FINGERPRINT_LENGTH:
		return false
	for index: int in range(value.length()):
		if not "0123456789abcdef".contains(value[index]):
			return false
	return true

## The fingerprint MMapper wrote on a room, or "" where it wrote none or one not of the form.
static func carried_fingerprint(room: Dictionary) -> String:
	var value: String = str((room.get("attributes", {}) as Dictionary).get("fingerprint", "")).strip_edges().to_lower()
	return value if valid_fingerprint(value) else ""

## What a room says it is, as twelve hex characters (see FINGERPRINT_LETTERS): MMapper's own where the
## export carries one, else worked out here. "" for a room this map lacks.
func room_fingerprint(id: String) -> String:
	if not rooms.has(id):
		return ""
	_fingerprint_lock.lock()
	var known: String = _fingerprints.get(id, "")
	if known.is_empty():
		known = carried_fingerprint(rooms[id])
		if known.is_empty():
			known = digest(fingerprint_text(rooms, id))
		_fingerprints[id] = known
	_fingerprint_lock.unlock()
	return known

func index_fingerprints() -> void:
	_fingerprint_lock.lock()
	if _keys_for == rooms.size():
		_fingerprint_lock.unlock()
		return
	_keys.clear()
	var groups: Dictionary[String, Array] = {}
	var counted: int = 0
	for id: String in rooms:
		if not str(rooms[id].get("server_id", "")).is_empty():
			continue
		counted += 1
		var own: String = room_fingerprint(id)
		if not groups.has(own):
			groups[own] = []
		(groups[own] as Array).append(id)
	var unique: int = 0
	var shared: Array[String] = []
	for own: String in groups:
		if (groups[own] as Array).size() == 1:
			_keys[str(groups[own][0])] = own
			unique += 1
		else:
			for id: Variant in groups[own]:
				shared.append(str(id))
	var second: Dictionary[String, Array] = {}
	for id: String in shared:
		var wider: String = digest(fingerprint_text(rooms, id, true))
		if not second.has(wider):
			second[wider] = []
		(second[wider] as Array).append(id)
	var extended: int = 0
	var ambiguous: Array[String] = []
	for wider: String in second:
		var ids: Array = second[wider]
		if ids.size() == 1 and not groups.has(wider):
			_keys[str(ids[0])] = wider
			extended += 1
			continue
		for id: Variant in ids:
			ambiguous.append(str(id))
	ambiguous.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	fingerprint_census = {"rooms": counted, "unique": unique, "extended": extended, "ambiguous": ambiguous.size(),
		"ambiguous_rooms": ambiguous}
	_keys_for = rooms.size()
	_fingerprint_lock.unlock()

## The key a file names room `id` by (fact `room.key`, docs/contracts/facts.json; FIX.915). The user (2026-12-05): "We should
## never reference the map hash", the game's server id is the key: "mume:<server id>" where MUME gave one, else unserved_key().
## The one maker: RoomKey.of() (PORTABLE) and every writer ask it; bake/keys.py overlay_keys() mirrors it under
## tests/test_room_keys.py. "" for a room this map lacks.
func stable_key(id: String) -> String:
	if not rooms.has(id):
		return ""
	var server: String = str(rooms[id].get("server_id", ""))
	return RoomKey.SERVER_PREFIX + server if not server.is_empty() else unserved_key(id)

## The key of a room MUME gave no id (958 of the map): "mm:<MMapper id>". The user (2026-12-05): "For them we write down
## current mmapper ID, if that works. It will break if someone will load another map, but alas." MMapper keeps a room's id
## across saves and exports of one map (XmlMapStorage writes and reads each room's own id); its `map compact-ids` and
## File > Merge (merged-in rooms) give new ids: then such keys name nothing, and are reported unplaced (check_lineage(),
## unresolved_keys). Never the map file's hash, never the room's content. bake/keys.py unserved_key() is the same.
func unserved_key(id: String) -> String:
	return lineage_key(id)

static func lineage_key(id: String) -> String:
	return LINEAGE_PREFIX + id

## The fingerprint that tells a room without a MUME id apart (index_fingerprints()), twelve hex characters: DiscoveryPolicy's
## record of a room. Never a room key (FIX.915). "" for a room with a MUME id, a room alike to another even so, and a room
## this map lacks.
func told_fingerprint(id: String) -> String:
	if not rooms.has(id) or not str(rooms[id].get("server_id", "")).is_empty():
		return ""
	if _keys_for != rooms.size():
		index_fingerprints()
	return _keys.get(id, "")

## The room a stored key names in this map (FIX.915; the one reader of fact `room.key`): "mume:<server id>" the room with
## that id; "mm:<MMapper id>" the room of that id where `source` binds it, whatever its key here now (a room that gained a
## MUME id since is still the room); a bare map id itself. Any other key -- the old forms by a room's content or by a map
## file's hash among them -- names no room. Every key that names no room is kept in `unresolved_keys` and said (a hand
## line that applies to nothing is never silent).
## `source` (FIX.941, ADR 0255 addendum): a SHIPPED `mm:` key (the shipped layers', data/world/map_lineage.json's lineage)
## binds only where check_lineage() found this map of that lineage ("same"); on a map of another lineage or an unchecked
## one (a test's made-up map: its rooms 3 and 4 are not the Blue Mountains' mm:3 and mm:4) it names nothing. An OWN key (a
## file of this map itself: a test's own layers, a user's file) binds to this map's room of that id whatever its lineage.
func room_of_key(key: String, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	if key.begins_with(RoomKey.SERVER_PREFIX):
		var served: String = str(server_ids.get(key.trim_prefix(RoomKey.SERVER_PREFIX), ""))
		return served if not served.is_empty() else unresolved(key, "no room has this server id")
	if key.begins_with(LINEAGE_PREFIX):
		var id: String = key.trim_prefix(LINEAGE_PREFIX)
		if source == RoomKey.Source.SHIPPED and lineage_state != "same":
			return unresolved(key, "a shipped mm: key binds only on a map of its lineage; this map is %s: %s" % [lineage_state, lineage_why])
		return id if rooms.has(id) else unresolved(key, "no room has this MMapper id")
	if rooms.has(key):
		return key
	return unresolved(key, "not a room key (FIX.915: only mume:<server id> and mm:<MMapper id> name rooms; rewrite an old one with tools/fix915_rekey.py)")

## Keeps `key` in `unresolved_keys` with `why`, said as a warning for the first UNRESOLVED_TOLD; "", for room_of_key().
func unresolved(key: String, why: String) -> String:
	_fingerprint_lock.lock()
	var first: bool = not unresolved_keys.has(key)
	unresolved_keys[key] = why
	var count: int = unresolved_keys.size()
	_fingerprint_lock.unlock()
	if first and count <= UNRESOLVED_TOLD:
		push_warning("Room key %s names no room of %s: %s%s" % [key, source_path.get_file() if not source_path.is_empty() else "this map", why,
			" (more go to MapCatalogue.unresolved_keys)" if count == UNRESOLVED_TOLD else ""])
	return ""

func check_lineage(record: Dictionary = {}) -> String:
	if record.is_empty() and FileAccess.file_exists(LINEAGE_FILE):
		var parsed: Variant = JsonFile.read_quiet(LINEAGE_FILE)
		if parsed is Dictionary:
			record = parsed
	var anchors: Dictionary = record.get("anchors", {}) if record.get("anchors") is Dictionary else {}
	if anchors.is_empty():
		lineage_state = "unchecked"
		lineage_why = "no lineage record"
		return lineage_state
	var present: int = 0
	var same: int = 0
	for id: Variant in anchors:
		if rooms.has(str(id)):
			present += 1
			if str(rooms[str(id)].get("server_id", "")) == str(anchors[id]):
				same += 1
	if present < LINEAGE_MIN_ANCHORS:
		lineage_state = "unchecked"
		lineage_why = "%d of %d anchors in the map" % [present, anchors.size()]
	elif same < LINEAGE_SHARE * present:
		lineage_state = "other"
		lineage_why = "only %d of %d anchors carry their server id: the map is not of lineage %s, so its mm: keys name nothing" % [
			same, present, str(record.get("lineage", "?"))]
		warnings.append(lineage_why)
		push_warning("MapCatalogue: " + lineage_why)
	else:
		lineage_state = "same"
		lineage_why = "%d of %d anchors" % [same, present]
	return lineage_state

## Every room whose fingerprint is `fp`, most often one. The first call reads every room of the map,
## about half a second on a whole map unless the export carried MMapper's fingerprints.
func rooms_with_fingerprint(fp: String) -> Array[String]:
	_fingerprint_lock.lock()
	if _by_fingerprint_for != rooms.size():
		_by_fingerprint.clear()
		for id: String in rooms:
			var value: String = room_fingerprint(id)
			if not _by_fingerprint.has(value):
				_by_fingerprint[value] = []
			(_by_fingerprint[value] as Array).append(id)
		_by_fingerprint_for = rooms.size()
	var found: Array[String] = []
	found.assign(_by_fingerprint.get(fp.to_lower(), []))
	_fingerprint_lock.unlock()
	return found

## Forgets every fingerprint and key worked out, for a map whose rooms were changed in place after they
## were first asked for.
func forget_fingerprints() -> void:
	_fingerprint_lock.lock()
	_fingerprints.clear()
	_keys.clear()
	_keys_for = -1
	_by_fingerprint.clear()
	_by_fingerprint_for = -1
	_fingerprint_lock.unlock()

