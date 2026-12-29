class_name RockHeld
extends RefCounted

const PLAIN: Shader = preload("res://src/runtime/world/shaders/plain_held.gdshader")
const TWO_SIDED: Shader = preload("res://src/runtime/world/shaders/plain_held_two_sided.gdshader")
const GLOW: Shader = preload("res://src/runtime/world/shaders/glow_held.gdshader")
const SPARKS: Shader = preload("res://src/runtime/world/shaders/sparks_held.gdshader")
const SMOKE: Shader = preload("res://src/runtime/world/shaders/smoke_held.gdshader")
const FIRE: Shader = preload("res://src/runtime/world/shaders/fire_held.gdshader")
const ICE: Shader = preload("res://src/runtime/world/shaders/ice_coat_held.gdshader")
const LAMP: Shader = preload("res://src/runtime/world/shaders/lamp_glow.gdshader")
const STAND_IN: Shader = preload("res://src/runtime/world/shaders/stand_in_held.gdshader")
const HELD_AT: StringName = &"held_at"
const HELD_LOOSE: StringName = &"held_loose"
const TWIN: StringName = &"held_twin"
const IS_TWIN: StringName = &"held_twin_self"
const LOOSE_STEP: float = 0.05
const MODEL_STEP: float = 0.001

static func hold_room(room: MapRoomView) -> void:
	_hold_holders(room, room)

static func _hold_holders(node: Node, room: MapRoomView) -> void:
	for child: Node in node.get_children():
		var holder := child as Node3D
		if holder != null and holder.has_meta("extent"):
			hold(holder, room)
		else:
			_hold_holders(child, room)

static func hold(holder: Node3D, room: MapRoomView) -> void:
	if room == null or room.miniature or not room.has_meta(CaveRoomField.SHELL) or not holder.has_meta("extent"):
		return
	var extent: AABB = MapProps.extent_kept(holder)
	if not holder.has_meta("hung") and extent.position.y * holder.scale.y < MapProps.MOUNTED_OFF:
		return
	var top: Vector3 = extent.get_center()
	top.y = extent.end.y
	_hold_under(holder, holder, top)

static func overlay(shape: GeometryInstance3D, over: ShaderMaterial) -> ShaderMaterial:
	if not shape.has_meta(HELD_AT):
		return over
	var values: Dictionary[StringName, Variant] = {HELD_AT: shape.get_meta(HELD_AT)}
	if _loose(shape):
		values[HELD_LOOSE] = true
	return Palette.with_values(_twin(over), values)

static func warm_drawn() -> Array[Dictionary]:
	var fire: FireView = FireView.make("brazier", 1.0, 1.0)
	_hold_under(fire, fire, Vector3.ZERO)
	var plain: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE)
	var both: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.CULL_OFF)
	var on: Array[String] = [ShaderWarmup.ON_KITS, ShaderWarmup.ON_WALKED]
	return [{"piece": fire}, {"material": _twin(Palette.shade(null, Color.WHITE, 1.0)), "on": [Palette.SHADER.resource_path]},
		{"material": _twin(plain), "on": on}, {"material": _twin(both), "on": on},
		{"material": _twin(IceCoat.material(IceCoat.FLOOR_AMOUNT)), "on": on},
		{"material": _twin(StandInMesh.material()), "on": on}]

static func _hold_under(node: Node, holder: Node3D, top: Vector3) -> void:
	for child: Node in node.get_children():
		var shape := child as GeometryInstance3D
		if shape != null:
			var cap: float = SightCone.Cave.RADIUS if MapProps.on_ceiling(holder) else SightCone.Cave.RADIUS_MOST
			var point: Vector3 = _point_of(shape, holder, top)
			_hold(shape, Vector4(point.x, point.y, point.z, cap))
		_hold_under(child, holder, top)

static func _point_of(shape: GeometryInstance3D, holder: Node3D, top: Vector3) -> Vector3:
	var from: Transform3D = NatureMeshes.relative_transform(shape, holder)
	if _loose(shape):
		return (holder.basis * (top - from.origin)).snappedf(LOOSE_STEP)
	if is_zero_approx(from.basis.determinant()):
		return Vector3.ZERO
	return (from.affine_inverse() * top).snappedf(MODEL_STEP)

