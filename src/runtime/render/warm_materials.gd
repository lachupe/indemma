class_name WarmMaterials
extends RefCounted
## The materials the shader warm-up draws (given by the explorer's StartupWatch). Start-up only: moved out of MapLighting so that
## the bake's Godot reach does not take in the instance surround's shaders (ARCH.22).

const FOLDER: String = "res://src/runtime/world/shaders"

static func shader_files() -> Array:
	var found: Array = []
	for file: String in DirAccess.get_files_at(FOLDER):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".gdshader"):
			found.append(FOLDER.path_join(name))
	return found

static func all() -> Array[Material]:
	var found: Array[Material] = []
	for path: String in shader_files():
		var shader := load(path) as Shader
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			continue
		var material := ShaderMaterial.new()
		material.shader = shader
		found.append(material)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.6, 0.6, 0.6)
	plain.roughness = 0.85
	found.append(plain)
	return found
