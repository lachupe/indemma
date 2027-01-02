class_name DrawReach
extends RefCounted

const GROUP: StringName = &"draw_reach"
const META_REACH: StringName = &"draw_reach"
const FOCAL: float = 1483.6
const SCREEN: float = 1080.0
const PIXELS: Dictionary[String, float] = {"near": 20.0, "normal": 12.0, "far": 8.0}
const HOLD: Dictionary[String, float] = {"near": 0.0, "normal": 0.5, "far": 1.0}
const TREE_PIXELS: Dictionary[String, float] = {"near": 40.0, "normal": 12.5, "far": 12.5}
const MOST: float = 128.0
const MARGIN: float = 8.0
const FADE_MARGIN: float = 15.0
const SHADOW_LEAST: float = 0.4
const STEP: float = 4.0
const EYE_DEFAULT: float = 29.0
const TREE_SHADOW_NEAR: float = 20.0
const TREE_SHADOW_TWIN: String = "TreeShadow"
const WINDOW_CELLS: Dictionary[String, int] = {"near": 5, "normal": 8, "far": 8}
const WHOLE_STOREY: Dictionary[String, bool] = {"near": false, "normal": true, "far": true}
const FAR_CELLS: Dictionary[String, int] = {"near": 7, "normal": 12, "far": 15}
const FAR_CELLS_EYES: Dictionary[String, int] = {"near": 6, "normal": 10, "far": 15}
const FAR_BIAS: Dictionary[String, float] = {"near": 0.25, "normal": 0.5, "far": 1.0}
const STREAM_TARGET_USEC: Dictionary[String, int] = {"near": 12000, "normal": 15000, "far": 15000}
const GROUP_FAR_NEW: StringName = &"far_ring_new"
const META_OWN_BIAS: StringName = &"far_ring_own_bias"
const META_DIAL_SHARE: StringName = &"level_dial_share"
const META_RING_SHARE: StringName = &"level_ring_share"
const META_PLAN: StringName = &"far_ring_plan"
const META_FIELD: StringName = &"far_ring_field"
const FIELD_CELL: float = 32.0
const META_REACH_EYES: StringName = &"draw_reach_eyes"
const META_IN_EYES: StringName = &"draw_reach_in_eyes"

const META_EYE: StringName = &"draw_reach_eye"
const META_HOLD: StringName = &"draw_reach_hold"
const META_FLAT: StringName = &"draw_reach_flat"
const HIDDEN_END: float = 0.001

static func word(detail: String = "") -> String:
	return detail if PIXELS.has(detail) else GraphicsSettings.live_prop_detail()

static func reach_of(size: float, detail: String = "") -> float:
	var reach: float = maxf(size, 0.0) * FOCAL / float(PIXELS[word(detail)])
	return 0.0 if reach > MOST else reach

static func casts(size: float) -> bool:
	return size > SHADOW_LEAST

static func lod_pixels(detail: String = "") -> float:
	return GraphicsSettings.LOD_PIXELS[word(detail)]

static func hold(detail: String = "") -> float:
	return float(HOLD[word(detail)])

static func tree_pixels(detail: String = "") -> float:
	return float(TREE_PIXELS[word(detail)])

static func far_tree_error(detail: String = "") -> float:
	return lod_pixels(detail) / tree_pixels(detail)

static func window_cells(detail: String = "") -> int:
	return int(WINDOW_CELLS[word(detail)])

static func whole_storey(detail: String = "") -> bool:
	return bool(WHOLE_STOREY[word(detail)])

static func far_cells(detail: String = "", eyes: bool = false) -> int:
	return int((FAR_CELLS_EYES if eyes else FAR_CELLS)[word(detail)])

static func far_reach(detail: String = "", eyes: bool = false) -> float:
	return float(far_cells(detail, eyes)) * Grid.SIZE

static func stream_target_usec(detail: String = "") -> int:
	return int(STREAM_TARGET_USEC[word(detail)])

