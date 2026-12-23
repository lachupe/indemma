class_name ShaderCatalogue
extends RefCounted

const UNDER: String = "res://src"
const EXTENSION: String = "gdshader"
const REMAP: String = ".remap"


static func files(under: String = UNDER) -> Array[String]:
	var found: Array[String] = []
	_gather(under, found)
	found.sort()
	return found


static func _gather(folder: String, found: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file.trim_suffix(REMAP))
		if path.get_extension() == EXTENSION and not found.has(path):
			found.append(path)
	for inner: String in DirAccess.get_directories_at(folder):
		_gather(folder.path_join(inner), found)


static func shader_of(path: String) -> Shader:
	return load(path) as Shader if ResourceLoader.exists(path) else null


static func mode_of(path: String) -> int:
	var shader: Shader = shader_of(path)
	return shader.get_mode() if shader != null else -1


static func of_mode(mode: Shader.Mode, under: String = UNDER) -> Array[String]:
	var found: Array[String] = []
	for path: String in files(under):
		if mode_of(path) == mode:
			found.append(path)
	return found


static func spatial(under: String = UNDER) -> Array[String]:
	return of_mode(Shader.MODE_SPATIAL, under)


static func not_spatial(under: String = UNDER) -> Array[String]:
	var found: Array[String] = []
	for path: String in files(under):
		if mode_of(path) != Shader.MODE_SPATIAL:
			found.append(path)
	return found
