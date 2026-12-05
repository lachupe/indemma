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
## The corrections table's rows this map did not take (ExitRule.correct(), FIX.927): a row whose exit is not as it expects.
var correction_reports: Array[String] = []
## The corrections table load_xml() applies (ExitRule.CORRECTIONS; a test's fixture sets its own before the load).
var corrections_path: String = ExitRule.CORRECTIONS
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
	return rooms.has(id) and discovery.drawn(id) and not MapPresentation.is_deathtrap(self, id)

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

## What sibling() shares: everything load_xml() reads from the file and the indexes made from it once, never written
## after the load (the fingerprints' indexes fill under their shared lock).
const SHARED_WITH_SIBLING: Array[String] = ["rooms", "server_ids", "cells", "source_path", "source_hash", "xml_version",
	"warnings", "load_ms", "markers", "mob_marks", "fingerprints_carried", "fingerprint_census", "_fingerprints", "_keys",
	"_keys_for", "_by_fingerprint", "_by_fingerprint_for", "_fingerprint_lock", "rule_settings", "lineage_state",
	"lineage_why", "unresolved_keys", "correction_reports"]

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

## How many rooms load_xml() reads between calls of its `counter`.
const COUNT_EVERY: int = 500

## Reads an MMapper XML export. `counter`, where given, is called with the number of rooms read so far every
## COUNT_EVERY rooms, on the thread that reads (the start-up monitor's count, StartupMonitor). With `parallel` (and
## from a thread that may wait on the worker pool, FanOut.may_fan_out()) a large export is read in chunks on the pool's
## threads and indexed here in the file's order (read_chunks()), with the same rooms, cells, markers, warnings and
## orders as one reading; anything a chunk cannot judge alone reads the file again whole, so the errors are that
## reading's too.
func load_xml(path: String, counter: Callable = Callable(), parallel: bool = true) -> bool:
	var started: int = Time.get_ticks_msec()
	source_path = path
	if not FileAccess.file_exists(path):
		return fail("Cannot open map: " + path)
	var hashed: bool = false
	if parallel and FanOut.may_fan_out() and rooms.is_empty() and markers.is_empty() and warnings.is_empty():
		hashed = read_chunks(path, counter)
	if not hashed:
		var parser := XMLParser.new()
		if parser.open(path) != OK:
			return fail("Cannot open map: " + path)
		var reading := Reading.new()
		if not read_nodes(parser, reading, self, counter):
			return false
		if reading.end != ERR_FILE_EOF or not reading.stack.is_empty() or not reading.closed_map or rooms.is_empty():
			return fail("Incomplete or malformed map XML")
	place_mob_marks()
	if not hashed:
		source_hash = FileAccess.get_sha256(path)
	# The keys of the rooms without a MUME id, here on the loader thread: about 80 ms for the 2,611 of adra.xml.
	index_fingerprints()
	check_lineage()
	# The map's exits as the corrections table has them (FIX.927, ExitRule.correct()), keyed as the shipped data is (an `mm:` key only on
	# a map of its lineage); then a door needs both faces of a two-way side, a one-way's its own (FIX.928), once over the whole map.
	correction_reports = ExitRule.correct(rooms, ExitRule.read_corrections(corrections_path), corrected_room)
	ExitRule.finish_doors(rooms)
	load_ms = Time.get_ticks_msec() - started
	return true

## Where one reading of the export stands between its nodes: the whole file (load_xml()), or one chunk of it
## (read_chunks()), which keeps what it read in `records`, in the file's order, for the calling thread to index.
class Reading:
	extends RefCounted
	var stack: Array[String] = []
	var texts: Array[String] = []
	var room: Dictionary = {}
	var exit_data: Dictionary = {}
	var direction: String = ""
	var marker: Dictionary = {}
	var found_map: bool = false
	var closed_map: bool = false
	## The parser's last answer: ERR_FILE_EOF once it read to the end.
	var end: Error = OK
	## A chunk's: its map's version, where the chunk opens the map; every room and marker it read, as [true, room]
	## or [false, marker], not indexed; and whether it read to its end with nothing only a whole reading can judge.
	var chunked: bool = false
	var xml_version: String = ""
	var records: Array[Array] = []
	var ok: bool = false

## The exports smaller than this are read whole: the pool's overhead would eat what the chunks save.
const CHUNKED_FROM: int = 1 << 20
## How many chunks per core: the rooms' sizes vary (the markers at the end read faster), and smaller chunks spread
## them more evenly over the threads.
const CHUNKS_PER_CORE: int = 3

