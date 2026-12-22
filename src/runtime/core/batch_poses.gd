class_name BatchPoses
extends RefCounted

const META: StringName = &"poses"
const ROWS: StringName = &"pose_rows"

static func keep(node: Node, poses: Array) -> void:
	node.remove_meta(ROWS)
	node.set_meta(META, poses)

static func of(node: Node) -> Array:
	if node == null:
		return []
	if node.has_meta(ROWS):
		var held: Array = node.get_meta(ROWS)
		var rows: PackedFloat32Array = held[0]
		var stride: int = held[1]
		var poses: Array = []
		for start: int in range(0, rows.size(), stride):
			poses.append(from_rows(rows, start))
		node.remove_meta(ROWS)
		node.set_meta(META, poses)
	if not node.has_meta(META):
		return []
	return TypedRead.arr_of(node.get_meta(META))

static func has(node: Node) -> bool:
	return node != null and (node.has_meta(META) or node.has_meta(ROWS))

static func keep_rows(node: Node, rows: PackedFloat32Array, stride: int) -> void:
	node.set_meta(ROWS, [rows, stride])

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
