class_name SyncMap
extends RefCounted

const FOLDER: String = "user://sync"
const UNSTAMPED: String = "unstamped"
const MAGIC: String = "MUMESYNC"
const VERSION: int = 1
const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const EXISTS: int = 1
const HIDDEN: int = 2
const DOOR: int = 4
const RANDOM: int = 8
const COUNTS: int = 5
const HEADER: int = 8 + COUNTS * 4
const TEXT_COLUMNS: int = 4


class Texts:
	extends RefCounted
	var bytes: PackedByteArray = []
	var starts: PackedInt32Array = [0]
	var _numbers: Dictionary[String, int] = {}

	func number_of(text: String) -> int:
		var known: int = _numbers.get(text, -1)
		if known >= 0:
			return known
		var number: int = _numbers.size()
		_numbers[text] = number
		bytes.append_array(text.to_utf8_buffer())
		starts.append(bytes.size())
		return number


static func stamp_of(seed_sum: String, manifest: String) -> String:
	if seed_sum.is_empty() or not manifest.is_absolute_path() or not FileAccess.file_exists(manifest):
		return UNSTAMPED
	return ("%s %s" % [seed_sum, FileAccess.get_sha256(manifest)]).sha256_text().left(16)


static func path_for(map: MapCatalogue) -> String:
	var stamp: String = UNSTAMPED
	if not map.source_hash.is_empty():
		stamp = stamp_of(map.source_hash, MapBake.in_map(map, BakedRooms.NAME).get_base_dir().path_join(RoomTable.MANIFEST))
	return "%s/map-v%d-%s.sync" % [FOLDER, VERSION, stamp]


static func bytes_of(map: MapCatalogue, maze: Callable = Callable()) -> PackedByteArray:
	var rooms: RoomTable = map.room_table
	var count: int = rooms.size()
	var descriptions: PackedStringArray = rooms.column("description")
	var terrains: PackedStringArray = rooms.column("terrain")
	var texts := Texts.new()
	var room_texts: PackedInt32Array = []
	room_texts.resize(count * TEXT_COLUMNS)
	var server_ids: PackedInt64Array = []
	server_ids.resize(count)
	var exit_flags: PackedByteArray = []
	exit_flags.resize(count * DIRECTIONS.size())
	var exit_starts: PackedInt32Array = []
	exit_starts.resize(count * DIRECTIONS.size() + 1)
	var targets: PackedInt32Array = []
	for i: int in count:
		var id: String = rooms.id_at(i)
		room_texts[i * TEXT_COLUMNS] = texts.number_of(id)
		room_texts[i * TEXT_COLUMNS + 1] = texts.number_of(rooms.name_at(i))
		room_texts[i * TEXT_COLUMNS + 2] = texts.number_of(descriptions[i])
		room_texts[i * TEXT_COLUMNS + 3] = texts.number_of(terrains[i] if terrains[i] != "UNDEFINED" else "")
		var server: String = rooms.server_at(i)
		server_ids[i] = int(server) if server.is_valid_int() else 0
		var ways: int = RANDOM if maze.is_valid() and bool(maze.call(id)) else 0
		var exits: Dictionary = rooms.exits_at(i)
		for d: int in DIRECTIONS.size():
			var at: int = i * DIRECTIONS.size() + d
			var flags: int = flags_of(exits.get(DIRECTIONS[d], {}))
			if flags & EXISTS != 0:
				exit_flags[at] = flags | ways
				targets.append_array(rooms.leads_at(i, DIRECTIONS[d]))
			exit_starts[at + 1] = targets.size()
	var out: PackedByteArray = MAGIC.to_ascii_buffer()
	out.append_array(PackedInt32Array([VERSION, count, texts.starts.size() - 1, targets.size(), texts.bytes.size()]).to_byte_array())
	for part: PackedByteArray in [texts.starts.to_byte_array(), room_texts.to_byte_array(), server_ids.to_byte_array(),
			exit_flags, exit_starts.to_byte_array(), targets.to_byte_array(), texts.bytes] as Array[PackedByteArray]:
		out.append_array(part)
	return out


static func flags_of(entry: Dictionary) -> int:
	var flags: Array = entry.get("flags", [])
	if not flags.has("EXIT"):
		return 0
	var door_flags: Array = entry.get("door_flags", [])
	return EXISTS | (HIDDEN if door_flags.has("HIDDEN") else 0) | (DOOR if flags.has("DOOR") else 0) | (RANDOM if flags.has("RANDOM") else 0)


static func is_whole(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var header: PackedByteArray = file.get_buffer(HEADER)
	if header.size() < HEADER or header.slice(0, MAGIC.length()) != MAGIC.to_ascii_buffer():
		return false
	var counts: PackedInt32Array = header.slice(MAGIC.length()).to_int32_array()
	var exits: int = counts[1] * DIRECTIONS.size()
	var length: int = HEADER + 4 * (counts[2] + 1 + counts[1] * TEXT_COLUMNS + exits + 1 + counts[3]) + 8 * counts[1] + exits + counts[4]
	return counts[0] == VERSION and file.get_length() == length


static func write(map: MapCatalogue, path: String, maze: Callable = Callable()) -> String:
	var folder: String = path.get_base_dir()
	var made: Error = DirAccess.make_dir_recursive_absolute(folder)
	if made != OK and not DirAccess.dir_exists_absolute(folder):
		return "cannot make %s (error %d)" % [folder, made]
	var wrote: Error = store(path, bytes_of(map, maze))
	return "" if wrote == OK else "cannot write %s (error %d)" % [path, wrote]


static func store(path: String, bytes: PackedByteArray) -> Error:
	var pending: String = AtomicFile.staging_path(path)
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored: bool = file.store_buffer(bytes)
	file.close()
	var result: Error = OK if stored and is_whole(pending) else ERR_FILE_CANT_WRITE
	if result == OK:
		result = DirAccess.rename_absolute(pending, path)
	if result != OK:
		DirAccess.remove_absolute(pending)
	return result


static func ensure(map: MapCatalogue, path: String, maze: Callable = Callable()) -> String:
	if not path.contains(UNSTAMPED) and is_whole(path):
		return ""
	return write(map, path, maze)


class Job:
	extends RefCounted
	var path: String = ""
	var error: String = ""
	var _task: int = -1
	var _map: MapCatalogue
	var _held: Job = null

	func _init(map: MapCatalogue) -> void:
		_map = map
		_held = self
		_task = Workers.start(_run, null, true, "sync map")

	func _run() -> void:
		var map: MapCatalogue = _map
		path = SyncMap.path_for(map)
		error = SyncMap.ensure(map, path, func(id: String) -> bool: return BakedRooms.maze(map, id))
		_map = null

	func done() -> bool:
		if _task < 0 or not Workers.is_done(_task):
			return false
		Workers.wait(_task)
		Workers.forget(_task)
		_task = -1
		_map = null
		_held = null
		return true

	func finish() -> void:
		if _task >= 0:
			Workers.wait(_task)
			Workers.forget(_task)
			_task = -1
		_map = null
		_held = null