static func far_bias(detail: String = "") -> float:
	return float(FAR_BIAS[word(detail)])

static func in_eyes() -> bool:
	var tree_now := Engine.get_main_loop() as SceneTree
	return bool(tree_now.root.get_meta(META_IN_EYES, false)) if tree_now != null else false

static func range_of(node: Node) -> float:
	var reach: float = float(node.get_meta(META_REACH, 0.0))
	if in_eyes():
		reach = float(node.get_meta(META_REACH_EYES, reach))
	return camera_range(reach, float(node.get_meta(META_HOLD, 1.0)))

static func camera_range(reach: float, share: float = 1.0) -> float:
	if reach <= 0.0:
		return 0.0
	var depth: float = flat_depth()
	if depth > 0.0 and reach < (1.0 - share) * depth:
		return HIDDEN_END
	if depth > 0.0:
		return reach + eye()
	return reach + share * eye()

static func sized_range(size: float, detail: String = "") -> float:
	return camera_range(reach_of(size, detail), hold(detail))

static func flat_depth() -> float:
	var tree_now := Engine.get_main_loop() as SceneTree
	return float(tree_now.root.get_meta(META_FLAT, 0.0)) if tree_now != null else 0.0

static func flat_depth_of(seen_size: float) -> float:
	return maxf(seen_size, 0.0) * FOCAL / SCREEN

static func eye() -> float:
	var tree_now := Engine.get_main_loop() as SceneTree
	return float(tree_now.root.get_meta(META_EYE, EYE_DEFAULT)) if tree_now != null else EYE_DEFAULT

static func decor(node: GeometryInstance3D, size: float, detail: String = "") -> void:
	if not casts(size):
		none(node)
	_follow(node, reach_of(size, detail), MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED, hold(detail))

static func small(node: GeometryInstance3D, size: float, detail: String = "") -> void:
	none(node)
	_follow(node, reach_of(size, detail), FADE_MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF, hold(detail))

static func within(node: GeometryInstance3D, reach: float, margin: float = MARGIN) -> void:
	_follow(node, reach, margin, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)

static func ring(node: GeometryInstance3D, extent: float, detail: String = "") -> void:
	node.set_meta(META_REACH_EYES, far_reach(detail, true) + extent)
	_follow(node, far_reach(detail) + extent, MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)

static func levels(node: GeometryInstance3D, bias: float) -> void:
	node.set_meta(META_OWN_BIAS, bias)
	settle(node)

static func far(node: GeometryInstance3D, bias: float, plan: Rect2) -> void:
	node.set_meta(META_PLAN, plan)
	node.add_to_group(GROUP_FAR_NEW)
	levels(node, bias)

static func set_share(node: GeometryInstance3D, whose: StringName, part: float) -> void:
	node.set_meta(whose, part)
	settle(node)

static func settle(node: GeometryInstance3D) -> void:
	var want: float = float(node.get_meta(META_OWN_BIAS, 1.0)) * float(node.get_meta(META_DIAL_SHARE, 1.0)) * float(node.get_meta(META_RING_SHARE, 1.0))
	if is_equal_approx(node.lod_bias, want):
		return
	node.lod_bias = want
	var twin := node.get_node_or_null(TREE_SHADOW_TWIN) as GeometryInstance3D
	if twin != null:
		levels(twin, want)

static func plan_of(node: Node3D) -> Rect2:
	var plan: Rect2 = node.get_meta(META_PLAN, Rect2())
	var placed: Transform3D = node.global_transform
	var low: Vector3 = placed * Vector3(plan.position.x, 0.0, plan.position.y)
	var high: Vector3 = placed * Vector3(plan.end.x, 0.0, plan.end.y)
	return Rect2(low.x, low.z, 0.0, 0.0).expand(Vector2(high.x, high.z))