## load_xml()'s parallel reading (docs/current/architecture.md, "Rules a change keeps" 6): the file cut before a <room> of the map
## into chunks, each read by read_nodes() into its own Reading (the first here, the others then on the pool), the
## file's SHA-256 beside them; then the rooms and markers indexed here in the file's order, which gives every id, list
## and warning the order one reading gives. False, with nothing kept, where the file is small, holds a NUL, cannot be
## cut cleanly, or where a chunk or the index meets anything irregular: load_xml() then reads it whole and says what
## is wrong as it always did.
func read_chunks(path: String, counter: Callable) -> bool:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	# A whole reading stops at the first NUL; a chunk would stop only its own part.
	if bytes.size() < CHUNKED_FROM or bytes.find(0) != -1:
		return false
	var cuts: PackedInt64Array = chunk_cuts(bytes, OS.get_processor_count() * CHUNKS_PER_CORE)
	if cuts.size() < 4:
		return false
	var chunks: Array[PackedByteArray] = []
	var readings: Array[Reading] = []
	for k: int in range(0, cuts.size(), 2):
		chunks.append(bytes.slice(cuts[k], cuts[k + 1]))
		var reading := Reading.new()
		reading.chunked = true
		if k > 0:
			# Inside the map, between two of its elements, as a whole reading stands there.
			reading.stack.append("map")
			reading.texts.append("")
			reading.found_map = true
		readings.append(reading)
	var hashed: Dictionary = {}
	var hashing: int = Workers.start(MapCatalogue.hash_file.bind(path, hashed), null, true, "MapCatalogue sha256")
	# FanOut reads chunk 0 here before the pool's threads start on the others (godot#124010, the crash of
	# 2026-10-01): chunk 0 holds the prolog, the <map>, rooms, exits and their fields, everything every chunk then runs.
	FanOut.run(MapCatalogue.read_chunk.bind(chunks, readings), readings.size(), "MapCatalogue chunks")
	WorkerThreadPool.wait_for_task_completion(hashing)
	var last: int = readings.size() - 1
	for k: int in range(readings.size()):
		var reading: Reading = readings[k]
		var inside: bool = reading.stack.size() == 1 and reading.stack[0] == "map"
		if not reading.ok or reading.end != ERR_FILE_EOF or not reading.found_map \
				or (k < last and (not inside or reading.closed_map)) \
				or (k == last and (not reading.stack.is_empty() or not reading.closed_map)):
			return start_over()
	xml_version = readings[0].xml_version
	for reading: Reading in readings:
		for record: Array in reading.records:
			if not bool(record[0]):
				markers.append(record[1])
				continue
			var room: Dictionary = record[1]
			if rooms.has(str(room["room_id"])) or not index_room(room):
				return start_over()
			if counter.is_valid() and rooms.size() % COUNT_EVERY == 0:
				counter.call(rooms.size())
	if rooms.is_empty():
		return start_over()
	source_hash = str(hashed.get("sha256", ""))
	return true

## What read_chunks() kept, forgotten for the whole reading after it: the tables emptied in place, since the layout
## holds them. False, for read_chunks() to return.
func start_over() -> bool:
	rooms.clear()
	server_ids.clear()
	cells.clear()
	markers.clear()
	warnings.clear()
	fingerprints_carried = 0
	xml_version = ""
	error = ""
	return false

## Where read_chunks() cuts `bytes` into about `pieces` chunks, as [start, end, start, end, ...]: each chunk after the
## first starts at a "<room" of the map, and the one before it ends just after the ">" before that, where only
## spaces, tabs and line breaks stand between (a short gap of whitespace left at a chunk's end reads as its last node
## again; anything else there -- a tag cut short, an instruction -- is left to the whole reading). A '<' is never
## a byte of a longer UTF-8 character, nor in a well-formed text or attribute; a cut inside a comment or a CDATA is
## found by the chunk reading it (read_nodes()). [] where the file cannot be cut.
static func chunk_cuts(bytes: PackedByteArray, pieces: int) -> PackedInt64Array:
	var starts: PackedInt64Array = [0]
	for k: int in range(1, pieces):
		var from: int = maxi(floori(bytes.size() * float(k) / pieces), starts[starts.size() - 1] + 1)
		var at: int = next_room(bytes, from)
		if at < 0:
			break
		starts.append(at)
	var cuts: PackedInt64Array = []
	for k: int in range(starts.size()):
		cuts.append(starts[k])
		if k + 1 == starts.size():
			cuts.append(bytes.size())
			continue
		var close: int = starts[k + 1] - 1
		while close > starts[k] and bytes[close] in [32, 9, 10, 13]:
			close -= 1
		if close <= starts[k] or bytes[close] != 62:
			return PackedInt64Array()
		cuts.append(close + 1)
	return cuts

## The first "<room" followed by a space, a tab or a line break at or after `from`; -1 where there is none.
static func next_room(bytes: PackedByteArray, from: int) -> int:
	var at: int = bytes.find(60, from)
	while at >= 0 and at + 5 < bytes.size():
		if bytes[at + 1] == 114 and bytes[at + 2] == 111 and bytes[at + 3] == 111 and bytes[at + 4] == 109 \
				and bytes[at + 5] in [32, 9, 10, 13]:
			return at
		at = bytes.find(60, at + 1)
	return -1

