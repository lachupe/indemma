class_name SyncMap
extends RefCounted

# The map the built-in MMapper core's position sync reads (FEAT.414, ADR 0176): Indemma's own map, written as the file
# MMapper's src/frontend/FrontendSync.h describes, for MumeCoreGodot.load_sync_map(). With it MMapper.Map.Position carries
# `sync {how, room, candidates, count, steps}`, its rooms named by the keys written here: the catalogue's map ids, so
# MapMatch reads them back in the same map without a look-up.
#
#   {"rooms": [{"key": "812", "name": "...", "desc": "...", "terrain": "FOREST", "id": 4711,
#               "exits": {"n": {"to": [3, 9], "hidden": false, "door": true, "random": false}, ...}}, ...]}
#
# `to` are indexes into `rooms` (every target of the exit the map holds); `id` is MUME's room number, absent where the
# map has none; `terrain` is the XML's word, which is MMapper's RoomTerrainEnum name (UNDEFINED is left out). An exit is
# written as the map holds it, the secrets not yet found included: the sync must know them all. `hidden` is the door's
# HIDDEN flag; `door` the exit's DOOR; `random` the exit's RANDOM, and every exit of a maze's room (MazeRule), whose
# ways MUME shuffles.
#
# The file is made once per map file (its hash names it, in user://sync/), on a worker (write_async()), since a whole
# map is some megabytes; a map without a hash (one built room by room, the tests') is written every time.

const FOLDER: String = "user://sync"
## Bumped when what is written changes, so that an old file of the same map is not read.
const FORMAT: int = 1
const LETTERS: Dictionary[String, String] = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}

## Where the file for `map` goes.
static func path_for(map: MapCatalogue) -> String:
	var name: String = map.source_hash.left(16) if not map.source_hash.is_empty() else "unhashed"
	return "%s/map-v%d-%s.json" % [FOLDER, FORMAT, name]

## The file's rooms, in the order their indexes count. `maze` answers whether a room is a maze's (a MazeRule's
## is_maze(); none: no room is).
static func rooms_of(map: MapCatalogue, maze: Callable = Callable()) -> Array[Dictionary]:
	var ids: Array[String] = []
	ids.assign(map.rooms.keys())
	var index: Dictionary[String, int] = {}
	for i: int in ids.size():
		index[ids[i]] = i
	var out: Array[Dictionary] = []
	out.resize(ids.size())
	for i: int in ids.size():
		var id: String = ids[i]
		var room: Dictionary = map.rooms[id]
		var in_maze: bool = maze.is_valid() and bool(maze.call(id))
		var record: Dictionary = {"key": id, "name": str(room.get("name", "")),
			"desc": MapCatalogue.first_field(room, "description")}
		var terrain: String = MapCatalogue.first_field(room, "terrain")
		if not terrain.is_empty() and terrain != "UNDEFINED":
			record["terrain"] = terrain
		var server: String = str(room.get("server_id", ""))
		if server.is_valid_int():
			record["id"] = int(server)
		var exits: Dictionary = {}
		var raw: Dictionary = room.get("exits", {})
		for direction: String in raw:
			if not LETTERS.has(direction):
				continue
			var entry: Dictionary = raw[direction]
			var flags: Array = entry.get("flags", [])
			if not flags.has("EXIT"):
				continue
			var to: Array[int] = []
			for target: Variant in entry.get("outgoing", []):
				if index.has(str(target)):
					to.append(index[str(target)])
			exits[LETTERS[direction]] = {"to": to, "hidden": (entry.get("door_flags", []) as Array).has("HIDDEN"),
				"door": flags.has("DOOR"), "random": flags.has("RANDOM") or in_maze}
		record["exits"] = exits
		out[i] = record
	return out

## Writes the file for `map` unless it is there already; "" when it is there, else why not.
static func write(map: MapCatalogue, path: String, maze: Callable = Callable()) -> String:
	if not map.source_hash.is_empty() and FileAccess.file_exists(path):
		return ""
	var made: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if made != OK and not DirAccess.dir_exists_absolute(path.get_base_dir()):
		return "cannot make %s (error %d)" % [path.get_base_dir(), made]
	# One line (a whole map is megabytes), renamed into place: a reader never finds half a file.
	var wrote: Error = JsonFile.write(path, {"rooms": rooms_of(map, maze)}, JsonFile.Style.COMPACT)
	return "" if wrote == OK else "cannot write %s (error %d)" % [path, wrote]

## A write on a worker: poll done() on the main thread, then read error.
class Job:
	extends RefCounted
	var path: String
	var error: String = ""
	var _task: int = -1
	var _map: MapCatalogue
	## The job holds itself while its worker runs (the worker's Callable does not), let go in done() or finish().
	var _held: Job = null

	func _init(map: MapCatalogue) -> void:
		_map = map
		path = SyncMap.path_for(map)
		_held = self
		_task = Workers.start(_run, null, false, "sync map")

	## Its own MazeRule: the catalogue's keeps what it worked out for the main thread's readers.
	func _run() -> void:
		var maze := MazeRule.new(_map)
		error = SyncMap.write(_map, path, maze.is_maze)
		# The map is let go here, so that a job nobody asks done() of (its transport dropped) does not keep it.
		_map = null

	## Whether the file is written (or failed); true once, after which the job is spent.
	func done() -> bool:
		if _task < 0 or not Workers.is_done(_task):
			return false
		Workers.wait(_task)
		Workers.forget(_task)
		_task = -1
		_map = null
		_held = null
		return true

	## The task is waited for: a job dropped while its worker still runs (a map replaced, the game closing).
	func finish() -> void:
		if _task >= 0:
			Workers.wait(_task)
			Workers.forget(_task)
			_task = -1
		_map = null
		_held = null
