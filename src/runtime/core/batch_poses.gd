class_name BatchPoses
extends RefCounted

const META: StringName = &"poses"
const ROWS: StringName = &"pose_rows"

static func keep(node: Node, poses: Array) -> void:
	node.remove_meta(ROWS)
	node.set_meta(META, poses)

static func keep_rows(node: Node, rows: PackedFloat32Array, stride: int) -> void:
	node.remove_meta(META)
	node.set_meta(ROWS, [rows, stride, true])

static func hold_rows(node: Node, rows: PackedFloat32Array, stride: int) -> void:
	node.set_meta(ROWS, [rows, stride, false])

static func has(node: Node) -> bool:
	return node != null and (node.has_meta(META) or _posed(node))

static func of(node: Node) -> Array:
	if not has(node):
		return []
	if not node.has_meta(META):
		node.set_meta(META, _poses_in(node))
	return TypedRead.arr_of(node.get_meta(META))

static func rows_of(node: Node) -> PackedFloat32Array:
	if not node.has_meta(ROWS):
		return PackedFloat32Array()
	var held: Array = node.get_meta(ROWS)
	return held[0]

static func draw_rows(node: MultiMeshInstance3D, rows: PackedFloat32Array) -> void:
	var held: Array = node.get_meta(ROWS)
	node.set_meta(ROWS, [rows, held[1], held[2]])
	node.multimesh.buffer = rows

static func move(node: MultiMeshInstance3D, moved: Dictionary[int, Transform3D]) -> void:
	var poses: Array = of(node)
	for index: int in moved:
		if index < poses.size():
			poses[index] = moved[index]
	_draw(node, moved)

static func _draw(node: MultiMeshInstance3D, moved: Dictionary[int, Transform3D]) -> void:
	if moved.is_empty():
		return
	if node.has_meta(ROWS):
		var held: Array = node.get_meta(ROWS)
		var rows: PackedFloat32Array = rows_of(node).duplicate()
		var stride: int = held[1]
		for index: int in moved:
			var numbers := to_rows([moved[index]])
			for at: int in range(numbers.size()):
				rows[index * stride + at] = numbers[at]
		draw_rows(node, rows)
		return
	if node.multimesh == null:
		return
	for index: int in moved:
		if index < node.multimesh.instance_count:
			node.multimesh.set_instance_transform(index, moved[index])

static func turn(node: MultiMeshInstance3D, back: Basis) -> void:
	var poses: Array = of(node)
	if node.has_meta(ROWS):
		poses = _poses_in(node)
	elif not has(node):
		for index: int in range(node.multimesh.instance_count):
			poses.append(node.multimesh.get_instance_transform(index))
	var turned: Dictionary[int, Transform3D] = {}
	for index: int in range(poses.size()):
		var pose: Transform3D = poses[index]
		turned[index] = Transform3D(back * pose.basis, pose.origin)
	_draw(node, turned)

static func _posed(node: Node) -> bool:
	if not node.has_meta(ROWS):
		return false
	var held: Array = node.get_meta(ROWS)
	return held[2]

static func _poses_in(node: Node) -> Array:
	var held: Array = node.get_meta(ROWS)
	var rows: PackedFloat32Array = held[0]
	var stride: int = held[1]
	var poses: Array = []
	for start: int in range(0, rows.size(), stride):
		poses.append(from_rows(rows, start))
	return poses

static func to_rows(poses: Array) -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	for pose: Transform3D in poses:
		var x := pose.basis.x
		var y := pose.basis.y
		var z := pose.basis.z
		var at := pose.origin
		rows.append_array(PackedFloat32Array([x.x, y.x, z.x, at.x, x.y, y.y, z.y, at.y, x.z, y.z, z.z, at.z]))
	return rows

static func from_rows(rows: PackedFloat32Array, start: int) -> Transform3D:
	return Transform3D(Vector3(rows[start], rows[start + 4], rows[start + 8]), Vector3(rows[start + 1], rows[start + 5], rows[start + 9]),
		Vector3(rows[start + 2], rows[start + 6], rows[start + 10]), Vector3(rows[start + 3], rows[start + 7], rows[start + 11]))
