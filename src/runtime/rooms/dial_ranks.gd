class_name DialRanks
extends RefCounted
const LapSpy_dial_ranks = preload("res://tools/lap_spy.gd")

const BASE: StringName = &"dial_base"
const STARTS: StringName = &"dial_starts"
const CUSTOM: StringName = &"dial_custom"
const FEET: StringName = &"dial_feet"
const BATCHES: StringName = &"dial_batches"
const FIXED: StringName = &"dial_fixed"
const COUNTED: StringName = &"dial_counted"

const LANDMARK: StringName = &"dial_landmark"

const THINNED: StringName = &"dial_thinned"

static func mark_landmark(room: Node3D, holder: Node3D) -> void:
	LapSpy_dial_ranks.lap("dial_ranks:17")
	room.remove_meta(LANDMARK)
	LapSpy_dial_ranks.lap("dial_ranks:18")
	LabelKinds.held_changed()
	LapSpy_dial_ranks.lap("dial_ranks:19")
	if holder != null:
		LapSpy_dial_ranks.lap("dial_ranks:20")
		room.set_meta(LANDMARK, [weakref(holder), holder.scale, MapProps.extent_of(holder).size.y * holder.scale.y,
			holder.find_children("*", "MeshInstance3D", true, false)])
		LapSpy_dial_ranks.lap("dial_ranks:22")
		PropDetail.keep(holder)

static func thin(room: Node3D, holder: Node3D, end: float) -> void:
	LapSpy_dial_ranks.lap("dial_ranks:25")
	var kept: Array = room.get_meta(THINNED, [])
	LapSpy_dial_ranks.lap("dial_ranks:26")
	kept.append([weakref(holder), holder.scale, end])
	LapSpy_dial_ranks.lap("dial_ranks:27")
	room.set_meta(THINNED, kept)
	LapSpy_dial_ranks.lap("dial_ranks:28")
	LabelKinds.held_changed()

static func size_thinned(room: Node3D, dial: Dictionary, t_of: Callable) -> void:
	LapSpy_dial_ranks.lap("dial_ranks:31")
	for mark: Array in room.get_meta(THINNED, []):
		LapSpy_dial_ranks.lap("dial_ranks:32")
		var holder := (mark[0] as WeakRef).get_ref() as Node3D
		LapSpy_dial_ranks.lap("dial_ranks:33")
		if holder == null or not holder.is_inside_tree():
			LapSpy_dial_ranks.lap("dial_ranks:34")
			continue
		LapSpy_dial_ranks.lap("dial_ranks:35")
		var factor: float = DistanceDial.faded_at(dial, float(t_of.call(holder.global_position)), float(mark[2]))
		LapSpy_dial_ranks.lap("dial_ranks:36")
		var wanted: Vector3 = (mark[1] as Vector3) * maxf(factor, 0.001)
		LapSpy_dial_ranks.lap("dial_ranks:37")
		if not holder.scale.is_equal_approx(wanted):
			LapSpy_dial_ranks.lap("dial_ranks:38")
			holder.scale = wanted
		LapSpy_dial_ranks.lap("dial_ranks:39")
		holder.visible = factor > 0.001

static func size_landmark(room: Node3D, factor: float) -> void:
	LapSpy_dial_ranks.lap("dial_ranks:42")
	var mark: Array = room.get_meta(LANDMARK)
	LapSpy_dial_ranks.lap("dial_ranks:43")
	var holder := (mark[0] as WeakRef).get_ref() as Node3D
	LapSpy_dial_ranks.lap("dial_ranks:44")
	var wanted: Vector3 = (mark[1] as Vector3) * factor
	LapSpy_dial_ranks.lap("dial_ranks:45")
	if holder == null or holder.scale.is_equal_approx(wanted):
		LapSpy_dial_ranks.lap("dial_ranks:46")
		return
	LapSpy_dial_ranks.lap("dial_ranks:47")
	holder.scale = wanted
	LapSpy_dial_ranks.lap("dial_ranks:48")
	for piece: Variant in mark[3]:
		LapSpy_dial_ranks.lap("dial_ranks:49")
		if is_instance_valid(piece):
			LapSpy_dial_ranks.lap("dial_ranks:50")
			DrawReach.levels(piece as GeometryInstance3D, maxf(factor, 1.0))

static func count(room: Node3D, poses: Array) -> void:
	LapSpy_dial_ranks.lap("dial_ranks:53")
	var kept: Array = room.get_meta(COUNTED, [])
	LapSpy_dial_ranks.lap("dial_ranks:54")
	kept.append_array(poses)
	LapSpy_dial_ranks.lap("dial_ranks:55")
	room.set_meta(COUNTED, kept)

static func counted_at(room: Node3D, point: Vector3) -> bool:
	LapSpy_dial_ranks.lap("dial_ranks:58")
	for pose: Transform3D in room.get_meta(COUNTED, []):
		LapSpy_dial_ranks.lap("dial_ranks:59")
		if Vector2(pose.origin.x - point.x, pose.origin.z - point.z).length() < 0.01:
			LapSpy_dial_ranks.lap("dial_ranks:60")
			return true
	LapSpy_dial_ranks.lap("dial_ranks:61")
	return false

static func floor_share(room: Node3D, kind: String, point: Vector3) -> float:
	LapSpy_dial_ranks.lap("dial_ranks:64")
	return TerrainPlacing.TRUNK_SHARE if NatureKit.is_tree(kind) and counted_at(room, point) else 1.0

