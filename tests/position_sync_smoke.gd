# tier: fast own
extends "res://tests/test_support.gd"

# The position sync (FEAT.414, ADR 0176) on Indemma's side, over a generated map and generated positions with MUME's ids
# stripped:
#   - SyncMap writes the map as MMapper's FrontendSync reads it: every exit's targets as indexes of the rooms they name,
#     hidden from the door's HIDDEN, door from DOOR, random from RANDOM and for every exit of a maze's room, MUME's id
#     where the map has one, the terrain word, no UNDEFINED;
#   - MapMatch.place(): MUME's id decides over any `sync`; confirmed and tracked place, guess places at `room`, searching
#     names no room, a key the map lacks places nothing;
#   - BodyView: only "confirmed" is body_confirmed (the lasting records' gate); tracked is placed (solid), guess is not;
#   - with the built-in core (libmumecore_godot.so): the link gives it the map (CoreTransport.use_map() → load_sync_map()),
#     and a walk fed as MUME's bytes without ids comes back as MMapper.Map.Position `sync`: a lit room two rooms share is
#     a guess between them, a step east that only one of them allows tracks it, a step into the dark follows the exit,
#     a room no candidate fits is searching. Skipped where the library is not built (tools/build_native.sh --only=mumecore_godot).
#
#   ./run.sh --headless --script tests/position_sync_smoke.gd
#
# own: MumeCoreGodot is one per process and loads Qt Core into the process.

const Bytes = preload("res://tests/mume_session_bytes.gd")

var failed: bool = false
## The positions the link delivered, their payloads.
var positions: Array[Dictionary] = []

