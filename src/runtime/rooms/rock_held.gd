class_name RockHeld
extends RefCounted
const LapSpy_rock_held = preload("res://tools/lap_spy.gd")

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
	LapSpy_rock_held.lap("rock_held:21")
	_hold_holders(room, room)

static func _hold_holders(node: Node, room: MapRoomView) -> void:
	LapSpy_rock_held.lap("rock_held:24")
	for child: Node in node.get_children():
		LapSpy_rock_held.lap("rock_held:25")
		var holder := child as Node3D
		LapSpy_rock_held.lap("rock_held:26")
		if holder != null and holder.has_meta("extent"):
			LapSpy_rock_held.lap("rock_held:27")
			hold(holder, room)
		else:
			LapSpy_rock_held.lap("rock_held:29")
			_hold_holders(child, room)

static func hold(holder: Node3D, room: MapRoomView) -> void:
	LapSpy_rock_held.lap("rock_held:32")
	if room == null or room.miniature or not room.has_meta(CaveRoomField.SHELL) or not holder.has_meta("extent"):
		LapSpy_rock_held.lap("rock_held:33")
		return
	LapSpy_rock_held.lap("rock_held:34")
	var extent: AABB = MapProps.extent_kept(holder)
	LapSpy_rock_held.lap("rock_held:35")
	if not holder.has_meta("hung") and extent.position.y * holder.scale.y < MapProps.MOUNTED_OFF:
		LapSpy_rock_held.lap("rock_held:36")
		return
	LapSpy_rock_held.lap("rock_held:37")
	var top: Vector3 = extent.get_center()
	LapSpy_rock_held.lap("rock_held:38")
	top.y = extent.end.y
	LapSpy_rock_held.lap("rock_held:39")
	_hold_under(holder, holder, top)

static func overlay(shape: GeometryInstance3D, over: ShaderMaterial) -> ShaderMaterial:
	LapSpy_rock_held.lap("rock_held:42")
	if not shape.has_meta(HELD_AT):
		LapSpy_rock_held.lap("rock_held:43")
		return over
	LapSpy_rock_held.lap("rock_held:44")
	var values: Dictionary[StringName, Variant] = {HELD_AT: shape.get_meta(HELD_AT)}
	LapSpy_rock_held.lap("rock_held:45")
	if _loose(shape):
		LapSpy_rock_held.lap("rock_held:46")
		values[HELD_LOOSE] = true
	LapSpy_rock_held.lap("rock_held:47")
	return Palette.with_values(_twin(over), values)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_rock_held.lap("rock_held:50")
	var fire: FireView = FireView.make("brazier", 1.0, 1.0)
	LapSpy_rock_held.lap("rock_held:51")
	_hold_under(fire, fire, Vector3.ZERO)
	LapSpy_rock_held.lap("rock_held:52")
	var plain: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE)
	LapSpy_rock_held.lap("rock_held:53")
	var both: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.CULL_OFF)
	LapSpy_rock_held.lap("rock_held:54")
	var on: Array[String] = [ShaderWarmup.ON_KITS, ShaderWarmup.ON_WALKED]
	LapSpy_rock_held.lap("rock_held:55")
	return [{"piece": fire}, {"material": _twin(Palette.shade(null, Color.WHITE, 1.0)), "on": [Palette.SHADER.resource_path]},
		{"material": _twin(plain), "on": on}, {"material": _twin(both), "on": on},
		{"material": _twin(IceCoat.material(IceCoat.FLOOR_AMOUNT)), "on": on},
		{"material": _twin(StandInMesh.material()), "on": on}]

static func _hold_under(node: Node, holder: Node3D, top: Vector3) -> void:
	LapSpy_rock_held.lap("rock_held:61")
	for child: Node in node.get_children():
		LapSpy_rock_held.lap("rock_held:62")
		var shape := child as GeometryInstance3D
		LapSpy_rock_held.lap("rock_held:63")
		if shape != null:
			LapSpy_rock_held.lap("rock_held:64")
			var cap: float = SightCone.Cave.RADIUS if MapProps.on_ceiling(holder) else SightCone.Cave.RADIUS_MOST
			LapSpy_rock_held.lap("rock_held:65")
			var point: Vector3 = _point_of(shape, holder, top)
			LapSpy_rock_held.lap("rock_held:66")
			_hold(shape, Vector4(point.x, point.y, point.z, cap))
		LapSpy_rock_held.lap("rock_held:67")
		_hold_under(child, holder, top)

