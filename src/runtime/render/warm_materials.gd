class_name WarmMaterials
extends RefCounted

const FADED: float = 0.5

static func compile_only(piece: GeometryInstance3D, shown: bool = false) -> bool:
	var faded: bool = piece.transparency == FADED
	if RenderPath.method() == "forward_plus":
		piece.transparency = 0.0 if shown else FADED
	return faded

static func unfade(pieces: Array[Node3D]) -> bool:
	var faded: bool = false
	for index: int in range(pieces.size()):
		if is_instance_valid(pieces[index]):
			faded = compile_only(pieces[index] as GeometryInstance3D, true) or faded
	pieces.clear()
	return faded

static func drawn(warm: ShaderWarmup) -> Array[Material]:
	if warm.known.is_empty():
		warm.read_kinds()
	var parts: Array = ShaderWarmup.pick(warm.drawn_kinds(), ShaderWarmup.read_needs(warm.shipped_path), FeatureGroups.live_chosen(),
		RenderingServer.get_rendering_device() != null)
	var found: Array[Material] = []
	for id: String in ShaderWarmup.materials_of(parts[0]):
		var material: Material = material_of(id)
		if material != null:
			found.append(material)
	return found

static func material_of(id: String) -> Material:
	if id.begins_with(ShaderWarmup.STD):
		var plain: BaseMaterial3D = ShaderWarmup.plain_from(id)
		if plain != null:
			MaterialLibrary.keep(plain)
		return plain
	return shaded(id) if id.begins_with("res://") else null

static func shaded(path: String) -> ShaderMaterial:
	var shader := load(path) as Shader if ResourceLoader.exists(path) else null
	if shader == null or shader.get_mode() != Shader.MODE_SPATIAL:
		return null
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

static func made(paths: Array[String]) -> Array[Material]:
	var found: Array[Material] = []
	for path: String in paths:
		var first: bool = not ResourceLoader.has_cached(path)
		if first:
			ShaderWarmup.report_shader("material_load", "%s load" % path, path)
		var material: ShaderMaterial = shaded(path)
		if material == null:
			if first:
				ShaderWarmup.report_shader("material_load", "%s skipped %s" % [path, "not spatial" if ResourceLoader.exists(path) else "missing"], path)
			continue
		found.append(material)
		if first:
			ShaderWarmup.report_shader("material_load", "%s loaded" % path, path)
	return found
