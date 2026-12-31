class_name WorldPack
extends RefCounted
const LapSpy_world_pack = preload("res://tools/lap_spy.gd")

const SUFFIX: String = ".var"

## twin path -> [modified time, length, the value]. Behind _lock.
static var _kept: Dictionary = {}
static var _lock: Mutex = Mutex.new()

## The twin of a world pack file: NAME.json or NAME.json.gz -> NAME.var in the same folder (bake/shared/godot_variant.py twin_name():
## a trailing .gz, then a trailing .json, taken off, .var put on).
static func twin_of(path: String) -> String:
	LapSpy_world_pack.lap("world_pack:13")
	var stem: String = path.trim_suffix(".gz")
	LapSpy_world_pack.lap("world_pack:14")
	return stem.trim_suffix(".json") + SUFFIX

static func exists(path: String) -> bool:
	LapSpy_world_pack.lap("world_pack:17")
	if path.is_empty():
		LapSpy_world_pack.lap("world_pack:18")
		return false
	LapSpy_world_pack.lap("world_pack:19")
	return FileAccess.file_exists(twin_of(path)) or FileAccess.file_exists(path)

static func read(path: String) -> Variant:
	LapSpy_world_pack.lap("world_pack:22")
	if path.is_empty():
		LapSpy_world_pack.lap("world_pack:23")
		return null
	LapSpy_world_pack.lap("world_pack:24")
	var twin: String = twin_of(path)
	LapSpy_world_pack.lap("world_pack:25")
	if not FileAccess.file_exists(twin):
		LapSpy_world_pack.lap("world_pack:26")
		if FileAccess.file_exists(path):
			LapSpy_world_pack.lap("world_pack:27")
			push_error(("WorldPack: %s has no binary twin %s. The bake writes it (bake/shared/godot_variant.py: the world bake's manifest step, "
				+ "bake/edges/transform_edges.py for the edge table); a folder from before the twins: python3 -m bake.shared.game_rows twin --all %s")
				% [path, twin.get_file(), ProjectSettings.globalize_path(path.get_base_dir())])
		LapSpy_world_pack.lap("world_pack:30")
		return null
	LapSpy_world_pack.lap("world_pack:31")
	var file: CompressedFile = CompressedFile.read(twin)
	LapSpy_world_pack.lap("world_pack:32")
	if not file.error.is_empty():
		LapSpy_world_pack.lap("world_pack:33")
		push_error("WorldPack: %s %s" % [twin, file.error])
		LapSpy_world_pack.lap("world_pack:34")
		return null
	LapSpy_world_pack.lap("world_pack:35")
	return file.value

static func cached(path: String) -> Variant:
	LapSpy_world_pack.lap("world_pack:38")
	var twin: String = twin_of(path)
	LapSpy_world_pack.lap("world_pack:39")
	if not FileAccess.file_exists(twin):
		LapSpy_world_pack.lap("world_pack:40")
		return read(path)
	LapSpy_world_pack.lap("world_pack:41")
	var stamp: int = FileAccess.get_modified_time(twin)
	LapSpy_world_pack.lap("world_pack:42")
	var length: int = _length_of(twin)
	LapSpy_world_pack.lap("world_pack:43")
	_lock.lock()
	LapSpy_world_pack.lap("world_pack:44")
	var kept: Variant = _kept.get(twin)
	LapSpy_world_pack.lap("world_pack:45")
	_lock.unlock()
	LapSpy_world_pack.lap("world_pack:46")
	if kept is Array and int(kept[0]) == stamp and int(kept[1]) == length:
		LapSpy_world_pack.lap("world_pack:47")
		return kept[2]
	LapSpy_world_pack.lap("world_pack:48")
	var value: Variant = read(path)
	LapSpy_world_pack.lap("world_pack:49")
	_lock.lock()
	LapSpy_world_pack.lap("world_pack:50")
	_kept[twin] = [stamp, length, value]
	LapSpy_world_pack.lap("world_pack:51")
	_lock.unlock()
	LapSpy_world_pack.lap("world_pack:52")
	return value

static func forget() -> void:
	LapSpy_world_pack.lap("world_pack:55")
	_lock.lock()
	LapSpy_world_pack.lap("world_pack:56")
	_kept = {}
	LapSpy_world_pack.lap("world_pack:57")
	_lock.unlock()

static func _length_of(path: String) -> int:
	LapSpy_world_pack.lap("world_pack:60")
	var file := FileAccess.open(path, FileAccess.READ)
	LapSpy_world_pack.lap("world_pack:61")
	return file.get_length() if file != null else -1