func run() -> void:
	var map: MapCatalogue = generated_map()
	written_map(map)
	placing(map)
	unknown_rooms_listed(map)
	body_rules()
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("position_sync_smoke: %d checks, %s; skipped the core's walk: %s" % [checks_run, "FAILED" if failed else "passed", missing])
		end_test(1 if failed else 0)
		return
	await walk(map)
	print("position_sync_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

## A square, a road of two rooms alike, a gate; a cellar under the square through a hidden door; a maze room off the
## gate whose ways lead to two rooms. Ids only on the square and the gate: the rest are rooms MUME numbers not.
func generated_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var rooms: Array = [
		["1", "1001", "Market Square", "A busy square paved with old stones.", "CITY", [0, 0, 0]],
		["2", "", "East Road", "The road runs east between low hedges.", "ROAD", [1, 0, 0]],
		["3", "", "East Road", "The road runs east between low hedges.", "ROAD", [2, 0, 0]],
		["4", "1004", "The East Gate", "A tall gate of grey wood closes the road.", "CITY", [3, 0, 0]],
		["5", "", "A Damp Cellar", "Barrels line the walls of the cellar.", "INDOORS", [0, 0, -1]],
		["6", "", "A Twisting Maze", "Passages twist away in every direction.", "UNDEFINED", [3, 1, 0]],
	]
	for r: Array in rooms:
		map.index_room({"room_id": r[0], "server_id": r[1], "name": r[2], "map_position_enu": r[5],
			"fields": {"description": [r[3]], "terrain": [r[4]]}, "exits": {}})
	for e: Array in [["1", "east", "2"], ["2", "west", "1"], ["2", "east", "3"], ["3", "west", "2"], ["3", "east", "4"],
			["4", "west", "3"], ["4", "north", "6"], ["6", "south", "4"]]:
		exit(map, e[0], e[1], [e[2]])
	exit(map, "1", "down", ["5"], ["EXIT", "DOOR"], ["HIDDEN"])
	exit(map, "5", "up", ["1"], ["EXIT", "DOOR"], ["HIDDEN"])
	exit(map, "6", "north", ["6", "4"], ["EXIT", "RANDOM"])
	# An exit MMapper marks NO_EXIT (no EXIT flag) is no way.
	exit(map, "5", "east", ["2"], [])
	return map

func exit(map: MapCatalogue, from: String, direction: String, to: Array, flags: Array = ["EXIT"], door_flags: Array = []) -> void:
	map.room_table.set_exit(from, direction, {"flags": flags, "door_flags": door_flags, "door_name": "", "outgoing": to})

func written_map(map: MapCatalogue) -> void:
	var rooms: Array[Dictionary] = SyncMap.rooms_of(map, func(id: String) -> bool: return id == "6")
	check(rooms.size() == map.room_table.size(), "one record per room")
	var keys: Array[String] = []
	for record: Dictionary in rooms:
		keys.append(str(record["key"]))
	for record: Dictionary in rooms:
		var id: String = str(record["key"])
		var room: Dictionary = map.room_table.record(id)
		check(record["name"] == room["name"] and record["desc"] == map.room_table.field(id, "description"),
			"room %s: its name and description" % id)
		var server: String = str(room["server_id"])
		var numbered: bool = not server.is_empty()
		check(record.has("id") == numbered and (server.is_empty() or int(record["id"]) == int(server)),
			"room %s: MUME's id exactly where the map has one" % id)
		var terrain: String = map.room_table.field(id, "terrain")
		check(record.get("terrain", "UNDEFINED") == terrain, "room %s: the terrain word, UNDEFINED left out" % id)
		for direction: String in room["exits"]:
			var entry: Dictionary = room["exits"][direction]
			var letter: String = SyncMap.LETTERS[direction]
			var exits: Dictionary = record["exits"]
			if not (entry["flags"] as Array).has("EXIT"):
				check(not exits.has(letter), "room %s %s: a NO_EXIT way is not written" % [id, direction])
				continue
			var written: Dictionary = exits.get(letter, {})
			var targets: Array[String] = []
			for index: int in written.get("to", []):
				targets.append(keys[index])
			check(targets == Array(entry["outgoing"], TYPE_STRING, "", null), "room %s %s: every target, by index: %s" % [id, direction, targets])
			check(written.get("hidden") == (entry["door_flags"] as Array).has("HIDDEN")
				and written.get("door") == (entry["flags"] as Array).has("DOOR"), "room %s %s: hidden and door flags" % [id, direction])
			check(written.get("random") == ((entry["flags"] as Array).has("RANDOM") or id == "6"),
				"room %s %s: random for RANDOM and for a maze's room" % [id, direction])
	var path: String = test_path("position_sync_map.json")
	check(SyncMap.write(map, path).is_empty(), "the file is written")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(parsed is Dictionary and ((parsed as Dictionary).get("rooms", []) as Array).size() == map.room_table.size(),
		"and reads back as {rooms: [...]}")
	DirAccess.remove_absolute(path)

func placing(map: MapCatalogue) -> void:
	var match := MapMatch.new()
	var lit: Dictionary = {"serverId": 1004.0, "name": "The East Gate", "sync": {"how": "guess", "room": "2", "count": 2.0}}
	check(match.place(map, lit) == {"how": MapMatch.CONFIRMED, "room": "4", "count": 1}, "MUME's id decides over any sync")
	check(match.place(map, {"name": "East Road", "sync": {"how": "tracked", "room": "3", "count": 1.0}})["room"] == "3",
		"tracked places the body at its room")
	var guess: Dictionary = match.place(map, {"sync": {"how": "guess", "room": "2", "candidates": ["2", "3"], "count": 2.0}})
	check(guess["how"] == MapMatch.GUESS and guess["room"] == "2" and guess["count"] == 2, "a guess places it at `room`: %s" % guess)
	var searching: Dictionary = match.place(map, {"sync": {"how": "searching", "room": "", "count": 0.0}})
	check(searching["how"] == MapMatch.SEARCHING and searching["room"] == "", "searching names no room")
	check(match.place(map, {"sync": {"how": "tracked", "room": "999", "count": 1.0}})["room"] == "", "a key the map lacks places nothing")
	check(match.place(map, {"name": "Somewhere"})["how"] == "", "no id and no sync: nothing")

func unknown_rooms_listed(map: MapCatalogue) -> void:
	var matcher := MapMatch.new()
	var listed := UnknownRooms.new()
	listed.persist = false
	matcher.unknown_rooms = listed
	var path: String = test_path("unknown_rooms.json")
	listed.local_path = path
	matcher.resolve_room(map, {"serverId": 777001.0})
	check(listed.entries.is_empty(), "the plain lookup lists nothing")
	matcher.place(map, {"serverId": 1004.0, "name": "The East Gate"})
	matcher.place(map, {"name": "Somewhere"})
	check(listed.entries.is_empty(), "a room the map holds, or a position with no id, is not listed")
	var lost: Dictionary = {"serverId": 777001.0, "name": "The Halls of Mandos", "sync": {"how": "tracked", "room": "3", "count": 1.0}}
	check(matcher.place(map, lost)["room"] == "3", "an unknown id still places by the sync, as before")
	for step: int in 3:
		matcher.place(map, lost)
		matcher.note_unplaced(map, lost)
	check(listed.entries.keys() == ["777001"], "the unknown room is listed once by its server id: %s" % [listed.entries.keys()])
	var row: Dictionary = listed.entries["777001"]
	check(str(row.get("name")) == "The Halls of Mandos", "with its name")
	check(row.size() == 2, "and only a name and the day: %s" % [row])
	matcher.place(map, {"serverId": 777002.0})
	matcher.resolve_room(map, {"serverId": 777002.0})
	matcher.place(map, {"serverId": 777002.0, "name": "A Hall Below"})
	check(listed.entries.size() == 2 and str(listed.entries["777002"].get("name")) == "A Hall Below",
		"a name fills a row listed without one: %s" % [listed.entries])
	matcher.place(map, {"serverId": 777002.0, "name": "Another Name"})
	check(str(listed.entries["777002"].get("name")) == "A Hall Below", "a row's name is kept once it has one")
	matcher.note_unplaced(null, lost)
	matcher.note_unplaced(MapCatalogue.new(), {"serverId": 5.0})
	check(listed.entries.size() == 2, "no map, or an empty one, lists nothing")
	listed.persist = true
	check(listed.save_file() == OK, "the list is saved")
	var again := UnknownRooms.new()
	again.local_path = path
	check(again.load_file() and again.entries.keys().size() == 2 and again.entries.has("777001"), "and read back whole")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(listed.own_file()))
	listed.free()
	again.free()

