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
const HELD_AT: StringName = &"held_at"
const TWIN: StringName = &"held_twin"
const IS_TWIN: StringName = &"held_twin_self"

static var _cut: Array[WeakRef] = []
static var _focus: Vector3 = Vector3.ZERO
static var _radius: float = 0.0

static func cut_to(focus: Vector3, radius: float) -> void:
	_focus = focus
	_radius = radius
	for index: int in range(_cut.size() - 1, -1, -1):
		var material := _cut[index].get_ref() as ShaderMaterial
		if material == null:
			_cut.remove_at(index)
		else:
			_clear(material)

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
	var extent: AABB = holder.get_meta("extent")
	if not holder.has_meta("hung") and extent.position.y * holder.scale.y < MapProps.MOUNTED_OFF:
		return
	var top: Vector3 = extent.get_center()
	top.y = extent.end.y
	_hold_under(holder, holder, holder.basis * top)

static func overlay(shape: GeometryInstance3D, over: ShaderMaterial) -> ShaderMaterial:
	return _twin(over) if shape.has_meta(HELD_AT) else over

static func warm_drawn() -> Array[Dictionary]:
	var fire: FireView = FireView.make("brazier", 1.0, 1.0)
	_hold_under(fire, fire, Vector3.ZERO)
	var plain := StandardMaterial3D.new()
	var both := StandardMaterial3D.new()
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	var on: Array[String] = [ShaderWarmup.ON_KITS, ShaderWarmup.ON_WALKED]
	return [{"piece": fire}, {"material": _twin(Palette.shade(null, Color.WHITE, 1.0)), "on": [Palette.SHADER.resource_path]},
		{"material": _twin(plain), "on": on}, {"material": _twin(both), "on": on},
		{"material": _twin(IceCoat.material(IceCoat.FLOOR_AMOUNT)), "on": on}]

static func _hold_under(node: Node, holder: Node3D, point: Vector3) -> void:
	for child: Node in node.get_children():
		var shape := child as GeometryInstance3D
		if shape != null:
			_hold(shape, point - holder.basis * NatureMeshes.relative_transform(shape, holder).origin)
		_hold_under(child, holder, point)

static func _hold(shape: GeometryInstance3D, offset: Vector3) -> void:
	var piece := shape as MeshInstance3D
	if shape.material_override != null:
		shape.material_override = _held_or_kept(shape.material_override)
	elif piece != null and piece.mesh != null:
		for surface: int in range(piece.mesh.get_surface_count()):
			var own: Material = piece.get_active_material(surface)
			if own != null:
				piece.set_surface_override_material(surface, _held_or_kept(own))
	if shape.material_overlay != null:
		shape.material_overlay = _held_or_kept(shape.material_overlay)
	shape.set_instance_shader_parameter(HELD_AT, Vector4(offset.x, offset.y, offset.z, 1.0))
	shape.set_meta(HELD_AT, true)

static func _held_or_kept(material: Material) -> Material:
	var twin: ShaderMaterial = _twin(material)
	return twin if twin != null else material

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
	if made == null:
		return null
	if made != material:
		material.set_meta(TWIN, [material.get_instance_id(), made])
	made.set_meta(IS_TWIN, made.get_instance_id())
	_cut.append(weakref(made))
	_clear(made)
	return made

static func _clear(material: ShaderMaterial) -> void:
	material.set_shader_parameter("cut_focus", _focus)
	material.set_shader_parameter("cut_radius", _radius)

static func _copy(source: ShaderMaterial, shader: Shader) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	for uniform: Dictionary in shader.get_shader_uniform_list():
		var name: String = uniform["name"]
		var value: Variant = source.get_shader_parameter(name)
		if value != null:
			made.set_shader_parameter(name, value)
	return made

static func _from_standard(source: StandardMaterial3D) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	var added: bool = source.blend_mode == BaseMaterial3D.BLEND_MODE_ADD
	if source.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and added:
		made.shader = GLOW
	elif source.billboard_mode == BaseMaterial3D.BILLBOARD_PARTICLES:
		made.shader = SPARKS if added else SMOKE
	elif source.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and source.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and source.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and source.cull_mode != BaseMaterial3D.CULL_FRONT:
		made.shader = TWO_SIDED if source.cull_mode == BaseMaterial3D.CULL_DISABLED else PLAIN
		made.set_shader_parameter("repeats", source.texture_repeat)
		made.set_shader_parameter("uv_scale", source.uv1_scale)
		made.set_shader_parameter("uv_offset", source.uv1_offset)
		made.set_shader_parameter("vertex_colour", source.vertex_color_use_as_albedo)
		made.set_shader_parameter("roughness", source.roughness)
		made.set_shader_parameter("metallic", source.metallic)
		if source.emission_enabled:
			made.set_shader_parameter("emission", source.emission)
			made.set_shader_parameter("emission_energy", source.emission_energy_multiplier)
	else:
		return null
	made.set_shader_parameter("albedo", source.albedo_color)
	if source.albedo_texture != null:
		made.set_shader_parameter("texture_albedo", source.albedo_texture)
	return made