static func _point_of(shape: GeometryInstance3D, holder: Node3D, top: Vector3) -> Vector3:
	LapSpy_rock_held.lap("rock_held:70")
	var from: Transform3D = NatureMeshes.relative_transform(shape, holder)
	LapSpy_rock_held.lap("rock_held:71")
	if _loose(shape):
		LapSpy_rock_held.lap("rock_held:72")
		return (holder.basis * (top - from.origin)).snappedf(LOOSE_STEP)
	LapSpy_rock_held.lap("rock_held:73")
	if is_zero_approx(from.basis.determinant()):
		LapSpy_rock_held.lap("rock_held:74")
		return Vector3.ZERO
	LapSpy_rock_held.lap("rock_held:75")
	return (from.affine_inverse() * top).snappedf(MODEL_STEP)

static func _loose(shape: GeometryInstance3D) -> bool:
	LapSpy_rock_held.lap("rock_held:78")
	return shape is CPUParticles3D or shape is GPUParticles3D or shape is MultiMeshInstance3D

static func _hold(shape: GeometryInstance3D, at: Vector4) -> void:
	LapSpy_rock_held.lap("rock_held:81")
	PieceSurfaces.restyle(shape, _held_or_kept.bind(at))
	LapSpy_rock_held.lap("rock_held:82")
	shape.set_meta(HELD_AT, at)

static func _held_or_kept(material: Material, at: Vector4) -> Material:
	LapSpy_rock_held.lap("rock_held:85")
	var twin: ShaderMaterial = _twin(material)
	LapSpy_rock_held.lap("rock_held:86")
	if twin != null:
		LapSpy_rock_held.lap("rock_held:87")
		return _at(twin, at)
	LapSpy_rock_held.lap("rock_held:88")
	var own := material as ShaderMaterial
	LapSpy_rock_held.lap("rock_held:89")
	if own != null and Palette.uniforms_of(Palette.root_of(own).shader).has(HELD_AT):
		LapSpy_rock_held.lap("rock_held:90")
		return _at(own, at)
	LapSpy_rock_held.lap("rock_held:91")
	return material

static func _at(material: ShaderMaterial, at: Vector4) -> ShaderMaterial:
	LapSpy_rock_held.lap("rock_held:94")
	return Palette.with_values(material, {HELD_AT: at})

static func _twin(material: Material) -> ShaderMaterial:
	LapSpy_rock_held.lap("rock_held:97")
	if material.get_meta(IS_TWIN, 0) == material.get_instance_id():
		LapSpy_rock_held.lap("rock_held:98")
		return material as ShaderMaterial
	LapSpy_rock_held.lap("rock_held:99")
	var kept: Array = material.get_meta(TWIN, [])
	LapSpy_rock_held.lap("rock_held:100")
	if not kept.is_empty() and kept[0] == material.get_instance_id():
		LapSpy_rock_held.lap("rock_held:101")
		return kept[1]
	LapSpy_rock_held.lap("rock_held:102")
	var made: ShaderMaterial = null
	LapSpy_rock_held.lap("rock_held:103")
	var standard := material as StandardMaterial3D
	LapSpy_rock_held.lap("rock_held:104")
	var own := material as ShaderMaterial
	LapSpy_rock_held.lap("rock_held:105")
	if standard != null:
		LapSpy_rock_held.lap("rock_held:106")
		made = _from_standard(standard)
	elif own != null and own.shader == LAMP:
		LapSpy_rock_held.lap("rock_held:108")
		made = own
	elif own != null and own.shader in [Palette.SHADER, Palette.SCAN_SHADER]:
		LapSpy_rock_held.lap("rock_held:110")
		made = _copy(own, Palette.HELD_SHADER)
	elif own != null and own.shader == FireView.FLAME_SHADER:
		LapSpy_rock_held.lap("rock_held:112")
		made = _copy(own, FIRE)
	elif own != null and own.shader == IceCoat.SHADER:
		LapSpy_rock_held.lap("rock_held:114")
		made = _copy(own, ICE)
	elif own != null and own.shader == StandInMesh.SHADER:
		LapSpy_rock_held.lap("rock_held:116")
		made = _copy(own, STAND_IN)
	LapSpy_rock_held.lap("rock_held:117")
	if made == null:
		LapSpy_rock_held.lap("rock_held:118")
		return null
	LapSpy_rock_held.lap("rock_held:119")
	if made != material:
		LapSpy_rock_held.lap("rock_held:120")
		material.set_meta(TWIN, [material.get_instance_id(), made])
	LapSpy_rock_held.lap("rock_held:121")
	made.set_meta(IS_TWIN, made.get_instance_id())
	LapSpy_rock_held.lap("rock_held:122")
	return made

