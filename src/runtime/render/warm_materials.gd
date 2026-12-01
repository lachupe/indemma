class_name WarmMaterials
extends RefCounted
## The materials the shader warm-up draws (given by the explorer's StartupWatch). Start-up only: moved out of MapLighting so that
## the bake's Godot reach does not take in the instance surround's shaders (ARCH.22).

## One material of each shader of the project's that draws in 3D, and a plain StandardMaterial3D as ObjectView and the
## lids make them: what the warm-up draws.
static func all() -> Array[Material]:
	var found: Array[Material] = []
	const FOLDER: String = "res://src/runtime/world/shaders"
	for file: String in DirAccess.get_files_at(FOLDER):
		var name: String = file.trim_suffix(".remap")
		if not name.ends_with(".gdshader"):
			continue
		var shader := load(FOLDER + "/" + name) as Shader
		if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
			continue
		var material := ShaderMaterial.new()
		material.shader = shader
		found.append(material)
	# And the instance surround's, which it makes as it runs from the palette's and the distant map's: the tufts', and
	# the views' through a room's opening. Made here once, they are the same shaders the surround takes up later.
	for made: Shader in [TuftShader.tuft_shader(), InstanceSurround.wedge_shader(InstanceSurround.TileShader, "world_point"),
			InstanceSurround.wedge_shader(InstanceSurround.ReliefShader, "world.xz")]:
		if made != null:
			var material := ShaderMaterial.new()
			material.shader = made
			found.append(material)
	var plain := StandardMaterial3D.new()
	plain.albedo_color = Color(0.6, 0.6, 0.6)
	plain.roughness = 0.85
	found.append(plain)
	return found