static func on_dial(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_dial_ranks.lap("dial_ranks:67")
	return DressingSite.dialled(catalogue, room.id, DistanceDial.numbers(catalogue), room.miniature, room.terrain)

static func keep(room: Node3D, batch: MultiMeshInstance3D, custom: PackedColorArray, ranks: PackedFloat32Array, feet: AABB) -> void:
	LapSpy_dial_ranks.lap("dial_ranks:70")
	batch.set_meta(CUSTOM, custom)
	LapSpy_dial_ranks.lap("dial_ranks:71")
	var sized: bool = DialLevels.keep(batch, DialLevels.far_of(custom))
	LapSpy_dial_ranks.lap("dial_ranks:72")
	if ranks.is_empty() and not sized:
		LapSpy_dial_ranks.lap("dial_ranks:73")
		return
	LapSpy_dial_ranks.lap("dial_ranks:74")
	batch.set_meta(FEET, feet)
	LapSpy_dial_ranks.lap("dial_ranks:75")
	if sized:
		LapSpy_dial_ranks.lap("dial_ranks:76")
		DialLevels.enlist(room, batch)
	LapSpy_dial_ranks.lap("dial_ranks:77")
	if ranks.is_empty():
		LapSpy_dial_ranks.lap("dial_ranks:78")
		return
	LapSpy_dial_ranks.lap("dial_ranks:79")
	batch.set_meta(STARTS, ranks)
	LapSpy_dial_ranks.lap("dial_ranks:80")
	var kept: Array = room.get_meta(BATCHES, [])
	LapSpy_dial_ranks.lap("dial_ranks:81")
	kept.append(weakref(batch))
	LapSpy_dial_ranks.lap("dial_ranks:82")
	room.set_meta(BATCHES, kept)

static func feet_of(batch: MultiMeshInstance3D, poses: Array) -> AABB:
	LapSpy_dial_ranks.lap("dial_ranks:85")
	var custom: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	LapSpy_dial_ranks.lap("dial_ranks:86")
	var feet := AABB()
	LapSpy_dial_ranks.lap("dial_ranks:87")
	for i: int in range(poses.size()):
		LapSpy_dial_ranks.lap("dial_ranks:88")
		var pose: Transform3D = poses[i]
		LapSpy_dial_ranks.lap("dial_ranks:89")
		var foot: Vector3 = pose * DistanceDial.pivot_of(custom[i]) if i < custom.size() else pose.origin
		LapSpy_dial_ranks.lap("dial_ranks:90")
		feet = AABB(foot, Vector3.ZERO) if i == 0 else feet.expand(foot)
	LapSpy_dial_ranks.lap("dial_ranks:91")
	return feet

static func custom_at(batch: MultiMeshInstance3D, i: int) -> Color:
	LapSpy_dial_ranks.lap("dial_ranks:94")
	var held: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	LapSpy_dial_ranks.lap("dial_ranks:95")
	return held[i] if i < held.size() else Color(0, 0, 0, 0)

static func palette_drawn(mesh: Mesh, material: Material) -> bool:
	LapSpy_dial_ranks.lap("dial_ranks:98")
	if material != null:
		LapSpy_dial_ranks.lap("dial_ranks:99")
		return material is ShaderMaterial and Palette.is_palette((material as ShaderMaterial).shader)
	LapSpy_dial_ranks.lap("dial_ranks:100")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_dial_ranks.lap("dial_ranks:101")
		var own := mesh.surface_get_material(surface) as ShaderMaterial
		LapSpy_dial_ranks.lap("dial_ranks:102")
		if own == null or not Palette.is_palette(own.shader):
			LapSpy_dial_ranks.lap("dial_ranks:103")
			return false
	LapSpy_dial_ranks.lap("dial_ranks:104")
	return mesh.get_surface_count() > 0

static func landmark_of(dial: Dictionary, stood: Array) -> Node3D:
	LapSpy_dial_ranks.lap("dial_ranks:107")
	if not DistanceDial.on(dial):
		LapSpy_dial_ranks.lap("dial_ranks:108")
		return null
	LapSpy_dial_ranks.lap("dial_ranks:109")
	var kinds: Array = dial.get("landmark_kinds", [])
	LapSpy_dial_ranks.lap("dial_ranks:110")
	var found: Node3D = null
	LapSpy_dial_ranks.lap("dial_ranks:111")
	var tallest: float = -1.0
	LapSpy_dial_ranks.lap("dial_ranks:112")
	for pair: Array in stood:
		LapSpy_dial_ranks.lap("dial_ranks:113")
		var holder: Node3D = pair[0]
		LapSpy_dial_ranks.lap("dial_ranks:114")
		var item: Dictionary = pair[1]
		LapSpy_dial_ranks.lap("dial_ranks:115")
		if str(item.get("origin", "")) == "seeded" or not PropNames.kind_of(str(item.get("prop", ""))) in kinds \
				or str(item.get("amount", "one")) != "one" or int(item.get("n", 0)) > 1 or item.has("amount_copy"):
			LapSpy_dial_ranks.lap("dial_ranks:117")
			continue
		LapSpy_dial_ranks.lap("dial_ranks:118")
		var height: float = MapProps.extent_of(holder).size.y * holder.scale.y
		LapSpy_dial_ranks.lap("dial_ranks:119")
		if height > tallest:
			LapSpy_dial_ranks.lap("dial_ranks:120")
			found = holder
			LapSpy_dial_ranks.lap("dial_ranks:121")
			tallest = height
	LapSpy_dial_ranks.lap("dial_ranks:122")
	return found