static func _copy(source: ShaderMaterial, shader: Shader) -> ShaderMaterial:
	LapSpy_rock_held.lap("rock_held:125")
	var values: Dictionary = {}
	LapSpy_rock_held.lap("rock_held:126")
	for uniform: Dictionary in shader.get_shader_uniform_list():
		LapSpy_rock_held.lap("rock_held:127")
		var name: String = uniform["name"]
		LapSpy_rock_held.lap("rock_held:128")
		var value: Variant = source.get_shader_parameter(name)
		LapSpy_rock_held.lap("rock_held:129")
		if value != null:
			LapSpy_rock_held.lap("rock_held:130")
			values[name] = value
	LapSpy_rock_held.lap("rock_held:131")
	return MaterialLibrary.of_shader(shader, values) as ShaderMaterial

## Null stays uncut: see-through, unshaded, cull-front and unrotating billboard surfaces. No hung prop has one (jewel_case and the hearth coals do, both standing).
static func _from_standard(source: StandardMaterial3D) -> ShaderMaterial:
	LapSpy_rock_held.lap("rock_held:135")
	var shader: Shader = null
	LapSpy_rock_held.lap("rock_held:136")
	var values: Dictionary = {"albedo": source.albedo_color}
	LapSpy_rock_held.lap("rock_held:137")
	var added: bool = source.blend_mode == BaseMaterial3D.BLEND_MODE_ADD
	LapSpy_rock_held.lap("rock_held:138")
	if source.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and added:
		LapSpy_rock_held.lap("rock_held:139")
		shader = GLOW
	elif source.billboard_mode == BaseMaterial3D.BILLBOARD_PARTICLES:
		LapSpy_rock_held.lap("rock_held:141")
		shader = SPARKS if added else SMOKE
	elif source.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and source.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and source.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and source.cull_mode != BaseMaterial3D.CULL_FRONT:
		LapSpy_rock_held.lap("rock_held:144")
		shader = TWO_SIDED if source.cull_mode == BaseMaterial3D.CULL_DISABLED else PLAIN
		LapSpy_rock_held.lap("rock_held:145")
		values["repeats"] = source.texture_repeat
		LapSpy_rock_held.lap("rock_held:146")
		values["uv_scale"] = source.uv1_scale
		LapSpy_rock_held.lap("rock_held:147")
		values["uv_offset"] = source.uv1_offset
		LapSpy_rock_held.lap("rock_held:148")
		values["vertex_colour"] = source.vertex_color_use_as_albedo
		LapSpy_rock_held.lap("rock_held:149")
		values["roughness"] = source.roughness
		LapSpy_rock_held.lap("rock_held:150")
		values["metallic"] = source.metallic
		LapSpy_rock_held.lap("rock_held:151")
		if source.emission_enabled:
			LapSpy_rock_held.lap("rock_held:152")
			values["emission"] = source.emission
			LapSpy_rock_held.lap("rock_held:153")
			values["emission_energy"] = source.emission_energy_multiplier
	else:
		LapSpy_rock_held.lap("rock_held:155")
		return null
	LapSpy_rock_held.lap("rock_held:156")
	if source.albedo_texture != null:
		LapSpy_rock_held.lap("rock_held:157")
		values["texture_albedo"] = source.albedo_texture
	LapSpy_rock_held.lap("rock_held:158")
	return MaterialLibrary.of_shader(shader, values) as ShaderMaterial
