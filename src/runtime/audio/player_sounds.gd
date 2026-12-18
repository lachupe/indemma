class_name PlayerSounds
extends RefCounted

const FOLDER: String = "user://sounds"
const ZONES: String = "music.zone"
const DEFAULT: String = "music.default"
const KINDS: PackedStringArray = ["ogg", "mp3", "wav"]

var folder: String = ""
var files: Dictionary[String, String] = {}
var zones: Dictionary[String, String] = {}
var broken: Dictionary[String, bool] = {}

func _init(where: String = "") -> void:
	folder = where
	if folder.is_empty():
		return
	files = found_in(folder)
	zones = found_in(folder.path_join(ZONES))

static func found_in(where: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if not DirAccess.dir_exists_absolute(where):
		return out
	var names: PackedStringArray = DirAccess.get_files_at(where)
	names.sort()
	for file: String in names:
		var id: String = file.get_basename()
		if file.get_extension().to_lower() in KINDS and not id.is_empty() and not out.has(id):
			out[id] = where.path_join(file)
	return out

func has(id: String) -> bool:
	return files.has(id)

func path_of(id: String) -> String:
	return readable(str(files.get(id, "")))

func zone_path(key: String) -> String:
	return readable(str(zones.get(key, "")))

func readable(path: String) -> String:
	return "" if path.is_empty() or broken.has(path) or not FileAccess.file_exists(path) else path

func lose(path: String) -> bool:
	if broken.has(path):
		return false
	broken[path] = true
	return true

func default_path() -> String:
	return path_of(DEFAULT)

func new_ids(catalogue: SoundCatalogue) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in files:
		if id != DEFAULT and not catalogue.has(id):
			out.append(id)
	return out

static func make_folder() -> String:
	DirAccess.make_dir_recursive_absolute(FOLDER.path_join(ZONES))
	return ProjectSettings.globalize_path(FOLDER)
