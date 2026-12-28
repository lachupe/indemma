class_name ReadableSize
extends RefCounted

static func pixels_tall(camera: Camera3D, point: Vector3, height: float) -> float:
	if camera == null or camera.is_position_behind(point):
		return 0.0
	var world: float = LabelKinds.world_per_pixel(camera, point)
	return height / world if world > 0.0 else 0.0

static func factor(camera: Camera3D, point: Vector3) -> float:
	var rule: Callable = LabelKinds.live.held_at
	if not rule.is_valid() or camera == null:
		return 1.0
	return TypedRead.num_of(rule.call(point, pixels_tall(camera, point, EntityView.HEIGHT)))

static func hold_stand_in(camera: Camera3D, record: Dictionary) -> void:
	var node_value: Variant = record.get("node")
	var node: Node3D = node_value if is_instance_valid(node_value) and node_value is Node3D else null
	if node == null or TypedRead.flag(record, "matched"):
		return
	var figure := node as EntityView
	if figure != null:
		var drawn: float = figure.sizing.held
		if not is_equal_approx(TypedRead.num(record, "held", 1.0), drawn):
			record["held"] = drawn
			var box: AABB = record["footing_extent"]
			figure.set_meta("extent", AABB(box.position * drawn, box.size * drawn))
		return
	var held: float = factor(camera, node.global_position)
	if not is_equal_approx(node.scale.x, held):
		node.scale = Vector3.ONE * held
	var words_value: Variant = record.get("label")
	var words: Nameplate = words_value if is_instance_valid(words_value) and words_value is Nameplate else null
	if words != null:
		words.held = held
