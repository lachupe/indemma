class_name WorldPack
extends RefCounted

# The one reader of the world pack's binary twins (FEAT.519, ADR 0262): a bake output the game reads (bake/godot_variant.py
# TWINNED: world.json, heights.json, the edge table ...) is read from its twin, NAME.var beside NAME.json or NAME.json.gz, Godot's
# own Variant encoding in FileAccess's compressed file (FileAccess.get_var()), never by parsing its JSON. The twin holds what
# JSON.parse() gives for the JSON (every number a float, the JSON's keys and order; tests/world_pack_twins_smoke.gd holds the
# two deep-equal on the shipped files), so the readers' code is unchanged. bake/godot_variant.py is the twins' one writer (the
# world bake's manifest step, bake/transform_edges.py).
#
# Callers keep naming the JSON file (its name is the fact; BakeFolder.world_path()): twin_of() is the file read.
#   read(path)     the twin's value, or null where neither the JSON nor its twin is there (a bake folder without that file, as
#                  before). A JSON without its twin is a loud error that names the step that writes it, and null.
#   cached(path)   as read(), kept by the twin's path while its modified time and length stay; SHARED between callers and
#                  threads: read it, never write into it (duplicate(true) first).
#   exists(path)   whether the file is there (its twin or its JSON).
#   forget()       drops the cache (with JsonFile.forget()).
# tests/test_world_pack_twins.py forbids reading these files' JSON anywhere in src/. Any thread.

const SUFFIX: String = ".var"

## twin path -> [modified time, length, the value]. Behind _lock.
static var _kept: Dictionary = {}
static var _lock: Mutex = Mutex.new()

## The twin of a world pack file: NAME.json or NAME.json.gz -> NAME.var in the same folder (bake/godot_variant.py twin_name():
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
			push_error(("WorldPack: %s has no binary twin %s. The bake writes it (bake/godot_variant.py: the world bake's manifest step, "
				+ "bake/transform_edges.py for the edge table); a folder from before the twins: python3 -m bake.godot_variant twin --all %s")
				% [path, twin.get_file(), ProjectSettings.globalize_path(path.get_base_dir())])
		return null
	return read_file(twin)

static func read_file(binary: String) -> Variant:
	if binary.is_empty() or not FileAccess.file_exists(binary):
		return null
	var file := FileAccess.open_compressed(binary, FileAccess.READ, FileAccess.COMPRESSION_DEFLATE)
	if file == null:
		push_error("WorldPack: %s does not open (%s)" % [binary, error_string(FileAccess.get_open_error())])
		return null
	var value: Variant = file.get_var()
	if file.get_error() != OK:
		push_error("WorldPack: %s does not read (%s)" % [binary, error_string(file.get_error())])
		return null
	return value

static func cached(path: String) -> Variant:
	var twin: String = twin_of(path)
	if not FileAccess.file_exists(twin):
		return read(path)
	var stamp: int = FileAccess.get_modified_time(twin)
	var length: int = _length_of(twin)
	_lock.lock()
	var kept: Variant = _kept.get(twin)
	_lock.unlock()
	if kept is Array and int(kept[0]) == stamp and int(kept[1]) == length:
		return kept[2]
	var value: Variant = read(path)
	_lock.lock()
	_kept[twin] = [stamp, length, value]
	_lock.unlock()
	return value

static func forget() -> void:
	_lock.lock()
	_kept = {}
	_lock.unlock()

static func _length_of(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else -1
