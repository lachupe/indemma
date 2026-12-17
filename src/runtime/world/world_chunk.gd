class_name WorldChunk
extends RefCounted

const SIZE: float = 64.0

class Look:
	extends RefCounted
	var material: Material = null
	var cast_shadow: int = RenderingServer.SHADOW_CASTING_SETTING_ON
	var range_begin: float = 0.0
	var range_end: float = 0.0
	var range_begin_margin: float = 0.0
	var range_end_margin: float = 0.0
	var range_fade: int = RenderingServer.VISIBILITY_RANGE_FADE_DISABLED
	var layers: int = 1
	var params: Dictionary[StringName, Variant] = {}

	func key() -> String:
		var names: Array[StringName] = params.keys()
		names.sort()
		var words: PackedStringArray = []
		for name: StringName in names:
			words.append("%s=%s" % [name, params[name]])
		return "%d|%d|%.3f|%.3f|%.3f|%.3f|%d|%d|%s" % [material.get_instance_id() if material != null else 0, cast_shadow,
			range_begin, range_end, range_begin_margin, range_end_margin, range_fade, layers, ",".join(words)]

class Merged:
	extends RefCounted
	var look: Look
	var surfaces: Array[Dictionary] = []
	var materials: Array[Material] = []
	var aabb := AABB()
	var mesh := RID()
	var instance := RID()

class Placed:
	extends RefCounted
	var look: Look
	var mesh: Mesh
	var count: int = 0
	var colors: bool = false
	var custom: bool = false
	var buffer := PackedFloat32Array()
	var aabb := AABB()
	var multimesh := RID()
	var instance := RID()

	func stride() -> int:
		return 12 + (4 if colors else 0) + (4 if custom else 0)

class Single:
	extends RefCounted
	var look: Look
	var mesh: Mesh
	var at := Transform3D.IDENTITY
	var surface_materials: Array[Material] = []
	var way: String = ""
	var shown: String = ""
	var instance := RID()

class Opening:
	extends RefCounted
	var room: String = ""
	var direction: String = ""
	var at := Transform3D.IDENTITY
	var width: float = 0.0
	var height: float = 0.0
	var door: bool = false
	var secret: bool = false

var key := Vector3i.ZERO
var origin := Vector3.ZERO
var merged: Array[Merged] = []
var placed: Array[Placed] = []
var singles: Array[Single] = []
var openings: Array[Opening] = []
var rooms: Dictionary[String, bool] = {}
var _uploaded: bool = false

static func key_of(position: Vector3, storey: int) -> Vector3i:
	return Vector3i(floori(position.x / SIZE), floori(position.z / SIZE), storey)

static func origin_of(chunk_key: Vector3i) -> Vector3:
	return Vector3(chunk_key.x * SIZE, 0.0, chunk_key.y * SIZE)

func _init(chunk_key: Vector3i = Vector3i.ZERO) -> void:
	key = chunk_key
	origin = origin_of(chunk_key)

func uploaded() -> bool:
	return _uploaded

func centre() -> Vector3:
	return origin + Vector3(SIZE * 0.5, 0.0, SIZE * 0.5)

func upload(scenario: RID) -> void:
	if _uploaded:
		return
	var at := Transform3D(Basis.IDENTITY, origin)
	for part: Merged in merged:
		part.mesh = RenderingServer.mesh_create()
		for index: int in range(part.surfaces.size()):
			RenderingServer.mesh_add_surface(part.mesh, part.surfaces[index])
			var material: Material = part.materials[index]
			if material != null:
				RenderingServer.mesh_surface_set_material(part.mesh, index, material.get_rid())
		part.instance = RenderingServer.instance_create2(part.mesh, scenario)
		_dress(part.instance, part.look, at)
	for part: Placed in placed:
		part.multimesh = RenderingServer.multimesh_create()
		RenderingServer.multimesh_allocate_data(part.multimesh, part.count, RenderingServer.MULTIMESH_TRANSFORM_3D, part.colors, part.custom)
		RenderingServer.multimesh_set_mesh(part.multimesh, part.mesh.get_rid())
		RenderingServer.multimesh_set_custom_aabb(part.multimesh, part.aabb)
		RenderingServer.multimesh_set_buffer(part.multimesh, part.buffer)
		part.instance = RenderingServer.instance_create2(part.multimesh, scenario)
		_dress(part.instance, part.look, at)
	for single: Single in singles:
		single.instance = RenderingServer.instance_create2(single.mesh.get_rid(), scenario)
		_dress(single.instance, single.look, at * single.at)
		for index: int in range(single.surface_materials.size()):
			if single.surface_materials[index] != null:
				RenderingServer.instance_set_surface_override_material(single.instance, index, single.surface_materials[index].get_rid())
	_uploaded = true

func release() -> void:
	if not _uploaded:
		return
	for part: Merged in merged:
		RenderingServer.free_rid(part.instance)
		RenderingServer.free_rid(part.mesh)
		part.instance = RID()
		part.mesh = RID()
	for part: Placed in placed:
		RenderingServer.free_rid(part.instance)
		RenderingServer.free_rid(part.multimesh)
		part.instance = RID()
		part.multimesh = RID()
	for single: Single in singles:
		RenderingServer.free_rid(single.instance)
		single.instance = RID()
	_uploaded = false

func set_shown(shown: bool) -> void:
	for part: Merged in merged:
		if part.instance.is_valid():
			RenderingServer.instance_set_visible(part.instance, shown)
	for part: Placed in placed:
		if part.instance.is_valid():
			RenderingServer.instance_set_visible(part.instance, shown)
	for single: Single in singles:
		if single.instance.is_valid():
			RenderingServer.instance_set_visible(single.instance, shown)

func ram_bytes() -> int:
	var total: int = 0
	for part: Merged in merged:
		for surface: Dictionary in part.surfaces:
			for field: String in ["vertex_data", "attribute_data", "index_data"]:
				var data: Variant = surface.get(field, null)
				if data is PackedByteArray:
					total += (data as PackedByteArray).size()
	for part: Placed in placed:
		total += part.buffer.size() * 4
	return total

func draw_items() -> int:
	var total: int = placed.size() + singles.size()
	for part: Merged in merged:
		total += part.surfaces.size()
	return total

func instances() -> int:
	var total: int = 0
	for part: Placed in placed:
		total += part.count
	return total

func _dress(instance: RID, look: Look, at: Transform3D) -> void:
	RenderingServer.instance_set_transform(instance, at)
	RenderingServer.instance_set_layer_mask(instance, look.layers)
	RenderingServer.instance_geometry_set_cast_shadows_setting(instance, look.cast_shadow as RenderingServer.ShadowCastingSetting)
	if look.range_begin > 0.0 or look.range_end > 0.0:
		RenderingServer.instance_geometry_set_visibility_range(instance, look.range_begin, look.range_end, look.range_begin_margin,
			look.range_end_margin, look.range_fade as RenderingServer.VisibilityRangeFadeMode)
	if look.material != null:
		RenderingServer.instance_geometry_set_material_override(instance, look.material.get_rid())
	for name: StringName in look.params:
		RenderingServer.instance_geometry_set_shader_parameter(instance, name, look.params[name])