func body_rules() -> void:
	var body := BodyView.new()
	body.stand("2")
	body.place_synced(MapMatch.TRACKED)
	check(not body.body_confirmed and body.body_placed(), "tracked: placed (solid), but no lasting record")
	body.place_synced(MapMatch.GUESS)
	check(not body.body_confirmed and not body.body_placed(), "a guess: not placed (a spirit), no lasting record")
	body.place_synced(MapMatch.CONFIRMED)
	check(body.body_confirmed and body.body_placed(), "confirmed: both")
	body.confirm_body(false)
	check(body.body_how.is_empty() and not body.body_placed(), "the explorer's own step: nothing known")

func walk(map: MapCatalogue) -> void:
	var link := MumeLink.new()
	var transport := CoreTransport.new()
	_transport = transport
	transport.connect_to_mume = false
	transport.clock = SessionClock.frozen_at(50.0)
	link.use_transport(transport)
	root.add_child(link)
	link.set_process(false)
	PackageRouter.of(link).on_position(func(payload: Dictionary) -> void: positions.append(payload))
	link.use_map(map)
	check(transport.sync_state == "writing", "the link gives the built-in core the map: %s" % transport.sync_state)
	link.open()
	transport.flush()
	check(transport.has_core(), "the core is made: %s" % link.last_error)
	if not await await_until(func() -> bool:
			transport.flush()
			return transport.sync_state != "writing", 10.0, "the sync map's write"):
		return
	check(transport.sync_state == "loaded", "and loads it: %s" % transport.sync_state)
	transport.feed_from_mud(Bytes.will_gmcp())
	transport.flush()
	var match := MapMatch.new()

	var first: Dictionary = shown("none", "East Road", "The road runs east between low hedges.", "road", ["e", "w"])
	var placed: Dictionary = match.place(map, first)
	check(placed["how"] == MapMatch.GUESS and placed["room"] in ["2", "3"] and placed["count"] == 2,
		"a lit room two rooms share: a guess between them: %s" % [first.get("sync")])
	var second: Dictionary = shown("east", "East Road", "The road runs east between low hedges.", "road", ["e", "w"])
	placed = match.place(map, second)
	check(placed["how"] == MapMatch.TRACKED and placed["room"] == "3", "east into the road again: only room 3 allows it: %s" % [second.get("sync")])
	var dark: Dictionary = shown("east", "", "", "", [])
	placed = match.place(map, dark)
	check(placed["room"] == "4" and placed["how"] in [MapMatch.TRACKED, MapMatch.GUESS],
		"east into the dark: the exit leads to room 4: %s" % [dark.get("sync")])
	check(MumeLink.server_id(dark) < 0, "and MUME gave no id")
	var dim_back: Dictionary = shown("west", "East Road", "", "road", ["e", "w"], false)
	placed = match.place(map, dim_back)
	check(placed["room"] == "3" and placed["how"] == MapMatch.TRACKED, "west into a dim room: the exit leads to room 3: %s" % [dim_back.get("sync")])
	var dim_gate: Dictionary = shown("east", "The East Gate", "", "city", ["n", "w"], false)
	placed = match.place(map, dim_gate)
	check(placed["room"] == "4" and placed["how"] == MapMatch.TRACKED,
		"east into a dim room whose map room MUME numbers: name and exits fit, no id and no description: %s" % [dim_gate.get("sync")])
	check(MumeLink.server_id(dim_gate) < 0, "and MUME gave no id")
	var lost: Dictionary = shown("none", "A Room Nobody Mapped", "Nothing here is on the map.", "field", ["n"])
	check(match.place(map, lost)["how"] == MapMatch.SEARCHING, "a room no candidate fits: searching: %s" % [lost.get("sync")])
	link.close()
	link.queue_free()
	await process_frame

## One room display as MUME's bytes, without its id: Event.Moved (`dir`), Room.Info, a prompt. "" name: the dark (no
## name, no exits); without the description: a dim room (name and exits only). Answers the Map.Position it brought.
func shown(dir: String, name: String, desc: String, environment: String, exits: Array, with_desc: bool = true) -> Dictionary:
	positions.clear()
	var out := PackedByteArray()
	out.append_array(Bytes.gmcp("Event.Moved " + JSON.stringify({"dir": dir})))
	var info: Dictionary = {"exits": {}}
	for letter: String in exits:
		info["exits"][letter] = {}
	if not name.is_empty():
		info["name"] = name
		if with_desc:
			info["desc"] = desc
		info["environment"] = environment
	out.append_array(Bytes.gmcp("Room.Info " + JSON.stringify(info)))
	out.append_array(Bytes.prompt())
	(link_transport() as CoreTransport).feed_from_mud(out)
	(link_transport() as CoreTransport).flush()
	check(not positions.is_empty(), "the display brought a Map.Position")
	return positions.back() if not positions.is_empty() else {}

var _transport: CoreTransport = null
func link_transport() -> CoreTransport:
	return _transport