## One chunk of read_chunks(), on a pool thread (the first on the calling thread, FanOut.run()): its own Reading only,
## which it marks `ok` last, so that a chunk stopped by an error of the script is read as not ok too.
static func read_chunk(index: int, chunks: Array[PackedByteArray], readings: Array[Reading]) -> void:
	var reading: Reading = readings[index]
	var parser := XMLParser.new()
	if parser.open_buffer(chunks[index]) != OK:
		return
	if read_nodes(parser, reading, null, Callable()):
		reading.ok = true

## The file's SHA-256 into `into`, beside the chunks.
static func hash_file(path: String, into: Dictionary) -> void:
	into["sha256"] = FileAccess.get_sha256(path)

## Reads the nodes of `parser` to its end from where `reading` stands. A whole reading (`map` the catalogue read into)
## indexes each room as it closes and says what is wrong through map.fail(), as load_xml() always did. A chunk (`map`
## null, reading.chunked) keeps its rooms and markers in `reading.records` and stops, false, at anything irregular
## that only the whole reading can judge: a comment, a CDATA or an instruction inside the map, an element under an
## exit or a marker that is not where a map-level one would have it (a whole reading carries the last exit and marker
## on into the next room; a chunk starts without them).
static func read_nodes(parser: XMLParser, reading: Reading, map: MapCatalogue, counter: Callable) -> bool:
	# Another object's members are read through locals only: from a worker thread every `reading.member` queues for
	# the other threads (TODO P.11, about 50x on 8 threads). They are written back once, where the loop ends.
	var stack: Array[String] = reading.stack
	var texts: Array[String] = reading.texts
	var records: Array[Array] = reading.records
	var chunked: bool = reading.chunked
	var found_map: bool = reading.found_map
	var closed_map: bool = reading.closed_map
	var room: Dictionary = reading.room
	var exit_data: Dictionary = reading.exit_data
	var direction: String = reading.direction
	var marker: Dictionary = reading.marker
	var xml_version: String = reading.xml_version
	var has_map: bool = map != null
	var finished: bool = true
	var result: Error = parser.read()
	while result == OK:
		match parser.get_node_type():
			XMLParser.NODE_ELEMENT:
				var tag: String = parser.get_node_name()
				var attrs: Dictionary = attributes(parser)
				var parent: String = stack.back() if not stack.is_empty() else ""
				if chunked and ((parent == "exit" and not (stack.size() == 3 and stack[1] == "room"))
						or (parent == "marker" and stack.size() != 2)):
					finished = false
					break
				if stack.is_empty():
					if found_map or tag != "map" or attrs.get("type") != "mmapper2xml":
						finished = stop(map, "Expected one mmapper2xml map")
						break
					found_map = true
					if has_map:
						map.xml_version = str(attrs.get("version", ""))
					else:
						xml_version = str(attrs.get("version", ""))
				elif parent == "map" and tag == "room":
					var id: String = str(attrs.get("id", ""))
					if not id.is_valid_int() or int(id) < 0 or int(id) >= 4294967295 or str(int(id)) != id \
							or (has_map and map.rooms.has(id)):
						finished = stop(map, "Missing, invalid or duplicate local room ID: " + id)
						break
					room = {"room_id": id, "server_id": str(attrs.get("server_id", "")), "name": str(attrs.get("name", "")), "attributes": attrs, "fields": {}, "exits": {}}
				elif parent == "room" and tag == "coord":
					var bad_axis: bool = false
					for axis: String in ["x", "y", "z"]:
						if not str(attrs.get(axis, "")).is_valid_int():
							bad_axis = true
							break
					if bad_axis:
						finished = stop(map, "Invalid coordinate in room " + str(room.get("room_id")))
						break
					room["map_position_enu"] = [int(attrs["x"]), int(attrs["y"]), int(attrs["z"])]
				elif parent == "room" and tag == "exit":
					direction = str(attrs.get("dir", ""))
					if direction.is_empty() or room["exits"].has(direction):
						finished = stop(map, "Missing or duplicate exit direction")
						break
					exit_data = {"outgoing": [], "door_name": str(attrs.get("doorname", "")), "flags": [], "door_flags": [], "fields": {}, "attributes": attrs}
				elif parent == "map" and tag == "marker":
					marker = {"type": str(attrs.get("type", "")), "class": str(attrs.get("class", "")), "text": "",
						"angle": float(str(attrs.get("angle", "0"))) if str(attrs.get("angle", "0")).is_valid_float() else 0.0}
				elif parent == "marker" and (tag == "pos1" or tag == "pos2"):
					marker["at" if tag == "pos1" else "to"] = Vector3(float(str(attrs.get("x", "0"))), float(str(attrs.get("y", "0"))), float(str(attrs.get("z", "0")))) / Vector3(100.0, 100.0, 1.0)
				stack.append(tag)
				texts.append("")
				if parser.is_empty():
					if tag == "room" and parent == "map":
						finished = stop(map, "Room has no coordinates")
						break
					if tag == "exit" and parent == "room":
						finish_exit(room, direction, exit_data)
					elif parent == "room" and tag != "coord":
						append_field(room["fields"], tag, "")
					stack.pop_back()
					texts.pop_back()
			XMLParser.NODE_TEXT:
				if not texts.is_empty():
					texts[-1] += parser.get_node_data()
			XMLParser.NODE_CDATA:
				if chunked:
					finished = false
					break
				if not texts.is_empty():
					texts[-1] += parser.get_node_name()
			XMLParser.NODE_COMMENT, XMLParser.NODE_UNKNOWN:
				# Outside the map (the prolog, a DOCTYPE) as in a whole reading; inside it, a chunk may have been cut in one.
				if chunked and not stack.is_empty():
					finished = false
					break
			XMLParser.NODE_ELEMENT_END:
				var tag: String = parser.get_node_name()
				if stack.is_empty() or stack.back() != tag:
					finished = stop(map, "Unbalanced XML element " + tag)
					break
				var value: String = texts.pop_back()
				stack.pop_back()
				var parent: String = stack.back() if not stack.is_empty() else ""
				if parent == "exit":
					match tag:
						"to": exit_data["outgoing"].append(value.strip_edges())
						"exitflag": exit_data["flags"].append(value.strip_edges())
						"doorflag": exit_data["door_flags"].append(value.strip_edges())
						_: append_field(exit_data["fields"], tag, value)
				elif parent == "room":
					if tag == "exit":
						finish_exit(room, direction, exit_data)
					elif tag != "coord":
						append_field(room["fields"], tag, value)
				elif parent == "marker" and tag == "text":
					marker["text"] = value.strip_edges()
				elif tag == "marker" and parent == "map":
					if marker.has("at"):
						if has_map:
							map.markers.append(marker)
						else:
							records.append([false, marker])
				elif tag == "room" and parent == "map":
					if not has_map:
						records.append([true, room])
					else:
						if not map.index_room(room):
							finished = false
							break
						if counter.is_valid() and map.rooms.size() % COUNT_EVERY == 0:
							counter.call(map.rooms.size())
				elif tag == "map":
					closed_map = true
		result = parser.read()
	reading.found_map = found_map
	reading.closed_map = closed_map
	reading.room = room
	reading.exit_data = exit_data
	reading.direction = direction
	reading.marker = marker
	reading.xml_version = xml_version
	if finished:
		reading.end = result
	return finished

