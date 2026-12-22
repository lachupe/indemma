class_name DrawnBatch
extends RefCounted

const META_FIELD: StringName = &"drawn_batches"
const PLAIN_STRIDE: int = 16

class Field:
	extends RefCounted
	var handed: int = 0
	var living: int = 0
	var watch: Callable
	var ranged: Dictionary[int, WeakRef] = {}

	func follow_camera() -> void:
		for held: WeakRef in ranged.values():
			var batch := held.get_ref() as DrawnBatch
			if batch != null:
				batch.follow_range()

var label: String = ""
var kind: String = ""
var mesh: Mesh = null
var material: Material = null
var overlay: Material = null
var rows := PackedFloat32Array()
var stride: int = PLAIN_STRIDE
var base: int = 0
var starts := PackedFloat32Array()
var custom := PackedColorArray()
var feet := AABB()
var tones: Array = []
var lod_bias: float = 1.0
var casts: bool = true
var reach: float = 0.0
var hold: float = 1.0
var shadow_reach: float = 0.0
var layers: int = 1
var shown_count: int = -1
var placed := Transform3D.IDENTITY
var visible: bool = true
var _own_rows: bool = false
var _field: Field = null
var _field_as: int = 0
var _turn := Basis.IDENTITY
var _multimesh := RID()
var _instance := RID()
var _shadow := RID()

static func field(tree_now: SceneTree) -> Field:
	if not tree_now.root.has_meta(META_FIELD):
		tree_now.root.set_meta(META_FIELD, Field.new())
	return tree_now.root.get_meta(META_FIELD) as Field

func count() -> int:
	return rows.size() / stride

func pose(i: int) -> Transform3D:
	return BatchPoses.from_rows(rows, i * stride)

func poses() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in range(count()):
		out.append(pose(i))
	return out

func move(i: int, to: Transform3D) -> void:
	if not _own_rows:
		rows = rows.duplicate()
		_own_rows = true
	var at: int = i * stride
	for row: int in range(3):
		rows[at + row * 4] = to.basis.x[row]
		rows[at + row * 4 + 1] = to.basis.y[row]
		rows[at + row * 4 + 2] = to.basis.z[row]
		rows[at + row * 4 + 3] = to.origin[row]
	if _multimesh.is_valid():
		RenderingServer.multimesh_instance_set_transform(_multimesh, i, _turned(to))

func turn(by: Basis) -> void:
	_turn = by
	if _multimesh.is_valid():
		for i: int in range(count()):
			RenderingServer.multimesh_instance_set_transform(_multimesh, i, _turned(pose(i)))

func _turned(at: Transform3D) -> Transform3D:
	return Transform3D(_turn * at.basis, at.origin)

func decor(size: float) -> void:
	casts = casts and DrawReach.casts(size)
	reach = DrawReach.reach_of(size)
	hold = DrawReach.hold()

func tree() -> void:
	var mode: String = GraphicsSettings.live_tree_shadows()
	casts = mode == "all"
	if mode == "near":
		shadow_reach = DrawReach.near_shadow(reach)

func enter(among: Field, scenario: RID, at: Transform3D, on: bool) -> void:
	if not _multimesh.is_valid():
		_hand_over(among)
	place(at)
	show(on)
	for part: RID in _parts():
		RenderingServer.instance_set_scenario(part, scenario)

func leave() -> void:
	for part: RID in _parts():
		RenderingServer.instance_set_scenario(part, RID())

func place(at: Transform3D) -> void:
	placed = at
	for part: RID in _parts():
		RenderingServer.instance_set_transform(part, placed)

func show(on: bool) -> void:
	visible = on
	for part: RID in _parts():
		RenderingServer.instance_set_visible(part, visible)

func on_layers(wanted: int) -> void:
	layers = wanted
	for part: RID in _parts():
		RenderingServer.instance_set_layer_mask(part, layers)

func coat(over: Material) -> void:
	overlay = over
	if _instance.is_valid():
		RenderingServer.instance_geometry_set_material_overlay(_instance, over.get_rid())

func show_first(most: int) -> void:
	if shown_count == most:
		return
	shown_count = most
	if _multimesh.is_valid():
		RenderingServer.multimesh_set_visible_instances(_multimesh, most)

func in_renderer() -> bool:
	return _instance.is_valid()

func _parts() -> Array[RID]:
	var found: Array[RID] = []
	if _instance.is_valid():
		found.append(_instance)
	if _shadow.is_valid():
		found.append(_shadow)
	return found

func _hand_over(among: Field) -> void:
	if count() == 0 or mesh == null:
		return
	_multimesh = RenderingServer.multimesh_create()
	RenderingServer.multimesh_set_mesh(_multimesh, mesh.get_rid())
	RenderingServer.multimesh_allocate_data(_multimesh, count(), RenderingServer.MULTIMESH_TRANSFORM_3D, true, stride > PLAIN_STRIDE)
	RenderingServer.multimesh_set_buffer(_multimesh, rows)
	if _turn != Basis.IDENTITY:
		turn(_turn)
	if shown_count >= 0:
		RenderingServer.multimesh_set_visible_instances(_multimesh, shown_count)
	_instance = _made(RenderingServer.SHADOW_CASTING_SETTING_ON if casts else RenderingServer.SHADOW_CASTING_SETTING_OFF)
	if overlay != null:
		RenderingServer.instance_geometry_set_material_overlay(_instance, overlay.get_rid())
	if shadow_reach > 0.0:
		_shadow = _made(RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		RenderingServer.instance_geometry_set_flag(_shadow, RenderingServer.INSTANCE_FLAG_USE_BAKED_LIGHT, false)
	_field = among
	_field_as = get_instance_id()
	if reach > 0.0 or shadow_reach > 0.0:
		_field.ranged[_field_as] = weakref(self)
		follow_range()
	_field.handed += 1
	_field.living += 1
	if _field.watch.is_valid():
		_field.watch.call(self)

func _made(shadows: RenderingServer.ShadowCastingSetting) -> RID:
	var part: RID = RenderingServer.instance_create()
	RenderingServer.instance_set_base(part, _multimesh)
	RenderingServer.instance_set_layer_mask(part, layers)
	RenderingServer.instance_geometry_set_cast_shadows_setting(part, shadows)
	RenderingServer.instance_geometry_set_lod_bias(part, lod_bias)
	if material != null:
		RenderingServer.instance_geometry_set_material_override(part, material.get_rid())
	return part

func follow_range() -> void:
	_end(_instance, reach, hold)
	_end(_shadow, shadow_reach, 1.0)

func _end(part: RID, far: float, share: float) -> void:
	if part.is_valid() and far > 0.0:
		RenderingServer.instance_geometry_set_visibility_range(part, 0.0, DrawReach.camera_range(far, share), 0.0, DrawReach.MARGIN,
			RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or not _multimesh.is_valid():
		return
	_field.ranged.erase(_field_as)
	for part: RID in [_instance, _shadow, _multimesh]:
		if part.is_valid():
			RenderingServer.free_rid(part)
	_field.living -= 1