static func _loose(shape: GeometryInstance3D) -> bool:
	return shape is CPUParticles3D or shape is GPUParticles3D or shape is MultiMeshInstance3D

static func _hold(shape: GeometryInstance3D, at: Vector4) -> void:
	var piece := shape as MeshInstance3D
	if shape.material_override != null:
		shape.material_override = _held_or_kept(shape.material_override, at)
	elif piece != null and piece.mesh != null:
		for surface: int in range(piece.mesh.get_surface_count()):
			var own: Material = piece.get_active_material(surface)
			if own != null:
				piece.set_surface_override_material(surface, _held_or_kept(own, at))
	shape.set_meta(HELD_AT, at)

static func _held_or_kept(material: Material, at: Vector4) -> Material:
	var twin: ShaderMaterial = _twin(material)
	if twin != null:
		return _at(twin, at)
	var own := material as ShaderMaterial
	if own != null and Palette.uniforms_of(Palette.root_of(own).shader).has(HELD_AT):
		return _at(own, at)
	return material

static func _at(material: ShaderMaterial, at: Vector4) -> ShaderMaterial:
	return Palette.with_values(material, {HELD_AT: at})

static func _twin(material: Material) -> ShaderMaterial:
	if material.get_meta(IS_TWIN, 0) == material.get_instance_id():
		return material as ShaderMaterial
	var kept: Array = material.get_meta(TWIN, [])
	if not kept.is_empty() and kept[0] == material.get_instance_id():
		return kept[1]
	var made: ShaderMaterial = null
	var standard := material as StandardMaterial3D
	var own := material as ShaderMaterial
	if standard != null:
		made = _from_standard(standard)
	elif own != null and own.shader == LAMP:
		made = own
	elif own != null and own.shader in [Palette.SHADER, Palette.SCAN_SHADER]:
		made = _copy(own, Palette.HELD_SHADER)
	elif own != null and own.shader == FireView.FLAME_SHADER:
		made = _copy(own, FIRE)
	elif own != null and own.shader == IceCoat.SHADER:
		made = _copy(own, ICE)
	elif own != null and own.shader == StandInMesh.SHADER:
		made = _copy(own, STAND_IN)
	if made == null:
		return null
	if made != material:
		material.set_meta(TWIN, [material.get_instance_id(), made])
	made.set_meta(IS_TWIN, made.get_instance_id())
	return made

static func _copy(source: ShaderMaterial, shader: Shader) -> ShaderMaterial:
	var values: Dictionary = {}
	for uniform: Dictionary in shader.get_shader_uniform_list():
		var name: String = uniform["name"]
		var value: Variant = source.get_shader_parameter(name)
		if value != null:
			values[name] = value
	return MaterialLibrary.of_shader(shader, values) as ShaderMaterial

## Null stays uncut: see-through, unshaded, cull-front and unrotating billboard surfaces. No hung prop has one (jewel_case and the hearth coals do, both standing).
static func _from_standard(source: StandardMaterial3D) -> ShaderMaterial:
	var shader: Shader = null
	var values: Dictionary = {"albedo": source.albedo_color}
	var added: bool = source.blend_mode == BaseMaterial3D.BLEND_MODE_ADD
	if source.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and added:
		shader = GLOW
	elif source.billboard_mode == BaseMaterial3D.BILLBOARD_PARTICLES:
		shader = SPARKS if added else SMOKE
	elif source.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and source.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and source.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and source.cull_mode != BaseMaterial3D.CULL_FRONT:
		shader = TWO_SIDED if source.cull_mode == BaseMaterial3D.CULL_DISABLED else PLAIN
		values["repeats"] = source.texture_repeat
		values["uv_scale"] = source.uv1_scale
		values["uv_offset"] = source.uv1_offset
		values["vertex_colour"] = source.vertex_color_use_as_albedo
		values["roughness"] = source.roughness
		values["metallic"] = source.metallic
		if source.emission_enabled:
			values["emission"] = source.emission
			values["emission_energy"] = source.emission_energy_multiplier
	else:
		return null
	if source.albedo_texture != null:
		values["texture_albedo"] = source.albedo_texture
	return MaterialLibrary.of_shader(shader, values) as ShaderMaterial
