class_name BatchPoses
extends RefCounted

const META: StringName = &"poses"

static func keep(node: Node, poses: Array) -> void:
	node.set_meta(META, poses)

static func of(node: Node) -> Array:
	if node == null or not node.has_meta(META):
		return []
	return TypedRead.arr_of(node.get_meta(META))

static func has(node: Node) -> bool:
	return node != null and node.has_meta(META)

static func from_rows(rows: PackedFloat32Array, start: int) -> Transform3D:
	return Transform3D(Vector3(rows[start], rows[start + 4], rows[start + 8]), Vector3(rows[start + 1], rows[start + 5], rows[start + 9]),
		Vector3(rows[start + 2], rows[start + 6], rows[start + 10]), Vector3(rows[start + 3], rows[start + 7], rows[start + 11]))
