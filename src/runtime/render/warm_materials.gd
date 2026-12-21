class_name WarmMaterials
extends RefCounted

const FOLDER: String = "res://src/runtime/world/shaders"
const SHARED_FOLDER: String = "res://src/shared/world/shaders"
const FOLDERS: PackedStringArray = [FOLDER, SHARED_FOLDER]
static var _reported_loads: Dictionary[String, bool] = {}

static func shader_paths() -> Array[String]:
	var found: Array[String] = []
	for folder: String in FOLDERS:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			var name: String = file.trim_suffix(".remap")
			if name.ends_with(".gdshader"):
				found.append(folder + "/" + name)
	found.sort()
	return found

static func all() -> Array[Material]:
	var found: Array[Material] = made(shader_paths())
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.6, 0.6, 0.6)
	plain.roughness = 0.85
	found.append(plain)
	return found

static func of(ids: Array[String]) -> Array[Material]:
	var paths: Array[String] = []
	for id: String in ids:
		if id.begins_with("res://"):
			paths.append(id)
	return made(paths)

static func made(paths: Array[String]) -> Array[Material]:
	var found: Array[Material] = []
	for path: String in paths:
		var first: bool = not _reported_loads.has(path)
		if first:
			_reported_loads[path] = true
			ShaderWarmup.report_shader("material_load", "%s load" % path, path)
		var shader := load(path) as Shader if ResourceLoader.exists(path) else null
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			if first:
				ShaderWarmup.report_shader("material_load", "%s skipped %s" % [path, "missing" if shader == null else "not spatial"], path)
			continue
		var material := ShaderMaterial.new()
		material.shader = shader
		found.append(material)
		if first:
			ShaderWarmup.report_shader("material_load", "%s loaded" % path, path)
	return found
