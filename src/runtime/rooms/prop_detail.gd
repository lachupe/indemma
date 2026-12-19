class_name PropDetail
extends RefCounted


const KNEE: float = 0.5
const SMALL_ACROSS: float = 1.0
const PIECE: float = RoomObjectView.DETAIL_PIECE
const ENV: String = "INDEMMA_PROP_DETAIL"

static func apply(holder: Node3D, extent: AABB) -> int:
	return apply_measured(holder, extent, holder.find_children("*", "MeshInstance3D", true, false), PackedFloat64Array())

static func apply_measured(holder: Node3D, extent: AABB, meshes: Array[Node], sizes: PackedFloat64Array) -> int:
	if OS.get_environment(ENV) == "off":
		return 0
	var whole: bool = small_prop(extent)
	var prop_size: float = maxf(extent.size.x, maxf(extent.size.y, extent.size.z))
	var found: int = 0
	for i: int in meshes.size():
		var piece := meshes[i] as MeshInstance3D
		if piece.mesh == null or in_fire(piece, holder):
			continue
		var size: float = sizes[i] if not sizes.is_empty() and not piece.has_meta(RoomObjectView.COMPONENT_SIZE) else piece_size(piece, holder)
		if whole or size <= PIECE:
			DrawReach.small(piece, prop_size if whole else size)
			found += 1
		else:
			DrawReach.decor(piece, prop_size)
	return found

static func keep(holder: Node3D) -> void:
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if not in_fire(child, holder):
			DrawReach.no_end(child as MeshInstance3D)

static func small_prop(extent: AABB) -> bool:
	return extent.size.y <= KNEE and maxf(extent.size.x, extent.size.z) <= SMALL_ACROSS

static func small_piece(piece: MeshInstance3D, holder: Node3D) -> bool:
	return piece_size(piece, holder) <= PIECE

static func piece_size(piece: MeshInstance3D, holder: Node3D) -> float:
	var bounds: AABB = AABB(Vector3.ZERO, piece.get_meta(RoomObjectView.COMPONENT_SIZE)) if piece.has_meta(RoomObjectView.COMPONENT_SIZE) else piece.get_aabb()
	var size: Vector3 = (NatureMeshes.relative_transform(piece, holder) * bounds).size
	return maxf(size.x, maxf(size.y, size.z))

static func in_fire(piece: Node, holder: Node3D) -> bool:
	var at: Node = piece.get_parent()
	while at != null and at != holder:
		if at is FireView:
			return true
		at = at.get_parent()
	return false
