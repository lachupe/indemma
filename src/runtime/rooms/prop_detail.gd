class_name PropDetail
extends RefCounted
const LapSpy_prop_detail = preload("res://tools/lap_spy.gd")


const KNEE: float = 0.5
const SMALL_ACROSS: float = 1.0
const PIECE: float = RoomObjectView.DETAIL_PIECE
const ENV: String = "INDEMMA_PROP_DETAIL"

static func apply(holder: Node3D, extent: AABB) -> int:
	LapSpy_prop_detail.lap("prop_detail:11")
	return apply_measured(holder, extent, holder.find_children("*", "MeshInstance3D", true, false), PackedFloat64Array())

static func apply_measured(holder: Node3D, extent: AABB, meshes: Array[Node], sizes: PackedFloat64Array) -> int:
	LapSpy_prop_detail.lap("prop_detail:14")
	if OS.get_environment(ENV) == "off":
		LapSpy_prop_detail.lap("prop_detail:15")
		return 0
	LapSpy_prop_detail.lap("prop_detail:16")
	var whole: bool = small_prop(extent)
	LapSpy_prop_detail.lap("prop_detail:17")
	var prop_size: float = maxf(extent.size.x, maxf(extent.size.y, extent.size.z))
	LapSpy_prop_detail.lap("prop_detail:18")
	var found: int = 0
	LapSpy_prop_detail.lap("prop_detail:19")
	for i: int in meshes.size():
		LapSpy_prop_detail.lap("prop_detail:20")
		var piece := meshes[i] as MeshInstance3D
		LapSpy_prop_detail.lap("prop_detail:21")
		if piece.mesh == null or in_fire(piece, holder):
			LapSpy_prop_detail.lap("prop_detail:22")
			continue
		LapSpy_prop_detail.lap("prop_detail:23")
		var size: float = sizes[i] if not sizes.is_empty() and not piece.has_meta(RoomObjectView.COMPONENT_SIZE) else piece_size(piece, holder)
		LapSpy_prop_detail.lap("prop_detail:24")
		if whole or size <= PIECE:
			LapSpy_prop_detail.lap("prop_detail:25")
			DrawReach.small(piece, prop_size if whole else size)
			LapSpy_prop_detail.lap("prop_detail:26")
			found += 1
		else:
			LapSpy_prop_detail.lap("prop_detail:28")
			DrawReach.decor(piece, prop_size)
	LapSpy_prop_detail.lap("prop_detail:29")
	return found

static func keep(holder: Node3D) -> void:
	LapSpy_prop_detail.lap("prop_detail:32")
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		LapSpy_prop_detail.lap("prop_detail:33")
		if not in_fire(child, holder):
			LapSpy_prop_detail.lap("prop_detail:34")
			DrawReach.no_end(child as MeshInstance3D)

static func small_prop(extent: AABB) -> bool:
	LapSpy_prop_detail.lap("prop_detail:37")
	return extent.size.y <= KNEE and maxf(extent.size.x, extent.size.z) <= SMALL_ACROSS

static func small_piece(piece: MeshInstance3D, holder: Node3D) -> bool:
	LapSpy_prop_detail.lap("prop_detail:40")
	return piece_size(piece, holder) <= PIECE

static func piece_size(piece: MeshInstance3D, holder: Node3D) -> float:
	LapSpy_prop_detail.lap("prop_detail:43")
	var bounds: AABB = AABB(Vector3.ZERO, piece.get_meta(RoomObjectView.COMPONENT_SIZE)) if piece.has_meta(RoomObjectView.COMPONENT_SIZE) else piece.get_aabb()
	LapSpy_prop_detail.lap("prop_detail:44")
	var size: Vector3 = (NatureMeshes.relative_transform(piece, holder) * bounds).size
	LapSpy_prop_detail.lap("prop_detail:45")
	return maxf(size.x, maxf(size.y, size.z))

static func in_fire(piece: Node, holder: Node3D) -> bool:
	LapSpy_prop_detail.lap("prop_detail:48")
	var at: Node = piece.get_parent()
	LapSpy_prop_detail.lap("prop_detail:49")
	while at != null and at != holder:
		LapSpy_prop_detail.lap("prop_detail:50")
		if at is FireView:
			LapSpy_prop_detail.lap("prop_detail:51")
			return true
		LapSpy_prop_detail.lap("prop_detail:52")
		at = at.get_parent()
	LapSpy_prop_detail.lap("prop_detail:53")
	return false
