# tier: fast own
extends "res://tests/test_support.gd"

const Bytes = preload("res://tests/mume_session_bytes.gd")

var failed: bool = false
var positions: Array[Dictionary] = []


func run() -> void:
	var map: MapCatalogue = generated_map()
	written_map(map)
	placing(map)
	unknown_rooms_listed(map)
	body_rules()
	var missing: String = CoreTransport.library_missing()
	if not missing.is_empty():
		print("position_sync_smoke: SKIPPED, no native core: the refused-file case and the core's walk did NOT run")
		print("position_sync_smoke: %d checks, %s; skipped the core's walk: %s" % [checks_run, "FAILED" if failed else "passed", missing])
		end_test(1 if failed else 0)
		return
	await walk(map)
	print("position_sync_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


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
	exit(map, "5", "east", ["2"], [])
	return map


func exit(map: MapCatalogue, from: String, direction: String, to: Array, flags: Array = ["EXIT"], door_flags: Array = []) -> void:
	map.room_table.set_exit(from, direction, {"flags": flags, "door_flags": door_flags, "door_name": "", "outgoing": to})


func written_map(map: MapCatalogue) -> void:
	var path: String = test_path("position_sync_map.sync")
	check(SyncMap.write(map, path, func(id: String) -> bool: return id == "6").is_empty(), "the file is written")
	var rooms: Array[Dictionary] = read_back(FileAccess.get_file_as_bytes(path))
	check(rooms.size() == map.room_table.size(), "one record per room")
	for record: Dictionary in rooms:
		var id: String = record["key"]
		var room: Dictionary = map.room_table.record(id)
		check(record["name"] == room["name"] and record["desc"] == map.room_table.field(id, "description"),
			"room %s: its name and description" % id)
		var server: String = str(room["server_id"])
		check(record["id"] == (0 if server.is_empty() else int(server)), "room %s: MUME's id, 0 where the map has none" % id)
		var terrain: String = map.room_table.field(id, "terrain")
		check(record["terrain"] == ("" if terrain == "UNDEFINED" else terrain), "room %s: the terrain word, UNDEFINED left out" % id)
		for direction: String in SyncMap.DIRECTIONS:
			var entry: Dictionary = (room["exits"] as Dictionary).get(direction, {})
			var flags: Array = entry.get("flags", [])
			var written: Dictionary = record["exits"][direction]
			if not flags.has("EXIT"):
				check(written["flags"] == 0 and (written["to"] as Array).is_empty(), "room %s %s: no way is written" % [id, direction])
				continue
			var targets: Array[String] = []
			for index: int in written["to"]:
				targets.append(str(rooms[index]["key"]))
			check(targets == Array(entry["outgoing"], TYPE_STRING, "", null), "room %s %s: every target, in order: %s" % [id, direction, targets])
			var is_set: int = written["flags"]
			check(is_set & SyncMap.EXISTS != 0 and (is_set & SyncMap.HIDDEN != 0) == (entry["door_flags"] as Array).has("HIDDEN")
				and (is_set & SyncMap.DOOR != 0) == flags.has("DOOR"), "room %s %s: hidden and door flags" % [id, direction])
			check((is_set & SyncMap.RANDOM != 0) == (flags.has("RANDOM") or id == "6"),
				"room %s %s: random for RANDOM and for a maze's room" % [id, direction])
	kept_only_whole(map, path)
	stamped()


func kept_only_whole(map: MapCatalogue, path: String) -> void:
	var whole: PackedByteArray = FileAccess.get_file_as_bytes(path)
	check(SyncMap.ensure(map, path).is_empty() and FileAccess.get_file_as_bytes(path) == whole, "a whole file is kept as it is")
	var newer: PackedByteArray = whole.duplicate()
	newer.encode_u32(SyncMap.MAGIC.length(), SyncMap.VERSION + 1)
	for damaged: PackedByteArray in [whole.slice(0, whole.size() - 1), whole.slice(0, 10), PackedByteArray(), newer] as Array[PackedByteArray]:
		check(_put(path, damaged) and not SyncMap.is_whole(path), "a cut file or one of another version is not whole")
		check(SyncMap.ensure(map, path).is_empty() and FileAccess.get_file_as_bytes(path) == SyncMap.bytes_of(map), "and is written again")
	check(SyncMap.store(path, whole.slice(0, whole.size() - 1)) != OK and FileAccess.get_file_as_bytes(path) == SyncMap.bytes_of(map)
		and not FileAccess.file_exists(AtomicFile.staging_path(path)), "a file that is not whole never replaces the old one and leaves nothing behind")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(SyncMap.used_mark(path))
	unchangeable_time(map, whole)
	named_and_pruned(map, whole)


func unchangeable_time(map: MapCatalogue, whole: PackedByteArray) -> void:
	var path: String = test_path("position_sync_read_only.sync")
	check(_put(path, whole), "a whole file is there")
	FileAccess.set_unix_permissions(path, FileAccess.UNIX_READ_OWNER)
	check(SyncMap.ensure(map, path).is_empty() and FileAccess.get_file_as_bytes(path) == whole,
		"a whole file whose time cannot be changed is used as it is")
	FileAccess.set_unix_permissions(path, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(SyncMap.used_mark(path))


func named_and_pruned(map: MapCatalogue, whole: PackedByteArray) -> void:
	var folder: String = test_path("position_sync_%s" % SyncMap.UNSTAMPED)
	DirAccess.make_dir_recursive_absolute(folder)
	var unstamped: String = folder.path_join(SyncMap.path_for(map).get_file())
	check(SyncMap.is_unstamped(unstamped) and unstamped.get_file().contains(str(OS.get_process_id())),
		"a map with no stamp gets a file of this game alone: %s" % unstamped.get_file())
	check(_put(unstamped, whole) and SyncMap.ensure(map, unstamped).is_empty()
		and FileAccess.get_file_as_bytes(unstamped) == SyncMap.bytes_of(map), "a map with no stamp is written every time")
	var current: String = folder.path_join(SyncMap.name_of("0123456789abcdef"))
	check(_put(current, whole), "a stamped file is there")
	var written_at: int = FileAccess.get_modified_time(current)
	OS.delay_msec(1100)
	check(SyncMap.ensure(map, current).is_empty() and FileAccess.get_file_as_bytes(current) == whole,
		"a stamped file is kept, whatever its folder is called")
	var mark: String = SyncMap.used_mark(current)
	check(FileAccess.file_exists(mark) and FileAccess.get_modified_time(mark) > written_at,
		"and counts as used now, so no other game takes it for old")
	var other: String = folder.path_join(SyncMap.name_of("fedcba9876543210"))
	var json: Array[String] = [folder.path_join("map-v1-0123456789abcdef.json"), folder.path_join("map-v1-unhashed.json")]
	var foreign: Array[String] = []
	for name: String in ["notes.sync", "map-v1-mine.json", "map-v1-mine.sync", "map-v1--123456789abcde.sync",
			"map-v1-0123456789abcdef.sync.bak", "map-vx-0123456789abcdef.sync"] as Array[String]:
		foreign.append(folder.path_join(name))
	for path: String in [other] + json + foreign:
		check(_put(path, whole), "%s is there" % path.get_file())
	var other_written: int = FileAccess.get_modified_time(other)
	OS.delay_msec(1100)
	SyncMap.mark_used(other)
	SyncMap.prune(current, other_written + SyncMap.STALE_S + 1)
	check(FileAccess.file_exists(other), "an old file another game has just used is kept")
	var left: String = AtomicFile.staging_path(other)
	check(_put(left, whole), "a killed write left its file")
	var now: int = int(Time.get_unix_time_from_system())
	SyncMap.prune(current, now)
	check(FileAccess.file_exists(current) and FileAccess.file_exists(other), "a recent file of another map is kept")
	check(FileAccess.file_exists(left), "a write that may still run is kept")
	check(json.all(func(path: String) -> bool: return not FileAccess.file_exists(path)), "the old JSON files are deleted")
	SyncMap.prune(current, now + SyncMap.STALE_S + 60)
	check(not FileAccess.file_exists(other) and not FileAccess.file_exists(unstamped), "old packed files are deleted")
	check(not FileAccess.file_exists(left), "and what a killed write left")
	check(not FileAccess.file_exists(SyncMap.used_mark(other)), "and the mark of a deleted file")
	check(FileAccess.file_exists(current), "the current file stays, however old")
	check(foreign.all(func(path: String) -> bool: return FileAccess.file_exists(path)), "a file the game does not name is left alone")
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)


func refused_once(map: MapCatalogue, transport: CoreTransport) -> void:
	var damaged: PackedByteArray = SyncMap.bytes_of(map)
	damaged.encode_u32(SyncMap.HEADER, 7)
	var first: String = test_path("position_sync_refused.sync")
	var second: String = test_path("position_sync_refused_again.sync")
	for path: String in [first, second]:
		check(_put(path, damaged) and SyncMap.is_whole(path), "a damaged file of the right length passes for whole")
	transport.load_sync(first)
	if not await await_until(func() -> bool:
			transport.flush()
			return not FileAccess.file_exists(first) and transport.sync_state == "loaded", 10.0, "the refused file written again"):
		return
	transport.load_sync(second)
	if not await await_until(func() -> bool:
			transport.flush()
			return transport.sync_state != "loaded", 10.0, "the second refusal"):
		return
	check(transport.sync_state != "writing" and FileAccess.file_exists(second), "a second refusal is left as it is: %s" % transport.sync_state)
	DirAccess.remove_absolute(second)


func stamped() -> void:
	var manifest: String = test_path("position_sync_manifest.json")
	check(SyncMap.stamp_of("a", manifest) == SyncMap.UNSTAMPED, "a bake without a manifest gives no stamp")
	AtomicFile.write_text(manifest, "one bake")
	var stamp: String = SyncMap.stamp_of("a", manifest)
	check(stamp == SyncMap.stamp_of("a", manifest) and stamp != SyncMap.UNSTAMPED, "one map and bake: one stamp")
	check(stamp != SyncMap.stamp_of("b", manifest), "another map: another stamp")
	check(SyncMap.stamp_of("", manifest) == SyncMap.UNSTAMPED, "a map made room by room has none")
	AtomicFile.write_text(manifest, "another bake")
	check(stamp != SyncMap.stamp_of("a", manifest), "the same map with other baked maze flags: another stamp")
	DirAccess.remove_absolute(manifest)


func read_back(bytes: PackedByteArray) -> Array[Dictionary]:
	var file := StreamPeerBuffer.new()
	file.data_array = bytes
	check(file.get_string(8) == "MUMESYNC" and file.get_u32() == 1, "the file says what it is")
	var room_count: int = file.get_u32()
	var text_count: int = file.get_u32()
	var target_count: int = file.get_u32()
	var text_bytes: int = file.get_u32()
	var text_starts: Array[int] = numbers(file, text_count + 1)
	var room_texts: Array[int] = numbers(file, room_count * 4)
	var ids: Array[int] = []
	for i: int in room_count:
		ids.append(file.get_64())
	var flags: Array[int] = []
	for i: int in room_count * 6:
		flags.append(file.get_u8())
	var exit_starts: Array[int] = numbers(file, room_count * 6 + 1)
	var targets: Array[int] = numbers(file, target_count)
	var text_at: int = file.get_position()
	check(text_at + text_bytes == bytes.size(), "the texts end the file")
	var out: Array[Dictionary] = []
	for i: int in room_count:
		var texts: Array[String] = []
		for column: int in 4:
			var number: int = room_texts[i * 4 + column]
			texts.append(bytes.slice(text_at + text_starts[number], text_at + text_starts[number + 1]).get_string_from_utf8())
		var exits: Dictionary = {}
		for d: int in 6:
			var at: int = i * 6 + d
			exits[SyncMap.DIRECTIONS[d]] = {"flags": flags[at], "to": targets.slice(exit_starts[at], exit_starts[at + 1])}
		out.append({"key": texts[0], "name": texts[1], "desc": texts[2], "terrain": texts[3], "id": ids[i], "exits": exits})
	return out


func numbers(file: StreamPeerBuffer, count: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in count:
		out.append(file.get_u32())
	return out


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
	var own: String = SyncMap.path_for(map)
	check(SyncMap.is_unstamped(own) and not FileAccess.file_exists(own), "this game's unstamped file is deleted once the core holds the map")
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
	await refused_once(map, transport)
	link.close()
	link.queue_free()
	await process_frame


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


func _put(path: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var stored: bool = file.store_buffer(bytes)
	file.close()
	return stored