## A whole reading's error, said on the catalogue (fail()); a chunk's only stops it. False either way.
static func stop(map: MapCatalogue, message: String) -> bool:
	if map != null:
		map.fail(message)
	return false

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

static func attributes(parser: XMLParser) -> Dictionary:
	var result: Dictionary = {}
	for i: int in range(parser.get_attribute_count()):
		result[parser.get_attribute_name(i)] = parser.get_attribute_value(i)
	return result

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

## Gives every room without a MUME id the fingerprint that tells it apart (told_fingerprint(), for the profile's Discovery
## records, never a room key): its own where no other such room has the same; for the rooms that share one, the one with
## their neighbours' descriptions counted too, where that is theirs alone; where even that is shared, none (counted
## "ambiguous" in the census). Done once at the end of load_xml(), and again for a map built room by room once rooms
## were added since.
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
## The room the corrections table's RoomKey `key` names here, "" for none (quiet: a row of another map is passed over, never an
## unresolved key). `mume:` by server id; `mm:` only on a map of the shipped lineage (room_of_key()'s SHIPPED rule).
func corrected_room(key: String) -> String:
	if key.begins_with(RoomKey.SERVER_PREFIX):
		return str(server_ids.get(key.trim_prefix(RoomKey.SERVER_PREFIX), ""))
	if key.begins_with(LINEAGE_PREFIX) and lineage_state == "same":
		var id: String = key.trim_prefix(LINEAGE_PREFIX)
		return id if rooms.has(id) else ""
	return ""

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

## How this map stands against the lineage the `mm:` keys of data/ are of (`record` as LINEAGE_FILE holds it; read from
## there where not given): sets `lineage_state` and `lineage_why`, the same verdict as bake/keys.py lineage(). A map of
## another lineage -- another player's map, or one MMapper renumbered (`map compact-ids`) -- is said in `warnings` and pushed
## as a warning. Only on "same" do the shipped data's `mm:` keys name rooms (room_of_key(), FIX.941). Called by
## load_xml(); a map built room by room stays "unchecked".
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

