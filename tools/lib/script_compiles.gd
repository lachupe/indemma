extends RefCounted

const ROOTS: PackedStringArray = ["res://src", "res://scenes", "res://bake", "res://tools", "res://tests"]

static func scripts_under(folder: String, into: PackedStringArray) -> void:
	for name: String in DirAccess.get_directories_at(folder):
		if not name.begins_with("."):
			scripts_under(folder.path_join(name), into)
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension() == "gd":
			into.append(folder.path_join(name))

static func scripts(roots: PackedStringArray = ROOTS) -> PackedStringArray:
	var paths: PackedStringArray = []
	for folder: String in roots:
		scripts_under(folder, paths)
	paths.sort()
	return paths

static func compiles(path: String) -> bool:
	var script: Script = load(path) as Script
	return script != null and (script.can_instantiate()
		or (script.has_method(&"is_abstract") and bool(script.call(&"is_abstract"))))

static func loaded_and_broken() -> PackedStringArray:
	var broken: PackedStringArray = []
	for path: String in scripts():
		if ResourceLoader.has_cached(path) and not compiles(path):
			broken.append(path)
	return broken
