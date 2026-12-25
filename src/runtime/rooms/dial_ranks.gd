class_name DialRanks
extends RefCounted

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
	room.remove_meta(LANDMARK)
	LabelKinds.held_changed()
	if holder != null:
		room.set_meta(LANDMARK, [weakref(holder), holder.scale, MapProps.extent_of(holder).size.y * holder.scale.y,
			holder.find_children("*", "MeshInstance3D", true, false)])
		PropDetail.keep(holder)

static func thin(room: Node3D, holder: Node3D, end: float) -> void:
	var kept: Array = room.get_meta(THINNED, [])
	kept.append([weakref(holder), holder.scale, end])
	room.set_meta(THINNED, kept)
	LabelKinds.held_changed()

static func size_thinned(room: Node3D, dial: Dictionary, t_of: Callable) -> void:
	for mark: Array in room.get_meta(THINNED, []):
		var holder := (mark[0] as WeakRef).get_ref() as Node3D
		if holder == null or not holder.is_inside_tree():
			continue
		var factor: float = DistanceDial.faded_at(dial, float(t_of.call(holder.global_position)), float(mark[2]))
		var wanted: Vector3 = (mark[1] as Vector3) * maxf(factor, 0.001)
		if not holder.scale.is_equal_approx(wanted):
			holder.scale = wanted
		holder.visible = factor > 0.001

static func size_landmark(room: Node3D, factor: float) -> void:
	var mark: Array = room.get_meta(LANDMARK)
	var holder := (mark[0] as WeakRef).get_ref() as Node3D
	var wanted: Vector3 = (mark[1] as Vector3) * factor
	if holder == null or holder.scale.is_equal_approx(wanted):
		return
	holder.scale = wanted
	for piece: Variant in mark[3]:
		if is_instance_valid(piece):
			DrawReach.levels(piece as GeometryInstance3D, maxf(factor, 1.0))

static func count(room: Node3D, poses: Array) -> void:
	var kept: Array = room.get_meta(COUNTED, [])
	kept.append_array(poses)
	room.set_meta(COUNTED, kept)

static func counted_at(room: Node3D, point: Vector3) -> bool:
	for pose: Transform3D in room.get_meta(COUNTED, []):
		if Vector2(pose.origin.x - point.x, pose.origin.z - point.z).length() < 0.01:
			return true
	return false

static func floor_share(room: Node3D, kind: String, point: Vector3) -> float:
	return TerrainPlacing.TRUNK_SHARE if NatureKit.is_tree(kind) and counted_at(room, point) else 1.0

static func on_dial(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	return DressingSite.dialled(catalogue, room.id, DistanceDial.numbers(catalogue), room.miniature, room.terrain)

static func keep(room: Node3D, batch: MultiMeshInstance3D, custom: PackedColorArray, ranks: PackedFloat32Array, feet: AABB) -> void:
	batch.set_meta(CUSTOM, custom)
	var sized: bool = DialLevels.keep(batch, DialLevels.far_of(custom))
	if ranks.is_empty() and not sized:
		return
	batch.set_meta(FEET, feet)
	if sized:
		DialLevels.enlist(room, batch)
	if ranks.is_empty():
		return
	batch.set_meta(STARTS, ranks)
	var kept: Array = room.get_meta(BATCHES, [])
	kept.append(weakref(batch))
	room.set_meta(BATCHES, kept)

static func feet_of(batch: MultiMeshInstance3D, poses: Array) -> AABB:
	var custom: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	var feet := AABB()
	for i: int in range(poses.size()):
		var pose: Transform3D = poses[i]
		var foot: Vector3 = pose * DistanceDial.pivot_of(custom[i]) if i < custom.size() else pose.origin
		feet = AABB(foot, Vector3.ZERO) if i == 0 else feet.expand(foot)
	return feet

static func custom_at(batch: MultiMeshInstance3D, i: int) -> Color:
	var held: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	return held[i] if i < held.size() else Color(0, 0, 0, 0)

static func palette_drawn(mesh: Mesh, material: Material) -> bool:
	if material != null:
		return material is ShaderMaterial and Palette.is_palette((material as ShaderMaterial).shader)
	for surface: int in range(mesh.get_surface_count()):
		var own := mesh.surface_get_material(surface) as ShaderMaterial
		if own == null or not Palette.is_palette(own.shader):
			return false
	return mesh.get_surface_count() > 0

static func landmark_of(dial: Dictionary, stood: Array) -> Node3D:
	if not DistanceDial.on(dial):
		return null
	var kinds: Array = dial.get("landmark_kinds", [])
	var found: Node3D = null
	var tallest: float = -1.0
	for pair: Array in stood:
		var holder: Node3D = pair[0]
		var item: Dictionary = pair[1]
		if str(item.get("origin", "")) == "seeded" or not PropNames.kind_of(str(item.get("prop", ""))) in kinds \
				or str(item.get("amount", "one")) != "one" or int(item.get("n", 0)) > 1 or item.has("amount_copy"):
			continue
		var height: float = MapProps.extent_of(holder).size.y * holder.scale.y
		if height > tallest:
			found = holder
			tallest = height
	return found