static func no_end(node: GeometryInstance3D) -> void:
	if node.is_in_group(GROUP):
		node.remove_from_group(GROUP)
	node.remove_meta(META_REACH)
	node.remove_meta(META_REACH_EYES)
	node.remove_meta(META_HOLD)
	node.visibility_range_end = 0.0

static func camera_end(node: GeometryInstance3D, end: float, margin: float = 0.0, fade: bool = false) -> void:
	node.visibility_range_end = end
	node.visibility_range_end_margin = margin
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if fade \
		else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

static func band(node: GeometryInstance3D, begin: float, end: float, margin: float) -> void:
	node.visibility_range_begin = begin
	node.visibility_range_begin_margin = margin if begin > 0.0 else 0.0
	node.visibility_range_end = end
	node.visibility_range_end_margin = margin if end > 0.0 else 0.0
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

static func none(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func cast(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func cast_both_sides(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

static func shadow_only(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

static func put_back(node: GeometryInstance3D, setting: Variant) -> void:
	node.cast_shadow = int(setting) as GeometryInstance3D.ShadowCastingSetting

static func batch(instances: MultiMesh, largest_scale: float) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	levels(node, largest_scale)
	return node

static func tree(node: GeometryInstance3D, mode: String = "") -> void:
	if mode.is_empty():
		mode = GraphicsSettings.live_tree_shadows()
	if mode == "all":
		cast(node)
		return
	none(node)
	if mode != "near":
		return
	var twin: GeometryInstance3D
	if node is MultiMeshInstance3D:
		twin = batch((node as MultiMeshInstance3D).multimesh, node.lod_bias)
	elif node is MeshInstance3D:
		var one := MeshInstance3D.new()
		one.mesh = (node as MeshInstance3D).mesh
		twin = one
	else:
		return
	twin.name = TREE_SHADOW_TWIN
	twin.material_override = node.material_override
	shadow_only(twin)
	twin.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	twin.layers = node.layers
	levels(twin, node.lod_bias)
	var reach: float = TREE_SHADOW_NEAR
	var own: float = float(node.get_meta(META_REACH, 0.0))
	if own > 0.0 and own < reach:
		reach = own
	_follow(twin, reach, MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)
	node.add_child(twin)

static func follow(tree_now: SceneTree, distance: float, eyes: bool = false, flat: float = 0.0) -> void:
	if tree_now == null:
		return
	var threshold: float = lod_pixels()
	if not is_equal_approx(tree_now.root.mesh_lod_threshold, threshold):
		tree_now.root.mesh_lod_threshold = threshold
	var depth: float = maxf(flat, 0.0)
	if absf(distance - eye()) < STEP and eyes == in_eyes() and absf(depth - flat_depth()) < STEP and (depth > 0.0) == (flat_depth() > 0.0):
		return
	tree_now.root.set_meta(META_EYE, maxf(distance, 0.0))
	tree_now.root.set_meta(META_IN_EYES, eyes)
	tree_now.root.set_meta(META_FLAT, depth)
	for node: Node in tree_now.get_nodes_in_group(GROUP):
		var shown := node as GeometryInstance3D
		if shown != null:
			shown.visibility_range_end = range_of(shown)

static func follow_window(tree_now: SceneTree, square: Rect2, detail: String = "") -> void:
	if tree_now == null:
		return
	var bias: float = far_bias(detail)
	var field: FarField = far_field(tree_now)
	if is_equal_approx(bias, 1.0) and is_equal_approx(field.bias, 1.0):
		field.square = square
		return
	var all: bool = not is_equal_approx(bias, field.bias)
	var arrived: Array[Node] = tree_now.get_nodes_in_group(GROUP_FAR_NEW)
	if not all and square == field.square and arrived.is_empty():
		return
	FrameBudget.begin(&"far.bias")
	if all or square != field.square:
		field.lay(square, bias, all)
	for node: Node in arrived:
		var shown := node as GeometryInstance3D
		if shown != null:
			shown.remove_from_group(GROUP_FAR_NEW)
			field.add(shown)
	FrameBudget.end(&"far.bias")

static func far_field(tree_now: SceneTree) -> FarField:
	if not tree_now.root.has_meta(META_FIELD):
		tree_now.root.set_meta(META_FIELD, FarField.new())
	return tree_now.root.get_meta(META_FIELD) as FarField

class FarField extends RefCounted:
	var square := Rect2()
	var bias: float = 1.0
	var cells: Dictionary[Vector2i, Array] = {}
	var plans: Dictionary[int, Rect2] = {}
	var keys_of: Dictionary[int, Array] = {}

	func lay(now: Rect2, now_bias: float, all: bool) -> void:
		var both: Rect2 = square.intersection(now)
		for key: Vector2i in cells:
			if not all:
				var box := Rect2(Vector2(key) * DrawReach.FIELD_CELL, Vector2(DrawReach.FIELD_CELL, DrawReach.FIELD_CELL))
				if not box.intersects(square, true) and not box.intersects(now, true):
					continue
				if both.encloses(box):
					continue
			for held: Variant in cells[key]:
				if is_instance_valid(held):
					put(held as GeometryInstance3D, now, now_bias)
		square = now
		bias = now_bias

	func add(node: GeometryInstance3D) -> void:
		var id: int = node.get_instance_id()
		if keys_of.has(id):
			forget(node)
		else:
			node.tree_exiting.connect(leave.bind(node), CONNECT_ONE_SHOT)
		var plan: Rect2 = DrawReach.plan_of(node)
		var keys: Array[Vector2i] = DrawReach.field_keys(plan)
		plans[id] = plan
		keys_of[id] = keys
		for key: Vector2i in keys:
			if not cells.has(key):
				cells[key] = []
			cells[key].append(node)
		put(node, square, bias)

	func put(node: GeometryInstance3D, now: Rect2, now_bias: float) -> void:
		var plan: Rect2 = plans.get(node.get_instance_id(), Rect2())
		DrawReach.set_share(node, DrawReach.META_RING_SHARE, 1.0 if now.intersects(plan, true) else now_bias)

	func forget(node: GeometryInstance3D) -> void:
		var id: int = node.get_instance_id()
		var keys: Array = keys_of.get(id, [])
		for key: Vector2i in keys:
			var held: Array = cells.get(key, [])
			held.erase(node)
			if held.is_empty():
				cells.erase(key)
		plans.erase(id)
		keys_of.erase(id)

	func leave(node: GeometryInstance3D) -> void:
		forget(node)
		DrawReach.set_share(node, DrawReach.META_RING_SHARE, 1.0)
		node.add_to_group(DrawReach.GROUP_FAR_NEW)

static func field_keys(plan: Rect2) -> Array[Vector2i]:
	var low := Vector2i(floori(plan.position.x / FIELD_CELL), floori(plan.position.y / FIELD_CELL))
	var high := Vector2i(floori(plan.end.x / FIELD_CELL), floori(plan.end.y / FIELD_CELL))
	var keys: Array[Vector2i] = []
	for x: int in range(low.x, high.x + 1):
		for y: int in range(low.y, high.y + 1):
			keys.append(Vector2i(x, y))
	return keys

static func _follow(node: GeometryInstance3D, reach: float, margin: float, fade: GeometryInstance3D.VisibilityRangeFadeMode,
		share: float = 1.0) -> void:
	if reach <= 0.0:
		no_end(node)
		return
	node.set_meta(META_REACH, reach)
	if share < 1.0:
		node.set_meta(META_HOLD, share)
	else:
		node.remove_meta(META_HOLD)
	node.add_to_group(GROUP)
	node.visibility_range_end = range_of(node)
	node.visibility_range_end_margin = margin
	node.visibility_range_fade_mode = fade
