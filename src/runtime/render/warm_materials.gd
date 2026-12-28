class_name WarmMaterials
extends RefCounted

const FADED: float = 0.5
const WORLD_SHADERS := "res://src/runtime/world/shaders/"
const NORMAL_ONLY: Array[String] = ["hover_rim", "ice_coat", "ice_coat_held", "body_shell", "spirit"]
const SAME_STATIC_INPUTS: Array[String] = ["palette", "palette_both", "palette_canopy", "palette_cut", "palette_cutout",
	"palette_fade", "palette_held", "palette_leaf_cards", "palette_scan", "palette_scan_cut", "palette_shell",
	"plain_held", "plain_held_two_sided", "way_piece"]
const MOVED_NORMALS: Array[int] = [3079, 3095, 3127, 134220807]
const POSITION_ONLY: Array[int] = [1, 9, 17, 25, 57]
const NORMALS: Array[int] = [7, 15, 23, 31, 39, 63, 463, 3079]
const COMPRESSED_NORMALS: Array[int] = [7, 15, 23, 31, 63]
const STATIC_BASE: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT
const STATIC_LAYOUTS: Array[int] = [STATIC_BASE, STATIC_BASE | Mesh.ARRAY_FORMAT_TEX_UV2,
	STATIC_BASE | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS]

static func replay_layout(kind: Dictionary) -> int:
	var path: String = kind["m"]
	if int(kind["p"]) != Mesh.PRIMITIVE_TRIANGLES:
		return 0
	var format: int = kind["f"]
	var moved: bool = kind["i"]
	var plain_uv := (format == 23 and not moved) or (format == 3095 and moved)
	if path.begins_with("std:StandardMaterial3D|"):
		if path.get_slice_count("|") != MaterialLibrary.SHADER_PROPERTIES.size() + 1:
			return 0
		if plain_uv:
			return 2
		if (not moved and format in [7, 3079]) or (moved and format in [3079, 134220807]):
			return 1
		if not moved and format == 15:
			var colour := MaterialLibrary.SHADER_PROPERTIES.find("vertex_color_use_as_albedo") + 1
			if colour > 0 and path.get_slice("|", colour) == "false":
				return 1
		return 0
	if not path.begins_with(WORLD_SHADERS) or not path.ends_with(".gdshader"):
		return 0
	var shader := path.trim_prefix(WORLD_SHADERS).trim_suffix(".gdshader")
	if shader in ["plain_held", "plain_held_two_sided"] and plain_uv:
		return 2
	if shader == "terrain_floor" and not moved and format in [7, 23]:
		return 1
	if shader == "water_surface" and not moved and format in [7, 23, 39]:
		return 1
	if shader == "stand_in_held":
		if moved:
			return 1 if format in [3095, 3127] else 0
		if format in STATIC_LAYOUTS or format == 23:
			return 1
		if format in [1, 17]:
			return 2
		if (format ^ Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES) in [7, 23]:
			return 3
	if shader in NORMAL_ONLY:
		if moved:
			return 2 if format in MOVED_NORMALS else 0
		if format in POSITION_ONLY:
			return 1
		if format in NORMALS:
			return 2
		if (format ^ Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES) in COMPRESSED_NORMALS:
			return 3
	elif shader in SAME_STATIC_INPUTS and not moved and format in STATIC_LAYOUTS:
		return 1
	return 0

static func shares_layouts(renderer: String, driver: String) -> bool:
	return driver == "vulkan" and renderer in ["mobile", "forward_plus"]

static func replay(kinds: Array[Dictionary], renderer: String, driver: String) -> Array[Dictionary]:
	if not shares_layouts(renderer, driver):
		return kinds
	var seen: Dictionary[String, bool] = {}
	var selected: Array[Dictionary] = []
	for kind: Dictionary in kinds:
		var layout := replay_layout(kind)
		if layout != 0:
			var key := "%s#%d" % [kind["m"], layout]
			if seen.has(key):
				continue
			seen[key] = true
		selected.append(kind)
	return selected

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
