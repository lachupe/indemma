class_name BatchPoses
extends RefCounted
## The transforms of a batch's pieces, in the batch's frame (ARCH.15): what a MultiMeshInstance3D of a room's dressing, bands,
## marks or borders placed, kept beside the node because a MultiMesh cannot be read back without a renderer. The one way to
## write and read them; the array is the batch's own (a caller that scales a piece away edits it in place).

const META: StringName = &"poses"

## Keeps `poses` on `node`.
static func keep(node: Node, poses: Array) -> void:
	node.set_meta(META, poses)

## The poses kept on a node, [] for a node that keeps none.
static func of(node: Node) -> Array:
	if node == null or not node.has_meta(META):
		return []
	return TypedRead.arr_of(node.get_meta(META))

## Whether a node keeps poses.
static func has(node: Node) -> bool:
	return node != null and node.has_meta(META)

static func from_rows(rows: PackedFloat32Array, start: int) -> Transform3D:
	return Transform3D(Vector3(rows[start], rows[start + 4], rows[start + 8]), Vector3(rows[start + 1], rows[start + 5], rows[start + 9]),
		Vector3(rows[start + 2], rows[start + 6], rows[start + 10]), Vector3(rows[start + 3], rows[start + 7], rows[start + 11]))
