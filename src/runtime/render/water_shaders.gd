class_name WaterShaders
extends RefCounted

const SURFACE_PLAIN: Shader = preload("res://src/runtime/world/shaders/water_surface.gdshader")
const SURFACE_SSR: Shader = preload("res://src/runtime/world/shaders/water_surface_ssr.gdshader")
const REACH_PLAIN: Shader = preload("res://src/runtime/world/shaders/water_reach.gdshader")
const REACH_SSR: Shader = preload("res://src/runtime/world/shaders/water_reach_ssr.gdshader")
const WAVES: Texture2D = preload("res://assets/noise/wave_tile.png")
const ROOM_LOOK_TYPES: Array[int] = [4, 5, 6]
const SHALLOWS: int = 5
const RAPIDS: int = 6
const BED_STREAM: int = 10
const BED_CLEAR: int = 8
const PEAT_FOAM: float = 0.25
const SHALLOW_SHARES: Dictionary = {BED_CLEAR: 0.35, BED_STREAM: 0.18}
const SURFACE_GROUP: StringName = &"water_surface_meshes"
const REACH_GROUP: StringName = &"water_reach_nodes"

static func ssr_active() -> bool:
	return GraphicsSettings.water_ssr_steps(GraphicsSettings.live_water(), RenderPath.method()) > 0

static func surface_shader() -> Shader:
	return SURFACE_SSR if ssr_active() else SURFACE_PLAIN

static func reach_shader() -> Shader:
	return REACH_SSR if ssr_active() else REACH_PLAIN

static func is_surface_shader(shader: Shader) -> bool:
	return shader == SURFACE_PLAIN or shader == SURFACE_SSR

static func sheet_inputs(params: Dictionary, terrain_type: int, floor_kind: int) -> Dictionary:
	var inputs: Dictionary = {}
	for key: StringName in [&"map_origin", &"room_scale", &"flow_north", &"flow_south", &"open_sea", &"sea_color", &"caustics"]:
		if params.has(key):
			inputs[key] = params[key]
	if terrain_type not in ROOM_LOOK_TYPES:
		return inputs
	var pace: float = (params.get(&"flow_direction", Vector2.ZERO) as Vector2).length()
	var still: float = 1.0 - smoothstep(0.12, 0.6, pace)
	var calm: float = 1.0 - smoothstep(0.25, 0.9, pace)
	var swift: float = smoothstep(1.05, 1.8, pace)
	var rapids: float = 1.0 if terrain_type == RAPIDS else 0.0
	var peat: float = clampf(float(params.get(&"marsh", 0.0)), 0.0, 1.0)
	var strength: float = lerpf(0.07, 0.04, still) * lerpf(1.0, 0.7, calm) + swift * 0.03 + rapids * 0.12
	var own_bed: bool = floor_kind == BED_CLEAR or floor_kind == BED_STREAM
	inputs[&"room_look"] = true
	var ground: Color = params.get(&"ground_color", Color(0.19, 0.27, 0.28)) as Color
	inputs[&"tint"] = Vector3(ground.r, ground.g, ground.b)
	inputs[&"wave_gain"] = Vector2(strength, strength * 0.35)
	inputs[&"rapids"] = rapids
	inputs[&"peat"] = peat
	inputs[&"shallow_share"] = SHALLOW_SHARES.get(floor_kind, 0.55)
	inputs[&"depth_reach"] = 8.0 if own_bed else lerpf(3.4, 5.5, peat)
	inputs[&"foam_gain"] = PEAT_FOAM * (1.0 - peat) if terrain_type == SHALLOWS else 1.0
	return inputs

static func fit_sheet(material: ShaderMaterial, sheet: MeshInstance3D) -> void:
	var picture: FloorPicture = material.get_meta(FloorPicture.KEPT, null) as FloorPicture
	var seen: Dictionary = FloorSlots.picture_inputs(picture)
	for name: StringName in [&"floor_where", &"where_uv", &"has_where"]:
		if seen.has(name):
			material.set_shader_parameter(name, seen[name])
	sheet.visible = true

static func apply_inputs(material: ShaderMaterial, inputs: Dictionary) -> void:
	for name: Variant in inputs:
		material.set_shader_parameter(StringName(name), inputs[name])

static func bind_surface(node: MeshInstance3D, material: ShaderMaterial) -> ShaderMaterial:
	material.shader = surface_shader()
	material.set_shader_parameter(&"wave_tile", WAVES)
	node.material_override = material
	node.add_to_group(SURFACE_GROUP)
	return material

static func bind_reach(node: Node, material: ShaderMaterial) -> ShaderMaterial:
	material.shader = reach_shader()
	material.set_shader_parameter(&"wave_tile", WAVES)
	node.add_to_group(REACH_GROUP)
	return material

static func sync_tree(tree: SceneTree, ssr: bool) -> void:
	if tree == null:
		return
	var surface: Shader = SURFACE_SSR if ssr else SURFACE_PLAIN
	for node: Node in tree.get_nodes_in_group(SURFACE_GROUP):
		var mesh := node as MeshInstance3D
		var mat: ShaderMaterial = mesh.material_override as ShaderMaterial if mesh != null else null
		if mat != null and mat.shader != surface:
			mat.shader = surface
	var reach: Shader = REACH_SSR if ssr else REACH_PLAIN
	for node: Node in tree.get_nodes_in_group(REACH_GROUP):
		var mat: ShaderMaterial = node.get("material") as ShaderMaterial
		if mat != null and mat.shader != reach:
			mat.shader = reach

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for pair: Array in [[SURFACE_PLAIN, SURFACE_SSR], [REACH_PLAIN, REACH_SSR]]:
		var on: Array[String] = [(pair[0] as Shader).resource_path, (pair[1] as Shader).resource_path]
		drawn.append({"material": MaterialLibrary.shaded(pair[0]), "on": on, "needs": {"feature": FeatureGroups.WATER_PLAIN}})
		drawn.append({"material": MaterialLibrary.shaded(pair[1]), "on": on, "needs": {"feature": FeatureGroups.WATER_SSR}})
	return drawn
