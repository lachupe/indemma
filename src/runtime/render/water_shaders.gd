class_name WaterShaders
extends RefCounted

const SURFACE_PLAIN: Shader = preload("res://src/runtime/world/shaders/water_surface.gdshader")
const SURFACE_SSR: Shader = preload("res://src/runtime/world/shaders/water_surface_ssr.gdshader")
const REACH_PLAIN: Shader = preload("res://src/runtime/world/shaders/water_reach.gdshader")
const REACH_SSR: Shader = preload("res://src/runtime/world/shaders/water_reach_ssr.gdshader")
const WAVES: Texture2D = preload("res://assets/noise/wave_tile.png")
const SURFACE_GROUP: StringName = &"water_surface_meshes"
const REACH_GROUP: StringName = &"water_reach_nodes"
const BODY_LOOK: Dictionary = {"daylight": 1.0, "body": 1.0}

static func ssr_active() -> bool:
	return GraphicsSettings.water_ssr_steps(GraphicsSettings.live_water(), RenderPath.method()) > 0

static func surface_shader() -> Shader:
	return SURFACE_SSR if ssr_active() else SURFACE_PLAIN

static func reach_shader() -> Shader:
	return REACH_SSR if ssr_active() else REACH_PLAIN

static func is_surface_shader(shader: Shader) -> bool:
	return shader == SURFACE_PLAIN or shader == SURFACE_SSR

static func level_sheet(faces: PackedVector3Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(faces.size())
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	arrays[Mesh.ARRAY_NORMAL] = normals
	var made := ArrayMesh.new()
	GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made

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

static func reach_of(node: Node) -> ShaderMaterial:
	return bind_reach(node, MaterialLibrary.fresh())

static func sync_tree(tree: SceneTree, ssr: bool) -> void:
	if tree == null:
		return
	var surface: Shader = SURFACE_SSR if ssr else SURFACE_PLAIN
	for node: Node in tree.get_nodes_in_group(SURFACE_GROUP):
		var mesh := node as MeshInstance3D
		var mat: ShaderMaterial = PieceSurfaces.own_override(mesh) as ShaderMaterial if mesh != null else null
		if mat != null and mat.shader != surface:
			mat.shader = surface
	var reach: Shader = REACH_SSR if ssr else REACH_PLAIN
	for node: Node in tree.get_nodes_in_group(REACH_GROUP):
		var mesh := node as MeshInstance3D
		var mat: ShaderMaterial = (PieceSurfaces.own_override(mesh) if mesh != null else node.get("material")) as ShaderMaterial
		if mat != null and mat.shader != reach:
			mat.shader = reach

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for pair: Array in [[SURFACE_PLAIN, SURFACE_SSR], [REACH_PLAIN, REACH_SSR]]:
		var on: Array[String] = [(pair[0] as Shader).resource_path, (pair[1] as Shader).resource_path]
		drawn.append({"material": MaterialLibrary.shaded(pair[0]), "on": on, "needs": {"feature": FeatureGroups.WATER_PLAIN}})
		drawn.append({"material": MaterialLibrary.shaded(pair[1]), "on": on, "needs": {"feature": FeatureGroups.WATER_SSR}})
	return drawn
