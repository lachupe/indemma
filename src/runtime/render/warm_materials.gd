class_name WarmMaterials
extends RefCounted

const FOLDER: String = "res://src/runtime/world/shaders"
const CODE: String = "code:"

static func shader_paths() -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(FOLDER):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".gdshader"):
			found.append(FOLDER + "/" + name)
	return found

static func all() -> Array[Material]:
	var found: Array[Material] = made(shader_paths(), true)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.6, 0.6, 0.6)
	plain.roughness = 0.85
	found.append(plain)
	return found

static func of(ids: Array[String]) -> Array[Material]:
	var paths: Array[String] = []
	var code: bool = false
	for id: String in ids:
		if id.begins_with("res://"):
			paths.append(id)
		elif id.begins_with(CODE):
			code = true
	return made(paths, code)

static func made(paths: Array[String], code: bool) -> Array[Material]:
	var found: Array[Material] = []
	for path: String in paths:
		var shader := load(path) as Shader if ResourceLoader.exists(path) else null
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			continue
		var material := ShaderMaterial.new()
		material.shader = shader
		found.append(material)
	if not code:
		return found
	for shader: Shader in [TuftShader.tuft_shader(), InstanceSurround.wedge_shader(InstanceSurround.TileShader, "world_point"),
			InstanceSurround.wedge_shader(InstanceSurround.ReliefShader, "world.xz")]:
		if shader != null:
			var material := ShaderMaterial.new()
			material.shader = shader
			found.append(material)
	return found
