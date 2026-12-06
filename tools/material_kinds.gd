extends SceneTree

const INDEX_NAME: String = "index.json"


func _initialize() -> void:
	var checking: bool = OS.get_cmdline_user_args().has("--check")
	var stale: PackedStringArray = differences()
	if checking:
		for line: String in stale:
			printerr("material_kinds: stale: ", line)
		print("material_kinds: ", "stale, run tools/material_kinds.sh" if not stale.is_empty() else "current")
		quit(1 if not stale.is_empty() else 0)
		return
	var written: int = write()
	print("material_kinds: %d kinds written, %d were stale" % [written, stale.size()])
	quit(0)


static func differences() -> PackedStringArray:
	var found: PackedStringArray = []
	var wanted: Dictionary[String, BaseMaterial3D] = MaterialLibrary.kinds()
	var folder: String = MaterialLibrary.KINDS_DIR
	for file: String in _saved_files(folder):
		if not wanted.has(file.get_basename()):
			found.append("%s is no kind" % file)
	for kind: String in wanted:
		var path: String = MaterialLibrary.kind_path(kind)
		if not FileAccess.file_exists(path):
			found.append("%s is missing" % path)
			continue
		var saved := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BaseMaterial3D
		if saved == null or not same(saved, wanted[kind]):
			found.append("%s differs" % path)
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(INDEX_NAME)))
	if index != index_of(wanted):
		found.append("%s differs" % folder.path_join(INDEX_NAME))
	return found


static func write() -> int:
	var wanted: Dictionary[String, BaseMaterial3D] = MaterialLibrary.kinds()
	var folder: String = MaterialLibrary.KINDS_DIR
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	for file: String in _saved_files(folder):
		if not wanted.has(file.get_basename()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(file)))
	var written: int = 0
	for kind: String in wanted:
		var path: String = MaterialLibrary.kind_path(kind)
		if FileAccess.file_exists(path):
			var saved := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BaseMaterial3D
			if saved != null and same(saved, wanted[kind]):
				continue
		if ResourceSaver.save(wanted[kind], path) != OK:
			push_error("material_kinds: could not save " + path)
			continue
		written += 1
	var out := FileAccess.open(folder.path_join(INDEX_NAME), FileAccess.WRITE)
	out.store_string(JSON.stringify(index_of(wanted), "\t", true) + "\n")
	return written


static func index_of(wanted: Dictionary[String, BaseMaterial3D]) -> Dictionary:
	var index: Dictionary = {}
	var names: Array = wanted.keys()
	names.sort()
	for kind: String in names:
		var key: String = MaterialLibrary.shader_key(wanted[kind])
		if not index.has(key):
			index[key] = kind
	return index


static func same(saved: BaseMaterial3D, wanted: BaseMaterial3D) -> bool:
	if saved.get_class() != wanted.get_class():
		return false
	for property: Dictionary in wanted.get_property_list():
		var name: String = property["name"]
		if not (int(property["usage"]) & PROPERTY_USAGE_STORAGE) or name.begins_with("resource_"):
			continue
		if saved.get(name) != wanted.get(name):
			return false
	return true


static func _saved_files(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			found.append(file)
	return found
