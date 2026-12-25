class_name WorldPack
extends RefCounted

const SUFFIX: String = ".var"

## twin path -> [modified time, length, the value]. Behind _lock.
static var _kept: Dictionary = {}
static var _lock: Mutex = Mutex.new()

## The twin of a world pack file: NAME.json or NAME.json.gz -> NAME.var in the same folder (bake/shared/godot_variant.py twin_name():
## a trailing .gz, then a trailing .json, taken off, .var put on).
static func twin_of(path: String) -> String:
	var stem: String = path.trim_suffix(".gz")
	return stem.trim_suffix(".json") + SUFFIX

static func exists(path: String) -> bool:
	if path.is_empty():
		return false
	return FileAccess.file_exists(twin_of(path)) or FileAccess.file_exists(path)

static func read(path: String) -> Variant:
	if path.is_empty():
		return null
	var twin: String = twin_of(path)
	if not FileAccess.file_exists(twin):
		if FileAccess.file_exists(path):
			push_error(("WorldPack: %s has no binary twin %s. The bake writes it (bake/shared/godot_variant.py: the world bake's manifest step, "
				+ "bake/edges/transform_edges.py for the edge table); a folder from before the twins: python3 -m bake.shared.game_rows twin --all %s")
				% [path, twin.get_file(), ProjectSettings.globalize_path(path.get_base_dir())])
		return null
	var file: CompressedFile = CompressedFile.read(twin)
	if not file.error.is_empty():
		push_error("WorldPack: %s %s" % [twin, file.error])
		return null
	return file.value

static func cached(path: String) -> Variant:
	var twin: String = twin_of(path)
	if not FileAccess.file_exists(twin):
		return read(path)
	var stamp: Array = stamp_of(twin)
	_lock.lock()
	var kept: Variant = _kept.get(twin)
	_lock.unlock()
	if kept is Array and kept[0] == stamp:
		return kept[1]
	var value: Variant = read(path)
	_lock.lock()
	_kept[twin] = [stamp, value]
	_lock.unlock()
	return value

static func stamp_of(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return [path]
	return [path, FileAccess.get_modified_time(path), _length_of(path)]

static func forget() -> void:
	_lock.lock()
	_kept = {}
	_lock.unlock()

static func _length_of(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else -1
