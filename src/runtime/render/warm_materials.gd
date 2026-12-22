class_name WarmMaterials
extends RefCounted

const FADED: float = 0.5

static func compile_only(piece: GeometryInstance3D) -> void:
	if RenderPath.method() == "forward_plus":
		piece.transparency = FADED

static func drawn(warm: ShaderWarmup) -> Array[Material]:
	if warm.known.is_empty():
		warm.read_kinds()
	var parts: Array = ShaderWarmup.pick(warm.drawn_kinds(), ShaderWarmup.read_needs(warm.shipped_path), FeatureGroups.live_chosen(),
		RenderingServer.get_rendering_device() != null)
	var found: Array[Material] = []
	for id: String in ShaderWarmup.materials_of(parts[0]):
		if id.begins_with(ShaderWarmup.STD):
			var plain: BaseMaterial3D = ShaderWarmup.plain_from(id)
			if plain != null:
				MaterialLibrary.keep(plain)
				found.append(plain)
		elif id.begins_with("res://"):
			found.append_array(made([id]))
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
		var first: bool = not ResourceLoader.has_cached(path)
		if first:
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
