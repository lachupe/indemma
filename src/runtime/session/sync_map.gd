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
const STALE_S: int = 7 * 24 * 60 * 60
const USED: String = ".used"
const HEX: String = "0123456789abcdef"
const DIGITS: String = "0123456789"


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
	if stamp == UNSTAMPED:
		stamp = "%s-%d" % [UNSTAMPED, OS.get_process_id()]
	return "%s/%s" % [FOLDER, name_of(stamp)]


static func name_of(stamp: String) -> String:
	return "map-v%d-%s.sync" % [VERSION, stamp]


static func is_unstamped(path: String) -> bool:
	return path.get_file().begins_with(name_of(UNSTAMPED).get_basename())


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
	DirAccess.remove_absolute(pending)
	var result: Error = OK if IoQueue.write_append(pending, [bytes]) and is_whole(pending) else ERR_FILE_CANT_WRITE
	if result == OK:
		result = DirAccess.rename_absolute(pending, path)
	if result != OK:
		DirAccess.remove_absolute(pending)
	return result


static func ensure(map: MapCatalogue, path: String, maze: Callable = Callable()) -> String:
	if not is_unstamped(path) and is_whole(path):
		mark_used(path)
		return ""
	return write(map, path, maze)


static func used_mark(path: String) -> String:
	return path + USED


static func mark_used(path: String) -> void:
	IoQueue.write_replace(used_mark(path), "used\n", false)


static func loaded(path: String, now: int) -> void:
	if is_unstamped(path):
		DirAccess.remove_absolute(path)
	IoQueue.in_order(prune.bind(path, now))


static func prune(current: String, now: int) -> void:
	var folder: String = current.get_base_dir()
	var oldest: int = now - STALE_S
	var kept: PackedStringArray = [current.get_file(), used_mark(current).get_file()]
	for name: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(name)
		if is_own_json(name) or (is_own_packed(name) and not kept.has(name) and last_used(path) < oldest):
			DirAccess.remove_absolute(path)


static func last_used(path: String) -> int:
	var file: String = path.trim_suffix(USED)
	var times: int = 0
	for part: String in [path, file, used_mark(file)] as Array[String]:
		if FileAccess.file_exists(part):
			times = maxi(times, FileAccess.get_modified_time(part))
	return times


static func is_own_json(name: String) -> bool:
	if not name.begins_with("map-v1-") or not name.ends_with(".json"):
		return false
	var stamp: String = name.trim_prefix("map-v1-").trim_suffix(".json")
	return stamp == "unhashed" or is_hash(stamp)


static func is_own_packed(name: String) -> bool:
	var parts: PackedStringArray = name.split(".")
	if parts.size() < 2 or parts[1] != "sync":
		return false
	var head: PackedStringArray = parts[0].split("-")
	if head.size() < 3 or head[0] != "map" or not head[1].begins_with("v") or not is_made_of(head[1].substr(1), DIGITS):
		return false
	var stamped_file: bool = head.size() == 3 and is_hash(head[2])
	var unstamped_file: bool = head[2] == UNSTAMPED and (head.size() == 3 or (head.size() == 4 and is_made_of(head[3], DIGITS)))
	if not stamped_file and not unstamped_file:
		return false
	var rest: PackedStringArray = parts.slice(2)
	if not rest.is_empty() and rest[0] == USED.trim_prefix("."):
		rest = rest.slice(1)
	return rest.is_empty() or (rest.size() == 3 and rest[2] == "tmp"
		and is_made_of(rest[0].trim_prefix("-"), DIGITS) and is_made_of(rest[1].trim_prefix("-"), DIGITS))


static func is_hash(text: String) -> bool:
	return text.length() == 16 and is_made_of(text, HEX)


static func is_made_of(text: String, letters: String) -> bool:
	for letter: String in text:
		if not letters.contains(letter):
			return false
	return not text.is_empty()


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
